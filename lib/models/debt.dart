import 'package:hive/hive.dart';

part 'debt.g.dart';

@HiveType(typeId: 3)
enum DebtType {
  @HiveField(0)
  iOwe,  // User owes someone
  @HiveField(1)
  theyOwe,  // Someone owes the user
}

@HiveType(typeId: 4)
class Debt extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String personName;

  @HiveField(2)
  double amount;

  @HiveField(3)
  DebtType type;

  @HiveField(4)
  DateTime deadline;

  @HiveField(5)
  String? description;

  @HiveField(6)
  bool isSettled;

  @HiveField(7)
  DateTime createdAt;

  Debt({
    required this.id,
    required this.personName,
    required this.amount,
    required this.type,
    required this.deadline,
    this.description,
    this.isSettled = false,
    required this.createdAt,
  });

  bool get isOverdue => !isSettled && deadline.isBefore(DateTime.now());
  bool get isUrgent {
    if (isSettled) return false;
    final daysLeft = deadline.difference(DateTime.now()).inDays;
    return daysLeft <= 3;
  }
}
