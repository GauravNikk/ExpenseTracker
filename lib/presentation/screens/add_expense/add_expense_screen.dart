import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:tracker/data/models/expense.dart';
import 'package:tracker/core/constants/app_colors.dart';
import 'package:tracker/core/widgets/glass_toast.dart';
import 'package:tracker/presentation/bloc/expense_bloc/expense_bloc.dart';
import 'package:tracker/presentation/bloc/expense_bloc/expense_event.dart';
import 'package:tracker/presentation/bloc/sync_bloc/sync_bloc.dart';
import 'package:tracker/presentation/bloc/sync_bloc/sync_event.dart';
import '../../widgets/scanned_items_helper.dart';

class AddExpenseScreen extends StatefulWidget {
  final Expense? expense;
  final bool isScanned;

  const AddExpenseScreen({
    super.key,
    this.expense,
    this.isScanned = false,
  });

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  ExpenseCategory _selectedCategory = ExpenseCategory.other;

  @override
  void initState() {
    super.initState();
    if (widget.expense != null) {
      _populateExpense(widget.expense!);
    }
  }

  void _populateExpense(Expense expense) {
    _titleController.text = expense.title;
    _amountController.text = expense.amount.toString();
    _selectedDate = expense.date;
    _selectedCategory = expense.category;
    _noteController.text = expense.note ?? '';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.expense != null && !widget.isScanned;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          widget.expense == null
              ? 'Add Expense'
              : widget.isScanned
                  ? 'Verify Scanned Bill'
                  : 'Edit Expense',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontSize: 16.sp,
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
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title Field
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'Title',
                  hintText: 'Enter expense title',
                  prefixIcon: Icon(Icons.title, color: theme.colorScheme.primary, size: 22.sp),
                ),
                style: TextStyle(fontSize: 12.sp, color: theme.colorScheme.onSurface),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a title';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16.h),

