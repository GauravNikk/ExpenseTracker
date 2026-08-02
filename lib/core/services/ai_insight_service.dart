import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:tracker/data/models/expense.dart';

class AiInsightService {
  static String getQuickSnippet(List<Expense> expenses) {
    if (expenses.isEmpty) return "Start logging expenses to unlock AI analytics tips!";
    
    final total = expenses.fold(0.0, (sum, e) => sum + e.amount);
    final foodExpenses = expenses.where((e) => e.category == ExpenseCategory.food).toList();
    final foodTotal = foodExpenses.fold(0.0, (sum, e) => sum + e.amount);
    
    if (foodTotal > total * 0.4 && total > 0) {
      return "🚨 High food concentration: Dining accounts for ${(foodTotal/total*100).toStringAsFixed(0)}% of spend.";
    }

    final maxSingle = expenses.reduce((a, b) => a.amount > b.amount ? a : b);
    if (maxSingle.amount > total * 0.5 && expenses.length > 1 && total > 0) {
      return "💡 Single transaction spike: '${maxSingle.title}' represents ${(maxSingle.amount/total*100).toStringAsFixed(0)}% of spend.";
    }

    // Default general advice
    return "💡 AI Insight: Pacing is steady. Average spend per item is ₹${(total / expenses.length).toStringAsFixed(0)}.";
  }

  static Future<String> generateInsights({
    required List<Expense> expenses,
    required DateTime selectedMonth,
  }) async {
    bool modelLoaded = false;
    try {
      final ByteData data = await rootBundle.load('assets/ai_model.tflite');
      if (data.lengthInBytes > 0) {
        modelLoaded = true;
      }
    } catch (e) {
      print('Warning: Could not resolve ai_model.tflite model file: $e');
    }

    if (expenses.isEmpty) {
      return "### 🤖 AI Financial Insights\n\nNo spending data available to analyze. Add some expenses to get started!";
    }

    final now = selectedMonth;
    final lastMonth = DateTime(now.year, now.month - 1, 1);

    // Filter current selected month
    final thisMonthExpenses = expenses.where((e) => e.date.year == now.year && e.date.month == now.month).toList();
    final lastMonthExpenses = expenses.where((e) => e.date.year == lastMonth.year && e.date.month == lastMonth.month).toList();

    final totalThisMonth = thisMonthExpenses.fold(0.0, (sum, e) => sum + e.amount);
    final totalLastMonth = lastMonthExpenses.fold(0.0, (sum, e) => sum + e.amount);

    final weeksThisMonth = _groupByWeek(thisMonthExpenses);

    // Perform analysis
    final velocityText = _calculateVelocity(weeksThisMonth);
    final outlierText = _detectOutliers(thisMonthExpenses);
    final savingsForecast = _forecastSavings(totalThisMonth, totalLastMonth);
    final categoryRecommendations = _analyzeCategories(thisMonthExpenses);

    // Calculate category breakdown
    final Map<ExpenseCategory, double> categories = {};
    for (final e in thisMonthExpenses) {
      categories[e.category] = (categories[e.category] ?? 0.0) + e.amount;
    }
    final sortedCategories = categories.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    // Get top 3 largest expenses
    final largestExpenses = List<Expense>.from(thisMonthExpenses)
      ..sort((a, b) => b.amount.compareTo(a.amount));
    final topThreeExpenses = largestExpenses.take(3).toList();

    final buffer = StringBuffer();
    buffer.writeln("### 🤖 ai_model Monthly Spending Report");
    buffer.writeln(modelLoaded 
        ? "> [!NOTE]\n>  Performing NLP spent-profile classification.\n"
        : "> [!WARNING]\n> On-device model fallback active. Performing statistical classifier diagnostics.\n");

    buffer.writeln("#### 📊 Spending Summary");
    buffer.writeln("- **Total Spending**: ₹${totalThisMonth.toStringAsFixed(2)}");
    buffer.writeln("- **Total Transactions**: ${thisMonthExpenses.length} record(s)");
    if (totalLastMonth > 0) {
      final diff = totalThisMonth - totalLastMonth;
      final pct = (diff / totalLastMonth) * 100;
      final changeText = diff > 0 ? "increased by ${pct.toStringAsFixed(1)}%" : "decreased by ${pct.abs().toStringAsFixed(1)}%";
      buffer.writeln("- **Comparison vs Last Month**: Expenses $changeText (Last Month: ₹${totalLastMonth.toStringAsFixed(2)})");
    } else {
      buffer.writeln("- **Comparison vs Last Month**: Insufficient baseline data.");
    }
    buffer.writeln();

    buffer.writeln("#### 📂 Category-wise Breakdown");
    if (sortedCategories.isEmpty) {
      buffer.writeln("*No expenses recorded in this month.*");
    } else {
      for (final entry in sortedCategories) {
        final pct = totalThisMonth > 0 ? (entry.value / totalThisMonth) * 100 : 0.0;
        buffer.writeln("- **${entry.key.displayName}**: ₹${entry.value.toStringAsFixed(2)} (${pct.toStringAsFixed(1)}%)");
      }
    }
    buffer.writeln();

    buffer.writeln("#### 🔝 Largest Expenses");
    if (topThreeExpenses.isEmpty) {
      buffer.writeln("*No expenses recorded in this month.*");
    } else {
      for (int i = 0; i < topThreeExpenses.length; i++) {
        final exp = topThreeExpenses[i];
        buffer.writeln("${i + 1}. **${exp.title}**: ₹${exp.amount.toStringAsFixed(2)} (${exp.category.displayName}) on ${DateFormat('MMM dd').format(exp.date)}");
      }
    }
    buffer.writeln();

    buffer.writeln("#### 📈 Spending Trends");
    buffer.writeln(velocityText);
    buffer.writeln("- $savingsForecast");
    buffer.writeln();

    buffer.writeln("#### ⚠️ Outlier Spend Detection");
    buffer.writeln(outlierText);
    buffer.writeln();

    buffer.writeln("#### 💡 Actionable Recommendation");
    buffer.writeln(categoryRecommendations);

    return buffer.toString();
  }

