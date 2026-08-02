import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:tracker/data/models/expense.dart';
import 'package:tracker/core/constants/app_colors.dart';

class ScannedItemsHelper {
  /// Check if the notes text contains scanned items
  static bool hasItems(String? noteText) {
    if (noteText == null) return false;
    return noteText.contains('Items found:');
  }

  /// Parse note text to extract structured item-price pairs
  static List<Map<String, String>> parseNoteItems(String? noteText) {
    if (noteText == null || !noteText.contains('Items found:')) return [];
    final parts = noteText.split('Items found:\n');
    if (parts.length < 2) return [];
    
    final lines = parts[1].split('\n').where((l) => l.trim().startsWith('-')).toList();
    final List<Map<String, String>> tableData = [];
    
    for (final line in lines) {
      final clean = line.replaceFirst('-', '').trim();
      final itemParts = clean.split(':');
      if (itemParts.length >= 2) {
        tableData.add({
          'name': itemParts[0].trim(),
          'price': itemParts.sublist(1).join(':').trim(),
        });
      }
    }
    return tableData;
  }

  /// Detect the currency symbol used in the notes
  static String getCurrencySymbol(String? noteText) {
    if (noteText == null) return '₹';
    if (noteText.contains('\$')) return '\$';
    if (noteText.contains('€')) return '€';
    if (noteText.contains('£')) return '£';
    return '₹';
  }

