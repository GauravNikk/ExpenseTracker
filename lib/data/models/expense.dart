import 'package:hive/hive.dart';
import 'package:equatable/equatable.dart';

part 'expense.g.dart';

@HiveType(typeId: 0)
enum ExpenseCategory {
  @HiveField(0)
  food('Food & Dining'),
  @HiveField(1)
  transport('Transportation'),
  @HiveField(2)
  shopping('Shopping'),
  @HiveField(3)
  entertainment('Entertainment'),
  @HiveField(4)
  utilities('Utilities'),
  @HiveField(5)
  healthcare('Healthcare'),
  @HiveField(6)
  education('Education'),
  @HiveField(7)
  other('Other');

  final String displayName;
  const ExpenseCategory(this.displayName);
}

@HiveType(typeId: 1)
class Expense extends Equatable {
  @HiveField(0)
  final String id;
  @HiveField(1)
  final String title;
  @HiveField(2)
  final double amount;
  @HiveField(3)
  final DateTime date;
  @HiveField(4)
  final ExpenseCategory category;
  @HiveField(5)
  final String? note;

  const Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.category,
    this.note,
  });

  Expense copyWith({
    String? id,
    String? title,
    double? amount,
    DateTime? date,
    ExpenseCategory? category,
    String? note,
  }) {
    return Expense(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      category: category ?? this.category,
      note: note ?? this.note,
    );
  }

  @override
  List<Object?> get props => [
    id, title, amount, date, category, note,
  ];
}