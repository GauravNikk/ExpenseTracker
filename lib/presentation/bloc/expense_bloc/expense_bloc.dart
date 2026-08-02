import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tracker/presentation/bloc/expense_bloc/expense_event.dart';
import 'package:tracker/presentation/bloc/expense_bloc/expense_state.dart';
import 'package:tracker/data/repositories/expense_repository_impl.dart';

class ExpenseBloc extends Bloc<ExpenseEvent, ExpenseState> {
  final ExpenseRepository _repository;
  StreamSubscription? _boxSubscription;

  ExpenseBloc(this._repository) : super(ExpenseInitial()) {
    on<LoadExpensesEvent>(_onLoadExpenses);
    on<AddExpenseEvent>(_onAddExpense);
    on<UpdateExpenseEvent>(_onUpdateExpense);
    on<DeleteExpenseEvent>(_onDeleteExpense);

    _subscribeToBoxChanges();
  }

  void _subscribeToBoxChanges() {
    _boxSubscription = _repository.watchExpenses().listen((_) {
      add(LoadExpensesEvent());
    });
  }

  @override
  Future<void> close() {
    _boxSubscription?.cancel();
    return super.close();
  }

  Future<void> _onLoadExpenses(
      LoadExpensesEvent event,
      Emitter<ExpenseState> emit,
      ) async {
    emit(ExpenseLoading());
    try {
      final expenses = await _repository.getExpenses();
      expenses.sort((a, b) => b.date.compareTo(a.date));
      emit(ExpenseLoaded(expenses));
    } catch (e) {
      emit(ExpenseError('Failed to load expenses: ${e.toString()}'));
    }
  }

  Future<void> _onAddExpense(
      AddExpenseEvent event,
      Emitter<ExpenseState> emit,
      ) async {
    emit(ExpenseLoading());
    try {
      await _repository.addExpense(event.expense);
      final expenses = await _repository.getExpenses();
      expenses.sort((a, b) => b.date.compareTo(a.date));
      emit(ExpenseLoaded(expenses));
    } catch (e) {
      emit(ExpenseError('Failed to add expense: ${e.toString()}'));
    }
  }

  Future<void> _onUpdateExpense(
      UpdateExpenseEvent event,
      Emitter<ExpenseState> emit,
      ) async {
    emit(ExpenseLoading());
    try {
      await _repository.updateExpense(event.expense);
      final expenses = await _repository.getExpenses();
      expenses.sort((a, b) => b.date.compareTo(a.date));
      emit(ExpenseLoaded(expenses));
    } catch (e) {
      emit(ExpenseError('Failed to update expense: ${e.toString()}'));
    }
  }

  Future<void> _onDeleteExpense(
      DeleteExpenseEvent event,
      Emitter<ExpenseState> emit,
      ) async {
    emit(ExpenseLoading());
    try {
      await _repository.deleteExpense(event.id);
      final expenses = await _repository.getExpenses();
      expenses.sort((a, b) => b.date.compareTo(a.date));
      emit(ExpenseLoaded(expenses));
    } catch (e) {
      emit(ExpenseError('Failed to delete expense: ${e.toString()}'));
    }
  }
}