  /// Helper to get category icons
  static IconData _getCategoryIcon(ExpenseCategory category) {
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

  /// Helper to get category colors
  static Color _getCategoryColor(ExpenseCategory category) {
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

  /// Reusable Table widget representing receipt items list
  static Widget buildBreakdownTable({
    required BuildContext context,
    required String? noteText,
    VoidCallback? onEditPressed,
  }) {
    if (!hasItems(noteText)) return const SizedBox();
    final tableData = parseNoteItems(noteText);
    if (tableData.isEmpty) return const SizedBox();
    
    final theme = Theme.of(context);
    
    return Card(
      margin: EdgeInsets.only(bottom: 16.h),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.r),
        side: BorderSide(color: AppColors.secondary.withOpacity(0.15)),
      ),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.list_alt, color: theme.colorScheme.primary, size: 20.sp),
                    SizedBox(width: 8.w),
                    Text(
                      'Scanned Items Breakdown',
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                if (onEditPressed != null)
                  IconButton(
                    icon: Icon(Icons.edit_note, color: theme.colorScheme.primary, size: 24.sp),
                    tooltip: 'Expand and Edit Items',
                    onPressed: onEditPressed,
                  ),
              ],
            ),
            SizedBox(height: 12.h),
            Table(
              border: TableBorder(
                horizontalInside: BorderSide(
                  color: theme.colorScheme.outline.withOpacity(0.2),
                  width: 1,
                ),
              ),
              columnWidths: const {
                0: FlexColumnWidth(3),
                1: FlexColumnWidth(1),
              },
              children: [
                TableRow(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
                  ),
                  children: [
                    Padding(
                      padding: EdgeInsets.all(8.w),
                      child: Text(
                        'Item Description',
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface.withOpacity(0.8),
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(8.w),
                      child: Text(
                        'Price',
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface.withOpacity(0.8),
                        ),
                      ),
                    ),
                  ],
                ),
                ...tableData.map((item) => TableRow(
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 10.h),
                      child: Text(
                        item['name']!,
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: theme.colorScheme.onSurface.withOpacity(0.9),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 10.h),
                      child: Text(
                        item['price']!,
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                )),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Show the interactive dialog to edit or create a scanned item list
  static void showEditItemsDialog({
    required BuildContext context,
    required List<Map<String, String>> initialData,
    required String currentCurrency,
    required Function(String formattedNotes, double computedTotal) onSave,
  }) {
    List<Map<String, String>> items = List.from(initialData.map((e) => Map<String, String>.from(e)));
    String selectedCurrency = currentCurrency;
    
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            
            double computeTotal() {
              double total = 0;
              for (final item in items) {
                final priceText = item['price'] ?? '0';
                final cleanPrice = priceText.replaceAll(RegExp(r'[^\d\.]'), '');
                final val = double.tryParse(cleanPrice) ?? 0.0;
                total += val;
              }
              return total;
            }

            return AlertDialog(
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Edit Scanned Items', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold)),
                  DropdownButton<String>(
                    value: selectedCurrency,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: '₹', child: Text('₹ (INR)')),
                      DropdownMenuItem(value: '\$', child: Text('\$ (USD)')),
                      DropdownMenuItem(value: '€', child: Text('€ (EUR)')),
                      DropdownMenuItem(value: '£', child: Text('£ (GBP)')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() {
                          selectedCurrency = val;
                        });
                      }
                    },
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                height: 300.h,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Expanded(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final cleanPriceText = item['price']!.replaceAll(RegExp(r'[^\d\.]'), '');
                          
                          return Padding(
                            padding: EdgeInsets.symmetric(vertical: 4.h),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: TextFormField(
                                    initialValue: item['name'],
                                    style: TextStyle(fontSize: 12.sp),
                                    decoration: const InputDecoration(
                                      hintText: 'Item Description',
                                      contentPadding: EdgeInsets.all(8),
                                    ),
                                    onChanged: (val) {
                                      item['name'] = val;
                                    },
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Expanded(
                                  flex: 2,
                                  child: TextFormField(
                                    initialValue: cleanPriceText,
                                    style: TextStyle(fontSize: 12.sp),
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    decoration: InputDecoration(
                                      prefixText: selectedCurrency,
                                      hintText: 'Price',
                                      contentPadding: const EdgeInsets.all(8),
                                    ),
                                    onChanged: (val) {
                                      item['price'] = val;
                                      setDialogState(() {});
                                    },
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                  onPressed: () {
                                    setDialogState(() {
                                      items.removeAt(index);
                                    });
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(height: 12.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () {
                            setDialogState(() {
                              items.add({'name': '', 'price': '0'});
                            });
                          },
                          icon: const Icon(Icons.add),
                          label: const Text('Add Item'),
                        ),
                        Text(
                          'Total: $selectedCurrency${computeTotal().toStringAsFixed(2)}',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.sp),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final buffer = StringBuffer();
                    buffer.writeln('Items found:');
                    for (final item in items) {
                      if (item['name']!.trim().isNotEmpty) {
                        final priceVal = double.tryParse(item['price']!.replaceAll(RegExp(r'[^\d\.]'), '')) ?? 0.0;
                        buffer.writeln('- ${item['name']!.trim()}: $selectedCurrency${priceVal.toStringAsFixed(2)}');
                      }
                    }
                    
                    onSave(buffer.toString(), computeTotal());
                    Navigator.pop(context);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Show dynamic detail view of any expense item (including breakdown table if present)
  static void showExpenseDetailDialog({
    required BuildContext context,
    required Expense expense,
    VoidCallback? onEditPressed,
  }) {
    final theme = Theme.of(context);
    final currency = getCurrencySymbol(expense.note);
    final hasBreakdown = hasItems(expense.note);
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
          title: Row(
            children: [
              Container(
                padding: EdgeInsets.all(8.w),
                decoration: BoxDecoration(
                  color: _getCategoryColor(expense.category).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _getCategoryIcon(expense.category),
                  color: _getCategoryColor(expense.category),
                  size: 22.sp,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(
                  expense.title,
                  style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Amount & Date
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Amount', style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.5), fontSize: 11.sp)),
                        SizedBox(height: 2.h),
                        Text(
                          '$currency${expense.amount.toStringAsFixed(2)}',
                          style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w900, color: theme.colorScheme.primary),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Date', style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.5), fontSize: 11.sp)),
                        SizedBox(height: 2.h),
                        Text(
                          DateFormat('MMM dd, yyyy').format(expense.date),
                          style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: 16.h),
                
                // Notes summary
                if (expense.note != null && expense.note!.isNotEmpty) ...[
                  Text('Notes', style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.5), fontSize: 11.sp)),
                  SizedBox(height: 4.h),
                  Container(
                    padding: EdgeInsets.all(10.w),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      hasBreakdown
                          ? expense.note!.split('Items found:').first.trim().isNotEmpty
                              ? expense.note!.split('Items found:').first.trim()
                              : 'No additional notes.'
                          : expense.note!,
                      style: TextStyle(fontSize: 12.sp, height: 1.3),
                    ),
                  ),
                  SizedBox(height: 16.h),
                ],

                // Item Breakdown Table
                if (hasBreakdown)
                  buildBreakdownTable(context: context, noteText: expense.note),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
            if (onEditPressed != null)
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  onEditPressed();
                },
                icon: const Icon(Icons.edit, size: 16),
                label: const Text('Edit'),
              ),
          ],
        );
      },
    );
  }
}
