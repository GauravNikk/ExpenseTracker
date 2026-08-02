import 'package:dartz/dartz.dart';
import '../../core/errors/failure.dart';
import '../entities/expense_entity.dart';

abstract class IExpenseRepository {
  Future<Either<Failure, List<ExpenseEntity>>> getExpenses();
  Future<Either<Failure, void>> addExpense(ExpenseEntity expense);
  Future<Either<Failure, void>> updateExpense(ExpenseEntity expense);
  Future<Either<Failure, void>> deleteExpense(String id);
  Future<Either<Failure, ExpenseEntity>> scanReceipt(String imagePath);
  Future<Either<Failure, void>> syncExpenses();
}
