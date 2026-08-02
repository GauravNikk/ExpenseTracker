import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import 'package:tracker/data/models/expense.dart';
import 'package:tracker/presentation/bloc/expense_bloc/expense_bloc.dart';
import 'package:tracker/presentation/bloc/expense_bloc/expense_state.dart';
import 'package:tracker/presentation/bloc/expense_bloc/expense_event.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/ai_insight_service.dart';
import '../../widgets/scanned_items_helper.dart';

class MonthlyExpensesScreen extends StatefulWidget {
  const MonthlyExpensesScreen({super.key});

  @override
  State<MonthlyExpensesScreen> createState() => _MonthlyExpensesScreenState();
}

class _MonthlyExpensesScreenState extends State<MonthlyExpensesScreen> {
  DateTime _selectedDate = DateTime(DateTime.now().year, DateTime.now().month, 1);

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        final theme = Theme.of(context);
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
    if (picked != null) {
      setState(() {
        _selectedDate = DateTime(picked.year, picked.month, 1);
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
          'Monthly Expenses',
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
              final monthlyExpenses = state.expenses.where((e) =>
                e.date.year == _selectedDate.year &&
                e.date.month == _selectedDate.month
              ).toList();

              final totalMonthly = monthlyExpenses.fold(0.0, (sum, e) => sum + e.amount);

              // Get number of days in selected month
              final daysInMonth = DateUtils.getDaysInMonth(_selectedDate.year, _selectedDate.month);

              // Group by day of month (1 to daysInMonth)
              final dailyMap = <int, double>{};
              for (int d = 1; d <= daysInMonth; d++) {
                dailyMap[d] = 0.0;
              }
              for (final expense in monthlyExpenses) {
                dailyMap[expense.date.day] = (dailyMap[expense.date.day] ?? 0.0) + expense.amount;
              }

              final spots = dailyMap.entries
                  .map((entry) => FlSpot(entry.key.toDouble(), entry.value))
                  .toList();

              // Group by category
              final categoryData = <ExpenseCategory, double>{};
              for (final expense in monthlyExpenses) {
                categoryData[expense.category] =
                    (categoryData[expense.category] ?? 0) + expense.amount;
              }

              final topCategoryEntry = categoryData.isNotEmpty
                  ? categoryData.entries.reduce((a, b) => a.value > b.value ? a : b)
                  : null;

              return Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Month Selector Banner
                      Container(
                        width: double.infinity,
                        child: Row(
                          children: [
                            _navButton(
                              context: context,
                              icon: Icons.chevron_left,
                              onTap: () {
                                setState(() {
                                  _selectedDate = DateTime(_selectedDate.year, _selectedDate.month - 1, 1);
                                });
                              },
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _selectDate(context),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.calendar_month,
                                      size: 18.sp,
                                      color: theme.colorScheme.primary,
                                    ),
                                    SizedBox(width: 8.w),
                                    Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          DateFormat('MMMM yyyy').format(_selectedDate),
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 12.sp,
                                            fontWeight: FontWeight.bold,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        SizedBox(height: 2.h),
                                        Text(
                                          'Total: ₹${totalMonthly.toStringAsFixed(2)}',
                                          style: TextStyle(
                                            fontSize: 11.sp,
                                            fontWeight: FontWeight.w900,
                                            color: theme.colorScheme.primary,
                                          ),
                                        ),
                                      ],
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
                                  _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + 1, 1);
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      if (monthlyExpenses.isNotEmpty && topCategoryEntry != null) ...[
                        SizedBox(height: 8.h),
                        Center(
                          child: Text(
                            'Insight: Most expense on ${topCategoryEntry.key.displayName} (₹${topCategoryEntry.value.toStringAsFixed(2)})',
                            style: TextStyle(
                              fontSize: 10.sp,
                              color: theme.colorScheme.onSurface.withOpacity(0.6),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                      SizedBox(height: 12.h),
                      _buildAiSnippet(monthlyExpenses, theme),
                      SizedBox(height: 12.h),

                      // Summary Cards
                      Row(
                        children: [
                          Expanded(
                            child: _buildSummaryCard(
                              'Total Spent',
                              '₹${totalMonthly.toStringAsFixed(2)}',
                              theme.colorScheme.primary,
                              theme,
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: _buildSummaryCard(
                              'Transactions',
                              '${monthlyExpenses.length}',
                              Colors.blue,
                              theme,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12.h),
                      Row(
                        children: [
                          Expanded(
                            child: _buildSummaryCard(
                              'Avg/Transaction',
                              '₹${(monthlyExpenses.isNotEmpty ? totalMonthly / monthlyExpenses.length : 0).toStringAsFixed(2)}',
                              Colors.orange,
                              theme,
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: _buildSummaryCard(
                              'Categories',
                              '${categoryData.length}',
                              Colors.purple,
                              theme,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 24.h),

                      // Daily Spending Chart
                      if (monthlyExpenses.isNotEmpty) ...[
                        Text(
                          'Daily Spending Trend',
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        Container(
                          height: 220.h,
                          padding: EdgeInsets.all(12.w),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(16.r),
                            border: Border.all(color: AppColors.secondary.withOpacity(0.2)),
                          ),
                          child: LineChart(
                            LineChartData(
                              minX: 1,
                              maxX: daysInMonth.toDouble(),
                              minY: 0,
                              gridData: const FlGridData(show: false),
                              titlesData: FlTitlesData(
                                show: true,
                                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    interval: 5,
                                    getTitlesWidget: (value, meta) {
                                      final day = value.toInt();
                                      if (day >= 1 && day <= daysInMonth) {
                                        return Text(
                                          '$day',
                                          style: TextStyle(fontSize: 9.sp, color: theme.colorScheme.onSurface.withOpacity(0.6)),
                                        );
                                      }
                                      return const SizedBox();
                                    },
                                  ),
                                ),
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 45.w,
                                    getTitlesWidget: (value, meta) {
                                      return Text(
                                        '₹${value.toInt()}',
                                        style: TextStyle(fontSize: 9.sp, color: theme.colorScheme.onSurface.withOpacity(0.6)),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              borderData: FlBorderData(show: false),
                              lineBarsData: [
                                LineChartBarData(
                                  spots: spots,
                                  isCurved: true,
                                  color: theme.colorScheme.primary,
                                  barWidth: 3.w,
                                  isStrokeCapRound: true,
                                  dotData: FlDotData(
                                    show: true,
                                    getDotPainter: (spot, percent, barData, index) {
                                      return FlDotCirclePainter(
                                        radius: spot.y > 0 ? 3.w : 0.0,
                                        color: theme.colorScheme.primary,
                                        strokeWidth: 1.w,
                                        strokeColor: theme.colorScheme.onPrimary,
                                      );
                                    },
                                  ),
                                  belowBarData: BarAreaData(
                                    show: true,
                                    gradient: LinearGradient(
                                      colors: [
                                        theme.colorScheme.primary.withOpacity(0.25),
                                        theme.colorScheme.primary.withOpacity(0.0),
                                      ],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 24.h),
                      ],

                      // Category Breakdown
                      if (categoryData.isNotEmpty) ...[
                        Text(
                          'Category Breakdown',
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        ...categoryData.entries.map((entry) => _buildCategoryItem(
                          entry.key,
                          entry.value,
                          totalMonthly,
                          theme,
                        )),
                        SizedBox(height: 24.h),
                      ],

                      // Monthly Expenses List
                      Text(
                        'Monthly Expenses List',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      SizedBox(height: 12.h),
                      if (monthlyExpenses.isEmpty)
                        Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 24.h),
                            child: Text(
                              'No expenses in this month.',
                              style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.5), fontSize: 12.sp),
                            ),
                          ),
                        )
                      else
                        ...monthlyExpenses.map((expense) => _buildExpenseItem(expense, theme)),
                    ],
                  ),
                ),
              );
            }

            if (state is ExpenseError) {
              return Center(
                child: Text(
                  state.message,
                  style: TextStyle(color: theme.colorScheme.error, fontSize: 12.sp),
                ),
              );
            }

            return const SizedBox();
          },
        ),
      ),
    );
  }

  Widget _buildSummaryCard(String title, String value, Color color, ThemeData theme) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.secondary.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
              fontSize: 11.sp,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            value,
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryItem(ExpenseCategory category, double amount, double total, ThemeData theme) {
    final percentage = (amount / total) * 100;
    final color = _getCategoryColor(category);

    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.secondary.withOpacity(0.2)),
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
                Text(
                  category.displayName,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12.sp,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 4.h),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4.r),
                        child: LinearProgressIndicator(
                          value: percentage / 100,
                          backgroundColor: theme.colorScheme.outline.withOpacity(0.1),
                          color: color,
                          minHeight: 4.h,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      '${percentage.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(width: 12.w),
          Text(
            '₹${amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12.sp,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseItem(Expense expense, ThemeData theme) {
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
        border: Border.all(color: AppColors.secondary.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 36.w,
            height: 36.w,
            decoration: BoxDecoration(
              color: _getCategoryColor(expense.category).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Icon(
              _getCategoryIcon(expense.category),
              color: _getCategoryColor(expense.category),
              size: 16.sp,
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
                    fontSize: 12.sp,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  '${expense.category.displayName} • ${DateFormat('MMM d, yyyy').format(expense.date)}',
                  style: TextStyle(
                    color: theme.colorScheme.onSurface.withOpacity(0.5),
                    fontSize: 11.sp,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12.w),
          Text(
            '₹${expense.amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12.sp,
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
      borderRadius: BorderRadius.circular(12.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: SizedBox(
          width: 40.w,
          height: 40.w,
          child: Icon(
            icon,
            size: 22.sp,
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