              // Amount Field
              TextFormField(
                controller: _amountController,
                decoration: InputDecoration(
                  labelText: 'Amount',
                  hintText: 'Enter amount',
                  prefixIcon: Icon(Icons.currency_rupee, color: theme.colorScheme.primary, size: 22.sp),
                ),
                style: TextStyle(fontSize: 12.sp, color: theme.colorScheme.onSurface),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter an amount';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16.h),

              // Date Selector Container
              InkWell(
                onTap: () async {
                  final now = DateTime.now();
                  final pickerFirstDate = _selectedDate.isBefore(DateTime(2010)) 
                      ? _selectedDate.subtract(const Duration(days: 30)) 
                      : DateTime(2010);
                  final pickerLastDate = _selectedDate.isAfter(now) 
                      ? _selectedDate.add(const Duration(days: 30)) 
                      : now.add(const Duration(days: 365));

                  final date = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: pickerFirstDate,
                    lastDate: pickerLastDate,
                    builder: (context, child) {
                      return Theme(
                        data: theme.copyWith(
                          colorScheme: theme.colorScheme.copyWith(
                            primary: theme.colorScheme.primary,
                            onPrimary: theme.colorScheme.onPrimary,
                            surface: theme.colorScheme.surface,
                            onSurface: theme.colorScheme.onSurface,
                          ),
                        ),
                        child: child!,
                      );
                    },
                  );
                  if (date != null) {
                    setState(() {
                      _selectedDate = date;
                    });
                  }
                },
                borderRadius: BorderRadius.circular(12.r),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
                  decoration: BoxDecoration(
                    color: theme.inputDecorationTheme.fillColor ?? theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: AppColors.secondary.withOpacity(0.2)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.calendar_today, color: theme.colorScheme.primary, size: 22.sp),
                          SizedBox(width: 12.w),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                DateFormat('MMMM d, yyyy').format(_selectedDate),
                                style: TextStyle(
                                  fontSize: 12.sp, 
                                  color: theme.colorScheme.onSurface,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (widget.isScanned) ...[
                                SizedBox(height: 2.h),
                                Text(
                                  'Extracted from bill',
                                  style: TextStyle(
                                    fontSize: 10.sp,
                                    color: Colors.green[700],
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                      Icon(Icons.arrow_drop_down, color: theme.colorScheme.onSurface.withOpacity(0.6), size: 24.sp),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 16.h),

              // Category Selector
              DropdownButtonFormField<ExpenseCategory>(
                decoration: InputDecoration(
                  labelText: 'Category',
                  prefixIcon: Icon(Icons.category, color: theme.colorScheme.primary, size: 22.sp),
                ),
                initialValue: _selectedCategory,
                style: TextStyle(fontSize: 12.sp, color: theme.colorScheme.onSurface),
                items: ExpenseCategory.values.map((category) {
                  return DropdownMenuItem(
                    value: category,
                    child: Row(
                      children: [
                        Icon(_getCategoryIcon(category), size: 20.sp, color: theme.colorScheme.primary),
                        SizedBox(width: 12.w),
                        Text(
                          category.displayName,
                          style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 12.sp),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedCategory = value!;
                  });
                },
              ),
              SizedBox(height: 16.h),

              // Scanned Items Breakdown Table
              ScannedItemsHelper.buildBreakdownTable(
                context: context,
                noteText: _noteController.text,
                onEditPressed: () {
                  final tableData = ScannedItemsHelper.parseNoteItems(_noteController.text);
                  final currency = ScannedItemsHelper.getCurrencySymbol(_noteController.text);
                  ScannedItemsHelper.showEditItemsDialog(
                    context: context,
                    initialData: tableData,
                    currentCurrency: currency,
                    onSave: (formattedNotes, computedTotal) {
                      setState(() {
                        _noteController.text = formattedNotes;
                        _amountController.text = computedTotal.toStringAsFixed(2);
                      });
                    },
                  );
                },
              ),
              SizedBox(height: 16.h),

              // Note Field
              TextFormField(
                controller: _noteController,
                decoration: InputDecoration(
                  labelText: 'Note (Optional)',
                  hintText: 'Add a note',
                  prefixIcon: Icon(Icons.note, color: theme.colorScheme.primary, size: 22.sp),
                  suffixIcon: IconButton(
                    icon: Icon(Icons.playlist_add, color: theme.colorScheme.primary, size: 22.sp),
                    tooltip: 'Build Item List Table',
                    onPressed: () {
                      final tableData = ScannedItemsHelper.parseNoteItems(_noteController.text);
                      final currency = ScannedItemsHelper.getCurrencySymbol(_noteController.text);
                      ScannedItemsHelper.showEditItemsDialog(
                        context: context,
                        initialData: tableData,
                        currentCurrency: currency,
                        onSave: (formattedNotes, computedTotal) {
                          setState(() {
                            _noteController.text = formattedNotes;
                            _amountController.text = computedTotal.toStringAsFixed(2);
                          });
                        },
                      );
                    },
                  ),
                ),
                style: TextStyle(fontSize: 12.sp, color: theme.colorScheme.onSurface),
                maxLines: 3,
                onChanged: (val) {
                  // Rebuild to sync table if notes are modified manually
                  setState(() {});
                },
              ),
              SizedBox(height: 32.h),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 54.h,
                child: ElevatedButton(
                  onPressed: _submitExpense,
                  // onPressed: isLoading ? null : _submitExpense,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    widget.expense == null
                        ? 'Add Expense'
                        : widget.isScanned
                            ? 'Save Scanned Expense'
                            : 'Update Expense',
                    style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _submitExpense() {
    if (_formKey.currentState!.validate()) {
      final expense = Expense(
        id: (widget.expense == null || widget.isScanned)
            ? DateTime.now().millisecondsSinceEpoch.toString()
            : widget.expense!.id,
        title: _titleController.text,
        amount: double.parse(_amountController.text),
        date: _selectedDate,
        category: _selectedCategory,
        note: _noteController.text.isNotEmpty ? _noteController.text : null,
      );

      if (widget.expense == null || widget.isScanned) {
        context.read<ExpenseBloc>().add(AddExpenseEvent(expense));
        GlassToast.success(context, 'Expense added successfully!');
      } else {
        context.read<ExpenseBloc>().add(UpdateExpenseEvent(expense));
        GlassToast.success(context, 'Expense updated successfully!');
      }

      context.pop();
    } else {
      GlassToast.error(context, 'Please check all required fields.');
    }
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
}
