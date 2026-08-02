import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:tracker/data/models/expense.dart';
import 'package:tracker/presentation/bloc/expense_bloc/expense_bloc.dart';
import 'package:tracker/presentation/bloc/expense_bloc/expense_state.dart';
import 'package:tracker/core/constants/app_colors.dart';
import '../../../core/services/ai_insight_service.dart';
import '../../bloc/expense_bloc/expense_event.dart';
import '../../widgets/scanned_items_helper.dart';

class DateWiseExpensesScreen extends StatefulWidget {
  const DateWiseExpensesScreen({super.key});

  @override
  State<DateWiseExpensesScreen> createState() => _DateWiseExpensesScreenState();
}

class _DateWiseExpensesScreenState extends State<DateWiseExpensesScreen> {
  DateTime _selectedDate = DateTime.now();

  Future<void> _selectDate(BuildContext context) async {
    final theme = Theme.of(context);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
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
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Date Wise Expenses',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontSize: 16.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: theme.scaffoldBackgroundColor,
        foregroundColor: theme.colorScheme.onSurface,
        titleSpacing: 0,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface, size: 24.sp),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: BlocBuilder<ExpenseBloc, ExpenseState>(
          builder: (context, state) {
            if (state is ExpenseLoading) {
              return Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                ),
              );
            }

            if (state is ExpenseLoaded) {
              final dailyExpenses = state.expenses.where((e) =>
                e.date.year == _selectedDate.year &&
                e.date.month == _selectedDate.month &&
                e.date.day == _selectedDate.day
              ).toList();

              final totalDaily = dailyExpenses.fold(0.0, (sum, e) => sum + e.amount);

              return Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                child: Column(
                  children: [
                    // Date selector banner
                    Container(
                      width: double.infinity,
                      child:

                      Row(
                        children: [
                          _navButton(
                            context: context,
                            icon: Icons.chevron_left,
                            onTap: () {
                              setState(() {
                                _selectedDate =
                                    _selectedDate.subtract(const Duration(days: 1));
                              });
                            },
                          ),

                          Expanded(
                            child: GestureDetector(
                              onTap: () => _selectDate(context),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    DateFormat('EEEE, MMMM d, yyyy').format(_selectedDate),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.bold,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  SizedBox(height: 4.h),
                                  Text(
                                    'Total: ₹${totalDaily.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w900,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          _navButton(
                            context: context,
                            icon: Icons.chevron_right,
                            onTap: () {
                              setState(() {
                                _selectedDate =
                                    _selectedDate.add(const Duration(days: 1));
                              });
                            },
                          ),
                        ],
                      )
                    ),
                    SizedBox(height: 12.h),

                    // AI Quick Snippet
                    _buildAiSnippet(dailyExpenses, theme),
                    SizedBox(height: 12.h),

                    // List of expenses
                    Expanded(
                      child: dailyExpenses.isEmpty
                           ? Center(
                               child: Column(
                                 mainAxisAlignment: MainAxisAlignment.center,
                                 children: [
                                   Icon(Icons.receipt_long_outlined, size: 64.sp, color: theme.colorScheme.onSurface.withOpacity(0.2)),
                                   SizedBox(height: 12.h),
                                   Text(
                                     'No expenses for this date.',
                                     style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.5), fontSize: 14.sp),
                                   ),
                                 ],
                               ),
                             )
                            : ListView.builder(
                                padding: EdgeInsets.all(16.w),
                                itemCount: dailyExpenses.length,
                                itemBuilder: (context, index) {
                                  final expense = dailyExpenses[index];
                                  return Dismissible(
                                    key: Key('expense_${expense.id}'),
                                    direction: DismissDirection.endToStart,
                                    background: Container(
                                      alignment: Alignment.centerRight,
                                      padding: EdgeInsets.only(right: 20.w),
                                      margin: EdgeInsets.only(bottom: 8.h),
                                      decoration: BoxDecoration(
                                        color: Colors.red.shade800,
                                        borderRadius: BorderRadius.circular(12.r),
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          Text(
                                            'Delete',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12.sp,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          SizedBox(width: 8.w),
                                          Icon(
                                            Icons.delete_outline,
                                            color: Colors.white,
                                            size: 22.sp,
                                          ),
                                        ],
                                      ),
                                    ),
                                    confirmDismiss: (direction) async {
                                      return await showDialog<bool>(
                                        context: context,
                                        builder: (context) {
                                          return AlertDialog(
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(16.r),
                                            ),
                                            title: const Text('Confirm Delete'),
                                            content: Text('Are you sure you want to delete this expense of ₹${expense.amount.toStringAsFixed(2)}?'),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.pop(context, false),
                                                child: const Text('Cancel'),
                                              ),
                                              ElevatedButton(
                                                onPressed: () => Navigator.pop(context, true),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Colors.red.shade800,
                                                  foregroundColor: Colors.white,
                                                ),
                                                child: const Text('Delete'),
                                              ),
                                            ],
                                          );
                                        },
                                      );
                                    },
                                    onDismissed: (direction) {
                                      context.read<ExpenseBloc>().add(DeleteExpenseEvent(expense.id));
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Expense "${expense.title}" deleted.'),
                                          action: SnackBarAction(
                                            label: 'Undo',
                                            onPressed: () {
                                              context.read<ExpenseBloc>().add(AddExpenseEvent(expense));
                                            },
                                          ),
                                        ),
                                      );
                                    },
                                    child: _buildExpenseItem(context, expense),
                                  );
                                },
                              ),
                    ),
                  ],
                ),
              );
            }

            return const SizedBox();
          },
        ),
      ),
    );
  }

  Widget _buildExpenseItem(BuildContext context, Expense expense) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: () {
        ScannedItemsHelper.showExpenseDetailDialog(
          context: context,
          expense: expense,
          onEditPressed: () {
            context.push('/add-expense', extra: {
              'expense': expense,
              'isScanned': false,
            });
          },
        );
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 8.h),
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40.w,
            height: 40.w,
            decoration: BoxDecoration(
              color: _getCategoryColor(expense.category).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(
              _getCategoryIcon(expense.category),
              color: _getCategoryColor(expense.category),
              size: 20.sp,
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
                    fontWeight: FontWeight.w600,
                    fontSize: 14.sp,
                    color: theme.colorScheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  expense.category.displayName,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface.withOpacity(0.5),
                    fontSize: 12.sp,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '₹${expense.amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14.sp,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    ));
  }


  Widget _navButton({
    required BuildContext context,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            icon,
            size: 22,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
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
