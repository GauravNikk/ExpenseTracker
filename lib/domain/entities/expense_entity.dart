import 'package:equatable/equatable.dart';

class ExpenseEntity extends Equatable {
  final String id;
  final String title;
  final double amount;
  final DateTime date;
  final String category;
  final String? receiptImageUrl;
  final String? description;

  const ExpenseEntity({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.category,
    this.receiptImageUrl,
    this.description,
  });

  @override
  List<Object?> get props => [
        id,
        title,
        amount,
        date,
        category,
        receiptImageUrl,
        description,
      ];
}
