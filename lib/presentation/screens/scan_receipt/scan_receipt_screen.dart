import 'package:flutter/material.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lottie/lottie.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'package:tracker/core/constants/app_assets.dart';
import 'package:tracker/core/constants/app_colors.dart';
import 'package:tracker/core/utils/receipt_parser.dart';
import 'package:tracker/core/widgets/glass_toast.dart';
import 'package:tracker/data/models/expense.dart';
import 'package:tracker/presentation/screens/add_expense/add_expense_screen.dart';

class ScanReceiptScreen extends StatefulWidget {
  const ScanReceiptScreen({super.key});

  @override
  State<ScanReceiptScreen> createState() => _ScanReceiptScreenState();
}

class _ScanReceiptScreenState extends State<ScanReceiptScreen> {
  bool _isProcessing = false;
  String _statusMessage = '';

  Future<bool> _requestCameraPermission() async {
    final status = await Permission.camera.status;
    if (status.isGranted) {
      return true;
    }
    final result = await Permission.camera.request();
    if (result.isGranted) {
      return true;
    }
    if (mounted) {
      GlassToast.error(context, 'Camera permission is required to scan bills. Please enable it in Settings.');
    }
    return false;
  }

  Future<bool> _requestPhotosPermission() async {
    final status = await Permission.photos.status;
    if (status.isGranted || status.isLimited) {
      return true;
    }

    final storageStatus = await Permission.storage.status;
    if (storageStatus.isGranted) {
      return true;
    }

    final result = await Permission.photos.request();
    if (result.isGranted || result.isLimited) {
      return true;
    }

    final storageResult = await Permission.storage.request();
    if (storageResult.isGranted) {
      return true;
    }

    if (mounted) {
      GlassToast.error(context, 'Photos/Storage permission is required to choose a bill from gallery. Please enable it in Settings.');
    }
    return false;
  }

  Future<void> _startDocumentScan() async {
    final hasPermission = await _requestCameraPermission();
    if (!hasPermission) return;

    final scanner = DocumentScanner(
      options: DocumentScannerOptions(
        documentFormats: {DocumentFormat.jpeg},
        mode: ScannerMode.full,
        pageLimit: 4,
      ),
    );

    try {
      final result = await scanner.scanDocument();
      final images = result.images;
      if (images != null && images.isNotEmpty) {
        await _processMultipleReceiptImages(images);
      }
    } catch (e) {
      if (mounted) {
        GlassToast.error(context, 'Failed to scan document: $e');
      }
    } finally {
      scanner.close();
    }
  }

