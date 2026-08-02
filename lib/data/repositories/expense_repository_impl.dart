import 'package:hive/hive.dart';
import 'package:tracker/data/models/expense.dart';
import 'package:tracker/core/constants/app_constants.dart';

abstract class ExpenseRepository {
  Future<List<Expense>> getExpenses();
  Future<Expense> addExpense(Expense expense);
  Future<Expense> updateExpense(Expense expense);
  Future<void> deleteExpense(String id);
  Stream<void> watchExpenses();
}

class HiveExpenseRepository implements ExpenseRepository {
  late Box<Expense> _expenseBox;

  HiveExpenseRepository() {
    _initialize();
  }

  Future<void> _initialize() async {
    _expenseBox = await Hive.openBox<Expense>(AppConstants.expenseBoxName);
  }

  @override
  Future<List<Expense>> getExpenses() async {
    await _initialize();
    return _expenseBox.values.toList();
  }

  @override
  Future<Expense> addExpense(Expense expense) async {
    await _initialize();
    await _expenseBox.put(expense.id, expense);
    return expense;
  }

  @override
  Future<Expense> updateExpense(Expense expense) async {
    await _initialize();
    await _expenseBox.put(expense.id, expense);
    return expense;
  }

  @override
  Future<void> deleteExpense(String id) async {
    await _initialize();
    await _expenseBox.delete(id);
  }

  @override
  Stream<void> watchExpenses() {
    return Hive.box<Expense>(AppConstants.expenseBoxName).watch();
  }
}