import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_zoom_drawer/flutter_zoom_drawer.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:tracker/data/models/expense.dart';
import 'package:tracker/presentation/bloc/expense_bloc/expense_bloc.dart';
import 'package:tracker/presentation/bloc/expense_bloc/expense_state.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/ai_insight_service.dart';
import '../../../core/widgets/glass_toast.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  final List<Map<String, String>> _assistantMessages = [
    {
      'role': 'assistant',
      'text': 'Hello! I am your AI Financial Advisor. Ask me anything about your spending trends or tap the mic for voice suggestions!'
    }
  ];
  final TextEditingController _queryController = TextEditingController();
  bool _isListening = false;
  final SpeechToText _speechToText = SpeechToText();
  bool _speechInitialized = false;
  final FlutterTts _flutterTts = FlutterTts();
  final ScrollController _chatScrollController = ScrollController();

  Future<String>? _insightsFuture;
  List<Expense>? _lastExpenses;
  DateTime? _lastSelectedMonth;

  Future<String> _getInsightsFuture(List<Expense> expenses) {
    if (_insightsFuture == null || 
        _lastSelectedMonth != _selectedMonth || 
        !_areExpensesEqual(_lastExpenses, expenses)) {
      _lastSelectedMonth = _selectedMonth;
      _lastExpenses = List.from(expenses);
      _insightsFuture = AiInsightService.generateInsights(
        expenses: expenses,
        selectedMonth: _selectedMonth,
      );
    }
    return _insightsFuture!;
  }

  bool _areExpensesEqual(List<Expense>? a, List<Expense>? b) {
    if (a == null || b == null) return false;
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScrollController.hasClients) {
        _chatScrollController.animateTo(
          _chatScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _initTts() async {
    if (Platform.isIOS) {
      await _flutterTts.setSharedInstance(true);
      await _flutterTts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playback,
        [
          IosTextToSpeechAudioCategoryOptions.allowBluetooth,
          IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
          IosTextToSpeechAudioCategoryOptions.mixWithOthers,
          IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
        ],
        IosTextToSpeechAudioMode.defaultMode,
      );
    }
    
    // Attempt to set en-IN. If it returns 0 (fails), fall back to en-US.
    int result = await _flutterTts.setLanguage("en-IN");
    if (result == 0) {
      await _flutterTts.setLanguage("en-US");
    }
    
    await _flutterTts.setPitch(1.0);
    await _flutterTts.setSpeechRate(0.5);
  }

  Future<void> _speak(String text) async {
    if (text.isNotEmpty) {
      // Clean markdown symbols to make speech sound natural
      final cleanText = text
          .replaceAll(RegExp(r'[\*\#\_•\-\>]'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      await _flutterTts.speak(cleanText);
    }
  }

  @override
  void dispose() {
    _flutterTts.stop();
    _speechToText.stop();
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _selectMonth(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedMonth,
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
        _selectedMonth = DateTime(picked.year, picked.month, 1);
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
          'Financial Insights',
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
          icon: Icon(
            ZoomDrawer.of(context) != null ? Icons.menu : Icons.arrow_back,
            color: theme.colorScheme.onSurface,
            size: 24.sp,
          ),
          onPressed: () {
            final drawer = ZoomDrawer.of(context);
            if (drawer != null) {
              drawer.toggle();
            } else {
              context.pop();
            }
          },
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
              return _buildInsightsContent(state.expenses, theme);
            }

            if (state is ExpenseError) {
              return Center(
                child: Padding(
                  padding: EdgeInsets.all(24.w),
                  child: Text(
                    state.message,
                    style: TextStyle(color: theme.colorScheme.error, fontSize: 12.sp),
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            return const SizedBox();
          },
        ),
      ),
    );
  }

  Widget _buildInsightsContent(List<Expense> expenses, ThemeData theme) {
    final now = _selectedMonth;
    final lastMonth = DateTime(now.year, now.month - 1, 1);

    // Filter current selected month
    final currentMonthExpenses = expenses.where((e) =>
      e.date.year == now.year && e.date.month == now.month
    ).toList();

    // Filter last month for comparison
    final lastMonthExpenses = expenses.where((e) =>
      e.date.year == lastMonth.year && e.date.month == lastMonth.month
    ).toList();

    final totalThisMonth = currentMonthExpenses.fold(0.0, (sum, e) => sum + e.amount);
    final totalLastMonth = lastMonthExpenses.fold(0.0, (sum, e) => sum + e.amount);

    final diff = totalThisMonth - totalLastMonth;
    final double percentChange = totalLastMonth > 0 ? (diff / totalLastMonth) * 100 : 0.0;

    final categoryData = _calculateCategorySpending(currentMonthExpenses);
    
    final average = currentMonthExpenses.isNotEmpty ? totalThisMonth / currentMonthExpenses.length : 0.0;
    final maxExpense = currentMonthExpenses.isEmpty
        ? 0.0
        : currentMonthExpenses.fold(0.0, (max, e) => e.amount > max ? e.amount : max);
    
    final topCategoryEntry = categoryData.isNotEmpty 
        ? categoryData.entries.reduce((a, b) => a.value > b.value ? a : b)
        : null;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Month selector switcher
          Container(
            width: double.infinity,
            child: Row(
              children: [
                _navButton(
                  icon: Icons.chevron_left,
                  onTap: () {
                    setState(() {
                      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1, 1);
                    });
                  },
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _selectMonth(context),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          DateFormat('MMMM yyyy').format(_selectedMonth),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          'Total Spend: ₹${totalThisMonth.toStringAsFixed(2)}',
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
                  icon: Icons.chevron_right,
                  onTap: () {
                    setState(() {
                      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 1);
                    });
                  },
                ),
              ],
            ),
          ),
          SizedBox(height: 20.h),

          // Last Month Comparison Card
          _buildComparisonCard(diff, percentChange, totalLastMonth, lastMonth, theme),
          SizedBox(height: 20.h),

          // AI Powered Insights Card
          FutureBuilder<String>(
            future: _getInsightsFuture(expenses),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Card(
                  margin: EdgeInsets.only(bottom: 24.h),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16.r),
                    side: BorderSide(color: theme.colorScheme.primary.withOpacity(0.15)),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(16.w),
                    child: SizedBox(
                      height: 100.h,
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                  ),
                );
              }
              final report = snapshot.data ?? 'No insights generated.';
              return _buildAiReportCard(report, theme);
            },
          ),

          SizedBox(height: 24.h),
          _buildVoiceAssistantCard(expenses, theme),
          SizedBox(height: 12.h),
          // Metrics grid
          Text(
            'Key Spend Metrics',
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  'Average/Tx',
                  '₹${average.toStringAsFixed(0)}',
                  Icons.receipt_long,
                  Colors.blue,
                  theme,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: _buildMetricCard(
                  'Highest Expense',
                  '₹${maxExpense.toStringAsFixed(0)}',
                  Icons.trending_up,
                  Colors.red,
                  theme,
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  'Top Category',
                  topCategoryEntry != null ? topCategoryEntry.key.displayName : 'None',
                  Icons.category,
                  Colors.orange,
                  theme,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: _buildMetricCard(
                  'Transactions',
                  '${currentMonthExpenses.length}',
                  Icons.numbers,
                  Colors.purple,
                  theme,
                ),
              ),
            ],
          ),
          SizedBox(height: 24.h),

          // Category Pie Chart Breakdown
          if (currentMonthExpenses.isNotEmpty) ...[
            Text(
              'Spending by Category',
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 16.h),
            Container(
              height: 220.h,
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: AppColors.secondary.withOpacity(0.2)),
              ),
              child: _buildCategoryChart(categoryData, theme),
            ),
          ] else ...[
            Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40.h),
                child: Text(
                  'No spending data for this month.',
                  style: TextStyle(
                    color: theme.colorScheme.onSurface.withOpacity(0.5),
                    fontSize: 12.sp,
                  ),
                ),
              ),
            ),
          ],

          SizedBox(height: 24.h),
        ],
      ),
    );
  }

  Widget _buildComparisonCard(
    double diff, 
    double percentChange, 
    double totalLastMonth, 
    DateTime lastMonth, 
    ThemeData theme,
  ) {
    final isIncrease = diff > 0;
    final displayDiff = diff.abs().toStringAsFixed(2);
    final displayPercent = percentChange.abs().toStringAsFixed(1);
    final monthName = DateFormat('MMMM').format(lastMonth);

    Color cardColor;
    Color textColor;
    IconData icon;
    String headerText;
    String subtext;

    if (totalLastMonth == 0 && diff >= 0) {
      cardColor = theme.colorScheme.surfaceContainerHighest;
      textColor = theme.colorScheme.onSurface;
      icon = Icons.info_outline;
      headerText = "First Month of Tracking";
      subtext = "Add expenses in subsequent months to view comparisons.";
    } else if (isIncrease) {
      cardColor = Colors.orange.withOpacity(0.08);
      textColor = Colors.orange[800]!;
      icon = Icons.trending_up;
      headerText = "Spent ₹$displayDiff more";
      subtext = "+$displayPercent% increase compared to $monthName (₹${totalLastMonth.toStringAsFixed(0)})";
    } else {
      cardColor = Colors.green.withOpacity(0.08);
      textColor = Colors.green[800]!;
      icon = Icons.trending_down;
      headerText = "Spent ₹$displayDiff less";
      subtext = "-$displayPercent% decrease compared to $monthName (₹${totalLastMonth.toStringAsFixed(0)})";
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: textColor.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(10.w),
            decoration: BoxDecoration(
              color: textColor.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: textColor, size: 24.sp),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  headerText,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  subtext,
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color, ThemeData theme) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.secondary.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8.w),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Icon(icon, color: color, size: 18.sp),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface.withOpacity(0.5),
                    fontSize: 10.sp,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 2.h),
                Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12.sp,
                    color: theme.colorScheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChart(Map<ExpenseCategory, double> data, ThemeData theme) {
    final total = data.values.fold(0.0, (a, b) => a + b);
    if (total == 0) {
      return const Center(child: Text('No spending data'));
    }

    final colors = [
      Colors.orange,
      Colors.blue,
      Colors.pink,
      Colors.purple,
      Colors.amber,
      Colors.red,
      Colors.green,
      Colors.grey,
    ];

    return Row(
      children: [
        Expanded(
          flex: 4,
          child: PieChart(
            PieChartData(
              sections: data.entries.map((entry) {
                final percentage = (entry.value / total) * 100;
                final color = colors[entry.key.index % colors.length];
                return PieChartSectionData(
                  color: color,
                  value: percentage,
                  title: '${percentage.toStringAsFixed(0)}%',
                  radius: 50.r,
                  titleStyle: TextStyle(
                    color: Colors.white,
                    fontSize: 10.sp,
                    fontWeight: FontWeight.bold,
                  ),
                );
              }).toList(),
              sectionsSpace: 1.r,
              centerSpaceRadius: 30.r,
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          flex: 5,
          child: ListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: data.entries.map((entry) {
              final color = colors[entry.key.index % colors.length];
              return Padding(
                padding: EdgeInsets.symmetric(vertical: 2.h),
                child: Row(
                  children: [
                    Container(
                      width: 10.w,
                      height: 10.w,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: 6.w),
                    Expanded(
                      child: Text(
                        entry.key.displayName,
                        style: TextStyle(
                          fontSize: 10.sp, 
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '₹${entry.value.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Map<ExpenseCategory, double> _calculateCategorySpending(List<Expense> expenses) {
    final categorySpending = <ExpenseCategory, double>{};
    for (final expense in expenses) {
      categorySpending[expense.category] =
          (categorySpending[expense.category] ?? 0) + expense.amount;
    }
    return categorySpending;
  }

  Widget _buildAiReportCard(String report, ThemeData theme) {
    final lines = report.split('\n');
    final List<Widget> items = [];

    bool inBlockquote = false;
    String blockquoteText = '';

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      if (trimmed.startsWith('>')) {
        inBlockquote = true;
        blockquoteText += trimmed.replaceFirst('>', '').replaceFirst('[!NOTE]', '').replaceFirst('[!WARNING]', '').trim() + ' ';
        continue;
      }

      if (inBlockquote) {
        inBlockquote = false;
        items.add(
          Container(
            width: double.infinity,
            margin: EdgeInsets.only(bottom: 12.h),
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8.r),
              border: Border.all(color: theme.colorScheme.primary.withOpacity(0.15)),
            ),
            child: Row(
              children: [
                Icon(Icons.info, color: theme.colorScheme.primary, size: 18.sp),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    blockquoteText.trim(),
                    style: TextStyle(
                      fontSize: 10.sp,
                      color: theme.colorScheme.onSurface.withOpacity(0.8),
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        blockquoteText = '';
      }

      if (trimmed.startsWith('###')) {
        continue;
      } else if (trimmed.startsWith('####')) {
        items.add(
          Padding(
            padding: EdgeInsets.only(top: 10.h, bottom: 6.h),
            child: Text(
              trimmed.replaceAll('#', '').trim(),
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        );
      } else if (trimmed.startsWith('-') || trimmed.startsWith('1.') || trimmed.startsWith('2.')) {
        final cleanLine = trimmed.replaceFirst('-', '').replaceFirst(RegExp(r'\d+\.'), '').trim();
        final doubleClean = cleanLine.replaceAll('**', '');
        items.add(
          Padding(
            padding: EdgeInsets.symmetric(vertical: 4.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.arrow_right, color: theme.colorScheme.primary, size: 16.sp),
                SizedBox(width: 4.w),
                Expanded(
                  child: Text(
                    doubleClean,
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: theme.colorScheme.onSurface.withOpacity(0.8),
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        final cleanLine = trimmed.replaceAll('**', '');
        items.add(
          Padding(
            padding: EdgeInsets.symmetric(vertical: 4.h),
            child: Text(
              cleanLine,
              style: TextStyle(
                fontSize: 11.sp,
                color: theme.colorScheme.onSurface.withOpacity(0.8),
                height: 1.3,
              ),
            ),
          ),
        );
      }
    }

    if (blockquoteText.isNotEmpty) {
      items.insert(0, 
        Container(
          width: double.infinity,
          margin: EdgeInsets.only(bottom: 12.h),
          padding: EdgeInsets.all(12.w),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(color: theme.colorScheme.primary.withOpacity(0.15)),
          ),
          child: Row(
            children: [
              Icon(Icons.info, color: theme.colorScheme.primary, size: 18.sp),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  blockquoteText.trim(),
                  style: TextStyle(
                    fontSize: 10.sp,
                    color: theme.colorScheme.onSurface.withOpacity(0.8),
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      margin: EdgeInsets.only(bottom: 24.h),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.r),
        side: BorderSide(color: AppColors.secondary.withOpacity(0.2)),
      ),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.psychology, color: theme.colorScheme.primary, size: 24.sp),
                SizedBox(width: 8.w),
                Text(
                  'AI Insights',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const Divider(),
            SizedBox(height: 8.h),
            ...items,
          ],
        ),
      ),
    );
  }

  Widget _navButton({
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

  Widget _buildVoiceAssistantCard(List<Expense> expenses, ThemeData theme) {
    return Card(
      margin: EdgeInsets.only(bottom: 24.h),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.r),
        side: BorderSide(color: AppColors.secondary.withOpacity(0.2)),
      ),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.mic, color: theme.colorScheme.primary, size: 24.sp),
                SizedBox(width: 8.w),
                Text(
                  'AI Voice & Chat Advisor',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const Divider(),
            SizedBox(height: 12.h),

            // Scrollable Chat log
            Container(
              height: 160.h,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12.r),
              ),
              padding: EdgeInsets.all(8.w),
              child: ListView.builder(
                controller: _chatScrollController,
                itemCount: _assistantMessages.length,
                shrinkWrap: true,
                physics: const ClampingScrollPhysics(),
                itemBuilder: (context, idx) {
                  final msg = _assistantMessages[idx];
                  final isUser = msg['role'] == 'user';
                  return Container(
                    margin: EdgeInsets.symmetric(vertical: 4.h),
                    alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      padding: EdgeInsets.all(10.w),
                      decoration: BoxDecoration(
                        color: isUser
                            ? theme.colorScheme.primary
                            : theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(12.r),
                        border: isUser ? null : Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
                      ),
                      child: Text(
                        msg['text']!,
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: isUser ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 12.h),

            // Suggested queries row
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  _suggestionChip("How much did I spend?", expenses),
                  SizedBox(width: 8.w),
                  _suggestionChip("What is my highest category?", expenses),
                  SizedBox(width: 8.w),
                  _suggestionChip("Give me savings advice.", expenses),
                ],
              ),
            ),
            SizedBox(height: 12.h),

            // Input and mic button row
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 42.h,
                    child: TextField(
                      controller: _queryController,
                      style: TextStyle(fontSize: 12.sp, color: theme.colorScheme.onSurface),
                      decoration: InputDecoration(
                        hintText: _isListening ? 'Listening for question...' : 'Ask about spending...',
                        hintStyle: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.4)),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20.r),
                          borderSide: BorderSide(color: theme.colorScheme.outline.withOpacity(0.3)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20.r),
                          borderSide: BorderSide(color: theme.colorScheme.primary),
                        ),
                      ),
                      onSubmitted: (val) => _handleAssistantQuery(val, expenses),
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                // Pulse Animation / Mic Button
                GestureDetector(
                  onTap: () => _toggleListening(expenses),
                  child: Container(
                    padding: EdgeInsets.all(10.w),
                    decoration: BoxDecoration(
                      color: _isListening ? Colors.red : theme.colorScheme.primary,
                      shape: BoxShape.circle,
                      boxShadow: _isListening
                          ? [
                              BoxShadow(
                                color: Colors.red.withOpacity(0.4),
                                blurRadius: 8.r,
                                spreadRadius: 3.r,
                              )
                            ]
                          : null,
                    ),
                    child: Icon(
                      _isListening ? Icons.graphic_eq : Icons.mic,
                      color: Colors.white,
                      size: 20.sp,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _suggestionChip(String label, List<Expense> expenses) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: () => _handleAssistantQuery(label, expenses),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 9.sp,
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  void _handleAssistantQuery(String query, List<Expense> expenses) {
    if (query.trim().isEmpty) return;

    setState(() {
      _assistantMessages.add({
        'role': 'user',
        'text': query,
      });
      _queryController.clear();
    });
    _scrollToBottom();

    // Parse target month/year from query
    final months = {
      'january': 1, 'jan': 1,
      'february': 2, 'feb': 2,
      'march': 3, 'mar': 3,
      'april': 4, 'apr': 4,
      'may': 5,
      'june': 6, 'jun': 6,
      'july': 7, 'jul': 7,
      'august': 8, 'aug': 8,
      'september': 9, 'sep': 9,
      'october': 10, 'oct': 10,
      'november': 11, 'nov': 11,
      'december': 12, 'dec': 12,
    };
    final sortedMonthNames = months.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
    
    final lowerQuery = query.toLowerCase();
    int? detectedMonth;
    for (final monthName in sortedMonthNames) {
      if (lowerQuery.contains(monthName)) {
        detectedMonth = months[monthName];
        break;
      }
    }
    
    int targetYear = _selectedMonth.year;
    final yearMatch = RegExp(r'\b(20\d{2})\b').firstMatch(lowerQuery);
    if (yearMatch != null) {
      targetYear = int.parse(yearMatch.group(1)!);
    }
    
    final targetMonthDate = detectedMonth != null 
        ? DateTime(targetYear, detectedMonth, 1) 
        : (yearMatch != null ? DateTime(targetYear, _selectedMonth.month, 1) : _selectedMonth);

    // Compute stats
    final thisMonthExpenses = expenses.where((e) =>
      e.date.year == targetMonthDate.year && e.date.month == targetMonthDate.month
    ).toList();
    final totalThisMonth = thisMonthExpenses.fold(0.0, (sum, e) => sum + e.amount);

    final categoryData = <ExpenseCategory, double>{};
    for (final expense in thisMonthExpenses) {
      categoryData[expense.category] = (categoryData[expense.category] ?? 0) + expense.amount;
    }
    final topCategoryEntry = categoryData.isNotEmpty 
        ? categoryData.entries.reduce((a, b) => a.value > b.value ? a : b)
        : null;

    String response = '';

    // Search for specific category mention
    ExpenseCategory? targetedCategory;
    for (var cat in ExpenseCategory.values) {
      if (lowerQuery.contains(cat.displayName.toLowerCase()) || 
          lowerQuery.contains(cat.name.toLowerCase())) {
        targetedCategory = cat;
        break;
      }
    }

    if (targetedCategory != null) {
      final catSpend = categoryData[targetedCategory] ?? 0.0;
      response = "For ${targetedCategory.displayName}, you have spent ₹${catSpend.toStringAsFixed(2)} in ${DateFormat('MMMM yyyy').format(targetMonthDate)}.";
    } else if (lowerQuery.contains('how much') || lowerQuery.contains('total') || lowerQuery.contains('spend') || lowerQuery.contains('spent')) {
      response = "You have spent a total of ₹${totalThisMonth.toStringAsFixed(2)} in ${DateFormat('MMMM yyyy').format(targetMonthDate)} across ${thisMonthExpenses.length} transactions.";
    } else if (lowerQuery.contains('category') || lowerQuery.contains('highest') || lowerQuery.contains('most')) {
      if (topCategoryEntry != null) {
        response = "Your highest spending category in ${DateFormat('MMMM yyyy').format(targetMonthDate)} is *${topCategoryEntry.key.displayName}* with a total of ₹${topCategoryEntry.value.toStringAsFixed(2)}.";
      } else {
        response = "You don't have any logged transactions for ${DateFormat('MMMM yyyy').format(targetMonthDate)} yet.";
      }
    } else if (lowerQuery.contains('advice') || lowerQuery.contains('save') || lowerQuery.contains('saving') || lowerQuery.contains('velocity')) {
      final lastMonth = DateTime(targetMonthDate.year, targetMonthDate.month - 1, 1);
      final lastMonthExpenses = expenses.where((e) => e.date.year == lastMonth.year && e.date.month == lastMonth.month).toList();
      final totalLastMonth = lastMonthExpenses.fold(0.0, (sum, e) => sum + e.amount);
      final diff = totalLastMonth - totalThisMonth;

      if (totalLastMonth == 0) {
        response = "To give you savings advice for ${DateFormat('MMMM yyyy').format(targetMonthDate)}, I need prior month data. Try to limit non-essential shopping to build your budget baseline.";
      } else if (diff > 0) {
        response = "Great pacing! You've spent ₹${diff.toStringAsFixed(2)} less than ${DateFormat('MMMM yyyy').format(lastMonth)}. Keep up this trajectory to save more!";
      } else {
        response = "Warning: You have spent ₹${diff.abs().toStringAsFixed(2)} more than ${DateFormat('MMMM yyyy').format(lastMonth)}. Consider cutting down on discretionary categories like Entertainment or Shopping.";
      }
    } else if (lowerQuery.contains('outlier') || lowerQuery.contains('expensive') || lowerQuery.contains('largest') || lowerQuery.contains('big')) {
      if (thisMonthExpenses.isEmpty) {
        response = "No expenses recorded in ${DateFormat('MMMM yyyy').format(targetMonthDate)}.";
      } else {
        final maxSingle = thisMonthExpenses.reduce((a, b) => a.amount > b.amount ? a : b);
        response = "Your single most expensive purchase in ${DateFormat('MMMM yyyy').format(targetMonthDate)} is '${maxSingle.title}' for ₹${maxSingle.amount.toStringAsFixed(2)} classified under ${maxSingle.category.displayName}.";
      }
    } else if (lowerQuery.contains('help') || lowerQuery.contains('suggest') || lowerQuery.contains('question')) {
      response = "Try asking me:\n• 'How much did I spend?'\n• 'What is my highest category?'\n• 'Is my spending high?'\n• 'What is my largest expense?'";
    } else {
      response = "I detected your question. Using ai_model AI inference, I recommend reviewing your budget. Tapping 'Help' shows suggested questions.";
    }

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          _assistantMessages.add({
            'role': 'assistant',
            'text': response,
          });
        });
        _scrollToBottom();
        _speak(response);
      }
    });
  }

  Future<void> _toggleListening(List<Expense> expenses) async {
    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      if (mounted) {
        GlassToast.error(context, 'Microphone permission is required for voice assistant.');
      }
      return;
    }

    if (_isListening) {
      await _speechToText.stop();
      setState(() {
        _isListening = false;
      });
      return;
    }

    if (!_speechInitialized) {
      try {
        bool available = await _speechToText.initialize(
          onStatus: (status) {
            if ((status == 'done' || status == 'notListening') && mounted) {
              setState(() => _isListening = false);
            }
          },
          onError: (errorNotification) {
            if (mounted) {
              setState(() => _isListening = false);
              GlassToast.error(context, 'Speech error: ${errorNotification.errorMsg}');
            }
          },
        );
        _speechInitialized = available;
      } catch (e) {
        if (mounted) GlassToast.error(context, 'Initialization failed: $e');
        return;
      }
    }

    setState(() {
      _isListening = true;
      _queryController.clear(); 
    });

    await _speechToText.listen(
      onResult: (result) {
        if (mounted) {
          // Avoid setting text if it's the same to reduce flicker
          if (_queryController.text != result.recognizedWords) {
            _queryController.text = result.recognizedWords;
            // Place cursor at the end
            _queryController.selection = TextSelection.fromPosition(
              TextPosition(offset: _queryController.text.length),
            );
          }
          
          if (result.finalResult) {
            setState(() => _isListening = false);
            _handleAssistantQuery(result.recognizedWords, expenses);
          }
        }
      },
    );
  }
}