  Future<void> _pickFromGallery() async {
    final hasPermission = await _requestPhotosPermission();
    if (!hasPermission) return;

    final picker = ImagePicker();
    try {
      final image = await picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        await _processReceiptImage(image.path);
      }
    } catch (e) {
      if (mounted) {
        GlassToast.error(context, 'Failed to pick image: $e');
      }
    }
  }

  Future<void> _processReceiptImage(String path) async {
    setState(() {
      _isProcessing = true;
      _statusMessage = 'Reading receipt image...';
    });

    final inputImage = InputImage.fromFilePath(path);
    final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

    try {
      final recognizedText = await textRecognizer.processImage(inputImage);

      setState(() {
        _statusMessage = 'Parsing receipt details...';
      });

      final parsed = ReceiptParser.parse(recognizedText.text);
      final tempExpense = Expense(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: parsed.title,
        amount: parsed.amount,
        date: parsed.date,
        category: parsed.category,
        note: parsed.note,
      );

      setState(() {
        _isProcessing = false;
      });

      if (!mounted) return;

      // Navigate to AddExpenseScreen to let user verify/modify
      context.push('/add-expense', extra: {
        'expense': tempExpense,
        'isScanned': true,
      });
    } catch (e) {
      setState(() {
        _isProcessing = false;
      });
      if (mounted) {
        GlassToast.error(context, 'Failed to parse receipt text: $e');
      }
    } finally {
      textRecognizer.close();
    }
  }

  Future<void> _processMultipleReceiptImages(List<String> paths) async {
    setState(() {
      _isProcessing = true;
      _statusMessage = 'Reading ${paths.length} scanned pages...';
    });

    final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    final StringBuffer combinedTextBuffer = StringBuffer();

    try {
      for (int i = 0; i < paths.length; i++) {
        setState(() {
          _statusMessage = 'Processing page ${i + 1} of ${paths.length}...';
        });
        final inputImage = InputImage.fromFilePath(paths[i]);
        final recognizedText = await textRecognizer.processImage(inputImage);
        combinedTextBuffer.writeln(recognizedText.text);
      }

      setState(() {
        _statusMessage = 'Parsing combined bill details...';
      });

      final parsed = ReceiptParser.parse(combinedTextBuffer.toString());
      final tempExpense = Expense(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: parsed.title,
        amount: parsed.amount,
        date: parsed.date,
        category: parsed.category,
        note: parsed.note,
      );

      setState(() {
        _isProcessing = false;
      });

      if (!mounted) return;

      context.push('/add-expense', extra: {
        'expense': tempExpense,
        'isScanned': true,
      });
    } catch (e) {
      setState(() {
        _isProcessing = false;
      });
      if (mounted) {
        GlassToast.error(context, 'Failed to parse receipt text: $e');
      }
    } finally {
      textRecognizer.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Scan Receipt',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontSize: 20.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: theme.scaffoldBackgroundColor,
        foregroundColor: theme.colorScheme.onSurface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface, size: 24.sp),
          onPressed: () => context.pop(),
        ),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 20.h),
                Icon(
                  Icons.receipt_long_outlined,
                  size: 80.sp,
                  color: theme.colorScheme.primary,
                ),
                SizedBox(height: 24.h),
                Text(
                  'Scan your receipt or bill to automatically log details like merchant, date, amount, and category.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15.sp,
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                    height: 1.5,
                  ),
                ),
                SizedBox(height: 24.h),

                // Long bill tip card
                Container(
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: theme.colorScheme.primary.withOpacity(0.15)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.lightbulb_outline, color: theme.colorScheme.primary, size: 20.sp),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          '💡 Pro Tip for Long Bills: If a bill is too long to fit in a single shot, use the "Scan with Camera" flow and scan it section-by-section as multiple pages (up to 4 pages). We will combine all sections automatically!',
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: theme.colorScheme.onSurface.withOpacity(0.7),
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 24.h),

                // Camera Scanner Option Card
                InkWell(
                  onTap: _isProcessing ? null : _startDocumentScan,
                  borderRadius: BorderRadius.circular(16.r),
                  child: Container(
                    padding: EdgeInsets.all(20.w),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(12.w),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.camera_alt_outlined,
                            color: theme.colorScheme.primary,
                            size: 28.sp,
                          ),
                        ),
                        SizedBox(width: 16.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Scan with Camera',
                                style: TextStyle(
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                'Open camera to detect, crop and scan physical receipt',
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  color: theme.colorScheme.onSurface.withOpacity(0.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          color: theme.colorScheme.onSurface.withOpacity(0.4),
                          size: 24.sp,
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 16.h),

                // Gallery Option Card
                InkWell(
                  onTap: _isProcessing ? null : _pickFromGallery,
                  borderRadius: BorderRadius.circular(16.r),
                  child: Container(
                    padding: EdgeInsets.all(20.w),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(12.w),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.photo_library_outlined,
                            color: theme.colorScheme.primary,
                            size: 28.sp,
                          ),
                        ),
                        SizedBox(width: 16.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Choose from Gallery',
                                style: TextStyle(
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                'Select a receipt photo from your library',
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  color: theme.colorScheme.onSurface.withOpacity(0.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          color: theme.colorScheme.onSurface.withOpacity(0.4),
                          size: 24.sp,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Processing Loading Overlay
          if (_isProcessing)
            Container(
              color: Colors.black.withOpacity(0.4),
              child: Center(
                child: Card(
                  margin: EdgeInsets.symmetric(horizontal: 32.w),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(24.w),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Lottie.asset(
                          AppAssets.scanning,
                          width: 150.w,
                          height: 150.w,
                          errorBuilder: (context, error, stackTrace) =>
                              CircularProgressIndicator(
                                valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                              ),
                        ),
                        SizedBox(height: 16.h),
                        Text(
                          _statusMessage,
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
