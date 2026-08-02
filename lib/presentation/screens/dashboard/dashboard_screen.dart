import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:tracker/data/models/expense.dart';
import 'package:tracker/presentation/bloc/expense_bloc/expense_bloc.dart';
import 'package:tracker/presentation/screens/add_expense/add_expense_screen.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:permission_handler/permission_handler.dart';
import '../insights/insights_screen.dart';
import 'date_wise_expenses_screen.dart';
import '../sync/sync_screen.dart';
import '../../../core/utils/receipt_parser.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/glass_toast.dart';
import '../../bloc/expense_bloc/expense_event.dart';
import 'package:flutter_zoom_drawer/flutter_zoom_drawer.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/scanned_items_helper.dart';
import '../../bloc/auth_bloc/auth_bloc.dart';
import '../../../core/services/ai_insight_service.dart';
import '../../bloc/expense_bloc/expense_state.dart';
import '../../bloc/auth_bloc/auth_bloc.dart';
import '../../bloc/auth_bloc/auth_state.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {

  @override
  void initState() {
    super.initState();
    context.read<ExpenseBloc>().add(LoadExpensesEvent());
  }

  Future<bool> _requestCameraPermission() async {
    final status = await Permission.camera.status;
    if (status.isGranted) {
      return true;
    }
    final result = await Permission.camera.request();
    if (result.isGranted) {
      return true;
    }
    if (!mounted) return false;
    GlassToast.error(context, 'Camera permission is required to scan bills.');
    return false;
  }

  Future<void> _scanReceiptDirectly() async {
    final hasPermission = await _requestCameraPermission();
    if (!hasPermission) return;

    final scanner = DocumentScanner(
      options: DocumentScannerOptions(
        documentFormats: {DocumentFormat.jpeg},
        mode: ScannerMode.full,
        pageLimit: 1,
      ),
    );

    try {
      final result = await scanner.scanDocument();
      final images = result.images;
      if (images != null && images.isNotEmpty) {
        final path = images.first;
        
        if (!mounted) return;
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Processing bill...'),
                  ],
                ),
              ),
            ),
          ),
        );

        final inputImage = InputImage.fromFilePath(path);
        final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
        final recognizedText = await textRecognizer.processImage(inputImage);
        textRecognizer.close();

        if (mounted) {
          context.pop(); // Dismiss showDialog
        }

        // Close the scanner immediately now that OCR is done and we have the text
        try {
          await scanner.close();
        } catch (_) {}

        if (!mounted) return;
        if (recognizedText.text.trim().isEmpty) {
          GlassToast.error(context, 'Could not detect any text on the bill.');
          return;
        }

        final parsed = ReceiptParser.parse(recognizedText.text);
        final tempExpense = Expense(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: parsed.title,
          amount: parsed.amount,
          date: parsed.date,
          category: parsed.category,
          note: parsed.note,
        );

        if (!mounted) return;

        await context.push('/add-expense', extra: {
          'expense': tempExpense,
          'isScanned': true,
        });
        if (mounted) {
          context.read<ExpenseBloc>().add(LoadExpensesEvent());
        }
      }
    } catch (e) {
      if (mounted) {
        GlassToast.error(context, 'Scanning failed: $e');
      }
    } finally {
      try {
        await scanner.close();
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: AppColors.primary),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'Expense Tracker',
                    style: TextStyle(color: Colors.white, fontSize: 24.sp, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Gaurav Expense Tracker',
                    style: TextStyle(color: Colors.white70, fontSize: 14.sp),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard),
              title: const Text('Dashboard'),
              onTap: () => context.pop(),
            ),
            ListTile(
              leading: const Icon(Icons.sync),
              title: const Text('Sync Data'),
              onTap: () {
                context.pop();
                context.push('/sync');
              },
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: BlocBuilder<ExpenseBloc, ExpenseState>(
          builder: (context, state) {
            if (state is ExpenseLoading) {
              return const Center(child: CircularProgressIndicator());
            }
  
            if (state is ExpenseLoaded) {
              final expenses = state.expenses;
  
              return DashboardView(
                expenses: expenses,
                onMenuPressed: () {
                  ZoomDrawer.of(context)?.toggle();
                },
                onSeeMore: () {
                  context.push('/monthly-expenses');
                },
              );
            }
  
            if (state is ExpenseError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      state.message,
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        context.read<ExpenseBloc>().add(LoadExpensesEvent());
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }
  
            return const SizedBox();
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _scanReceiptDirectly,
        backgroundColor: const Color(0xFF2196F3),
        child: const Icon(Icons.document_scanner, color: Colors.white),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}

// Main Dashboard View
class DashboardView extends StatelessWidget {
  final List<Expense> expenses;
  final VoidCallback? onMenuPressed;
  final VoidCallback onSeeMore;

  const DashboardView({
    super.key,
    required this.expenses,
    this.onMenuPressed,
    required this.onSeeMore,
  });

  String _getTimeBasedWish() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) {
      return 'GOOD MORNING,';
    } else if (hour >= 12 && hour < 17) {
      return 'GOOD AFTERNOON,';
    } else if (hour >= 17 && hour < 22) {
      return 'GOOD EVENING,';
    } else {
      return 'GOOD NIGHT,';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    
    // Watch AuthBloc for real-time reactive user name update
    final authState = context.watch<AuthBloc>().state;
    final userName = authState is Authenticated ? authState.name : 'User';

    final currentMonthExpenses = expenses.where((e) =>
      e.date.month == now.month && e.date.year == now.year
    ).toList();

    final currentWeekExpenses = expenses.where((e) {
      final weekAgo = now.subtract(const Duration(days: 7));
      return e.date.isAfter(weekAgo);
    }).toList();

    final totalMonthly = currentMonthExpenses.fold(0.0, (sum, e) => sum + e.amount);
    final totalWeekly = currentWeekExpenses.fold(0.0, (sum, e) => sum + e.amount);

    final weeklyProgressPercent = (totalWeekly / 5000.0).clamp(0.0, 1.0);

    // Group current month's expenses by category for stats
    final categoryTotals = <ExpenseCategory, double>{};
    for (final expense in currentMonthExpenses) {
      categoryTotals[expense.category] = (categoryTotals[expense.category] ?? 0) + expense.amount;
    }
    final sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Action Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: Icon(Icons.notes, color: AppColors.gray800, size: 28.sp),
                onPressed: onMenuPressed,
              ),
              Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.calendar_month_outlined, color: AppColors.gray800, size: 24.sp),
                    onPressed: () {
                      context.push('/date-wise-expenses');
                    },
                  ),
                  Stack(
                    children: [
                      IconButton(
                        icon: Icon(Icons.notifications_none_outlined, color: AppColors.gray800, size: 24.sp),
                        onPressed: () {},
                      ),
                      Positioned(
                        right: 12.w,
                        top: 12.h,
                        child: Container(
                          width: 8.w,
                          height: 8.w,
                          decoration: const BoxDecoration(
                            color: AppColors.error,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 12.h),

          // Greeting matching mockup exactly
          Container(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getTimeBasedWish(),
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.gray500,
                    letterSpacing: 1.2,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  'Hi! $userName',
                  style: TextStyle(
                    fontSize: 26.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColors.gray900,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          _buildAiSnippet(expenses, theme),
          SizedBox(height: 12.h),

          // Cards row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: GestureDetector(
                  onTap: onSeeMore,
                  child: Container(
                    height: 180.h,
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      color: AppColors.monthlySpentCardBg,
                      borderRadius: BorderRadius.circular(20.r),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.amber.withOpacity(0.05),
                          blurRadius: 10.r,
                          offset: Offset(0, 4.h),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: EdgeInsets.all(10.w),
                          decoration: const BoxDecoration(
                            color: AppColors.monthlySpentIconBg,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.account_balance_wallet, color: Colors.amber[800], size: 24.sp),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '₹${totalMonthly.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 22.sp,
                                fontWeight: FontWeight.bold,
                                color: AppColors.gray900,
                              ),
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              'Monthly spent',
                              style: TextStyle(
                                fontSize: 12.sp,
                                color: AppColors.gray600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              // Right Column with two cards
              Expanded(
                flex: 5,
                child: Column(
                  children: [
                    // Top Right Card (Weekly Spending)
                    Container(
                      height: 84.h,
                      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
                      decoration: BoxDecoration(
                        color: AppColors.weeklySpentCardBg,
                        borderRadius: BorderRadius.circular(16.r),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blue.withOpacity(0.05),
                            blurRadius: 10.r,
                            offset: Offset(0, 4.h),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(8.w),
                            decoration: const BoxDecoration(
                              color: AppColors.weeklySpentIconBg,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.calendar_view_week, color: Colors.blue[700], size: 18.sp),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '₹${totalWeekly.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.gray900,
                                  ),
                                ),
                                Text(
                                  'Weekly spent',
                                  style: TextStyle(
                                    fontSize: 10.sp,
                                    color: AppColors.gray600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 12.h),
                    // Bottom Right Card (Transactions Count)
                    Container(
                      height: 84.h,
                      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
                      decoration: BoxDecoration(
                        color: AppColors.txCountCardBg,
                        borderRadius: BorderRadius.circular(16.r),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.red.withOpacity(0.05),
                            blurRadius: 10.r,
                            offset: Offset(0, 4.h),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(8.w),
                            decoration: const BoxDecoration(
                              color: AppColors.txCountIconBg,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.receipt_long, color: Colors.red[700], size: 18.sp),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '${currentMonthExpenses.length}',
                                  style: TextStyle(
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.gray900,
                                  ),
                                ),
                                Text(
                                  'Transactions',
                                  style: TextStyle(
                                    fontSize: 10.sp,
                                    color: AppColors.gray600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Category Spending Section
          if (sortedCategories.isNotEmpty) ...[
            SizedBox(height: 24.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Category spending',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColors.gray900,
                  ),
                ),
                Text(
                  'This Month',
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: sortedCategories.length.clamp(0, 4), // Show top 4 categories
              itemBuilder: (context, index) {
                final entry = sortedCategories[index];
                final category = entry.key;
                final amount = entry.value;
                final percentage = totalMonthly > 0 ? (amount / totalMonthly) * 100 : 0.0;
                final color = _getCategoryColor(category);

                return Container(
                  margin: EdgeInsets.only(bottom: 8.h),
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: AppColors.secondary.withOpacity(0.15)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32.w,
                        height: 32.w,
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Icon(
                          _getCategoryIcon(category),
                          color: color,
                          size: 16.sp,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  category.displayName,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.sp,
                                    color: AppColors.gray900,
                                  ),
                                ),
                                Text(
                                  '₹${amount.toStringAsFixed(0)} (${percentage.toStringAsFixed(0)}%)',
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.gray700,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 4.h),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4.r),
                              child: LinearProgressIndicator(
                                value: percentage / 100,
                                backgroundColor: theme.colorScheme.outline.withOpacity(0.08),
                                color: color,
                                minHeight: 4.h,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],

          // Recent Expenses List
          SizedBox(height: 24.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Expenses',
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                  color: AppColors.gray900,
                ),
              ),
              GestureDetector(
                onTap: () {
                  context.push('/date-wise-expenses');
                },
                child: Text(
                  'See All',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          if (expenses.isEmpty)
            Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 20.h),
                child: Text(
                  'No expenses recorded yet.',
                  style: TextStyle(
                    color: AppColors.gray500,
                    fontSize: 12.sp,
                  ),
                ),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: expenses.length.clamp(0, 5), // Show up to 5 recent expenses
              itemBuilder: (context, index) {
                final sortedExpenses = List<Expense>.from(expenses)
                  ..sort((a, b) => b.date.compareTo(a.date));
                final expense = sortedExpenses[index];
                final color = _getCategoryColor(expense.category);

                return GestureDetector(
                  onTap: () {
                    ScannedItemsHelper.showExpenseDetailDialog(
                      context: context,
                      expense: expense,
                      onEditPressed: () async {
                        await context.push('/add-expense', extra: {
                          'expense': expense,
                          'isScanned': false,
                        });
                        if (context.mounted) {
                          context.read<ExpenseBloc>().add(LoadExpensesEvent());
                        }
                      },
                    );
                  },
                  child: Container(
                    margin: EdgeInsets.only(bottom: 8.h),
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: AppColors.secondary.withOpacity(0.15)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36.w,
                          height: 36.w,
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Icon(
                            _getCategoryIcon(expense.category),
                            color: color,
                            size: 18.sp,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                expense.title,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.sp,
                                  color: AppColors.gray900,
                                ),
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                '${expense.category.displayName} • ${DateFormat('MMM d, yyyy').format(expense.date)}',
                                style: TextStyle(
                                  color: AppColors.gray500,
                                  fontSize: 11.sp,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Text(
                          '₹${expense.amount.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14.sp,
                            color: AppColors.gray900,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  String _getOneLineInsight() {
    if (expenses.isEmpty) {
      return "No expenses tracked yet. Start adding to see insights!";
    }

    final categoryData = <ExpenseCategory, double>{};
    for (final expense in expenses) {
      categoryData[expense.category] =
          (categoryData[expense.category] ?? 0) + expense.amount;
    }

    if (categoryData.isNotEmpty) {
      final topCategory = categoryData.entries.reduce((a, b) => a.value > b.value ? a : b);
      final total = expenses.fold(0.0, (sum, e) => sum + e.amount);
      if (total > 0) {
        final percent = (topCategory.value / total) * 100;
        return "You spent ${percent.toStringAsFixed(0)}% of your total budget on ${topCategory.key.displayName}.";
      }
    }

    return "Track your expenses daily to manage your budget effectively.";
  }

  IconData _getCategoryIcon(ExpenseCategory category) {
    switch (category) {
      case ExpenseCategory.food: return Icons.restaurant;
      case ExpenseCategory.transport: return Icons.directions_car;
      case ExpenseCategory.shopping: return Icons.shopping_bag;
      case ExpenseCategory.entertainment: return Icons.movie;
      case ExpenseCategory.utilities: return Icons.power;
      case ExpenseCategory.healthcare: return Icons.medical_services;
      case ExpenseCategory.education: return Icons.school;
      case ExpenseCategory.other: return Icons.more_horiz;
    }
  }

  Color _getCategoryColor(ExpenseCategory category) {
    switch (category) {
      case ExpenseCategory.food: return Colors.orange;
      case ExpenseCategory.transport: return Colors.blue;
      case ExpenseCategory.shopping: return Colors.pink;
      case ExpenseCategory.entertainment: return Colors.purple;
      case ExpenseCategory.utilities: return Colors.amber;
      case ExpenseCategory.healthcare: return Colors.red;
      case ExpenseCategory.education: return Colors.green;
      case ExpenseCategory.other: return Colors.grey;
    }
  }

  Widget _buildAiSnippet(List<Expense> expenses, ThemeData theme) {
    final snippet = AiInsightService.getQuickSnippet(expenses);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: theme.colorScheme.primary.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Icon(Icons.psychology, color: theme.colorScheme.primary, size: 16.sp),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              snippet,
              style: TextStyle(
                fontSize: 10.sp,
                color: theme.colorScheme.onSurface.withOpacity(0.8),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}