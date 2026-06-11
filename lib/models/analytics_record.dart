import 'package:hive/hive.dart';

part 'analytics_record.g.dart';

@HiveType(typeId: 5)
class AnalyticsCategoryRecord extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String category;

  @HiveField(2)
  double totalAmount;

  @HiveField(3)
  int month; // 1-12

  @HiveField(4)
  int year;

  @HiveField(5)
  bool isIncome; // true = deposit, false = withdrawal

  AnalyticsCategoryRecord({
    required this.id,
    required this.category,
    required this.totalAmount,
    required this.month,
    required this.year,
    required this.isIncome,
  });
}

@HiveType(typeId: 6)
class WalletSnapshot extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  double fullBalance;

  @HiveField(2)
  double unallocatedBalance;

  @HiveField(3)
  int month;

  @HiveField(4)
  int year;

  @HiveField(5)
  DateTime savedAt;

  WalletSnapshot({
    required this.id,
    required this.fullBalance,
    required this.unallocatedBalance,
    required this.month,
    required this.year,
    required this.savedAt,
  });
}
