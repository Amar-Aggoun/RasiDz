import 'package:hive/hive.dart';

part 'project.g.dart';

@HiveType(typeId: 2)
class Project extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  double goalAmount;

  @HiveField(3)
  double currentFunds;

  @HiveField(4)
  String? description;

  @HiveField(5)
  DateTime createdAt;

  @HiveField(6)
  bool isAbandoned;

  Project({
    required this.id,
    required this.name,
    required this.goalAmount,
    required this.currentFunds,
    this.description,
    required this.createdAt,
    this.isAbandoned = false,
  });

  double get amountLeft => (goalAmount - currentFunds).clamp(0.0, double.infinity);
  bool get isGoalReached => currentFunds >= goalAmount;
  double get progressPercent => goalAmount > 0 ? (currentFunds / goalAmount).clamp(0.0, 1.0) : 0.0;
}
