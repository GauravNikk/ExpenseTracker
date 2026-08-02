import 'package:hive/hive.dart';
import 'package:tracker/data/models/expense.dart';
import 'package:tracker/core/constants/app_constants.dart';
import 'package:tracker/core/errors/exceptions.dart';

abstract class ExpenseLocalDataSource {
  Future<List<Expense>> getExpenses();
  Future<Expense> addExpense(Expense expense);
  Future<Expense> updateExpense(Expense expense);
  Future<void> deleteExpense(String id);
  Future<void> clearExpenses();
}

class HiveExpenseLocalDataSource implements ExpenseLocalDataSource {
  late Box<Expense> _expenseBox;

  HiveExpenseLocalDataSource() {
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      _expenseBox = await Hive.openBox<Expense>(AppConstants.expenseBoxName);
    } catch (e) {
      throw DatabaseException('Failed to open expense box: ${e.toString()}');
    }
  }

  @override
  Future<List<Expense>> getExpenses() async {
    try {
      await _initialize();
      return _expenseBox.values.toList();
    } catch (e) {
      throw DatabaseException('Failed to get expenses: ${e.toString()}');
    }
  }

  @override
  Future<Expense> addExpense(Expense expense) async {
    try {
      await _initialize();
      await _expenseBox.put(expense.id, expense);
      return expense;
    } catch (e) {
      throw DatabaseException('Failed to add expense: ${e.toString()}');
    }
  }

  @override
  Future<Expense> updateExpense(Expense expense) async {
    try {
      await _initialize();
      await _expenseBox.put(expense.id, expense);
      return expense;
    } catch (e) {
      throw DatabaseException('Failed to update expense: ${e.toString()}');
    }
  }

  @override
  Future<void> deleteExpense(String id) async {
    try {
      await _initialize();
      await _expenseBox.delete(id);
    } catch (e) {
      throw DatabaseException('Failed to delete expense: ${e.toString()}');
    }
  }

  @override
  Future<void> clearExpenses() async {
    try {
      await _initialize();
      await _expenseBox.clear();
    } catch (e) {
      throw DatabaseException('Failed to clear expenses: ${e.toString()}');
    }
  }
}