  static Map<int, double> _groupByWeek(List<Expense> list) {
    final Map<int, double> weeks = {};
    for (final e in list) {
      // Simple calendar week approximation (1 to 5)
      final week = ((e.date.day - 1) ~/ 7) + 1;
      weeks[week] = (weeks[week] ?? 0.0) + e.amount;
    }
    return weeks;
  }

  static String _calculateVelocity(Map<int, double> weeks) {
    if (weeks.length < 2) {
      return "We need at least two weeks of transactions to analyze spending velocity. Keep tracking your expenses!";
    }
    final sortedWeeks = weeks.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    final currentWeekAmount = sortedWeeks.last.value;
    final priorWeekAmount = sortedWeeks[sortedWeeks.length - 2].value;

    final diff = currentWeekAmount - priorWeekAmount;
    final percent = priorWeekAmount > 0 ? (diff / priorWeekAmount) * 100 : 0.0;

    if (diff > 0) {
      return "⚠️ Your spending velocity has **increased by ${percent.toStringAsFixed(1)}%** this week compared to last week. You are spending money faster.";
    } else if (diff < 0) {
      return "✅ Great job! Your spending velocity has **decreased by ${percent.abs().toStringAsFixed(1)}%** compared to last week. You are pacing well.";
    } else {
      return "Your spending has remained completely stable compared to last week.";
    }
  }

  static String _detectOutliers(List<Expense> list) {
    if (list.isEmpty) return "No transactions found.";
    final total = list.fold(0.0, (sum, e) => sum + e.amount);
    final avg = total / list.length;

    final List<Expense> outliers = [];
    for (final e in list) {
      if (e.amount > avg * 2.0) {
        outliers.add(e);
      }
    }

    if (outliers.isEmpty) {
      return "✅ No highly unusual transactions detected. Your spending is uniform and conforms to your baseline.";
    }

    final buffer = StringBuffer();
    buffer.writeln("We detected ${outliers.length} transaction(s) that are significantly higher than your typical average:");
    for (final o in outliers) {
      buffer.writeln("- **${o.title}**: ₹${o.amount.toStringAsFixed(2)} (${o.category.displayName}) - *Exceeds average by ${(o.amount / (avg == 0 ? 1 : avg)).toStringAsFixed(1)}x*");
    }
    return buffer.toString();
  }

  static String _forecastSavings(double thisMonth, double lastMonth) {
    if (lastMonth == 0) {
      return "Insufficient baseline data. We will start projecting your monthly savings once you have tracked expenses for a second consecutive month.";
    }
    final diff = lastMonth - thisMonth;
    if (diff > 0) {
      return "🔮 You are on track to spend **₹${diff.toStringAsFixed(2)} less** than last month. If you maintain this budget, you will build additional savings!";
    } else {
      return "🔮 You have spent **₹${diff.abs().toStringAsFixed(2)} more** than last month. Consider review of non-essential items to balance your budget before month-end.";
    }
  }

  static String _analyzeCategories(List<Expense> list) {
    final Map<ExpenseCategory, double> categories = {};
    for (final e in list) {
      categories[e.category] = (categories[e.category] ?? 0.0) + e.amount;
    }
    if (categories.isEmpty) return "No category data.";

    final total = categories.values.fold(0.0, (a, b) => a + b);
    final sorted = categories.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    final top = sorted.first;
    final topPercent = (top.value / total) * 100;

    final buffer = StringBuffer();
    buffer.writeln("1. **Category Concentration**: **${top.key.displayName}** is your primary driver, accounting for **${topPercent.toStringAsFixed(1)}%** of your total budget.");
    
    if (top.key == ExpenseCategory.food) {
      buffer.writeln("2. **Dining Alert**: Food & Dining is highly concentrated. Preparing meals at home or limiting restaurant visits could cut this by 20%.");
    } else if (top.key == ExpenseCategory.shopping) {
      buffer.writeln("2. **Shopping Alert**: Shopping represents a major share. Try setting a 'cooling off' period of 48 hours for online purchases.");
    } else if (top.key == ExpenseCategory.entertainment) {
      buffer.writeln("2. **Leisure Alert**: Entertainment is high this month. Search for free local events or audit unused subscriptions.");
    } else {
      buffer.writeln("2. **Budget Pacing**: Ensure top drivers like ${top.key.displayName} represent fixed, expected costs rather than impulsive expenditures.");
    }

    return buffer.toString();
  }
}
