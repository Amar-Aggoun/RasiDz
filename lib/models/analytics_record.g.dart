// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'analytics_record.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class AnalyticsCategoryRecordAdapter extends TypeAdapter<AnalyticsCategoryRecord> {
  @override
  final int typeId = 5;

  @override
  AnalyticsCategoryRecord read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return AnalyticsCategoryRecord(
      id: fields[0] as String,
      category: fields[1] as String,
      totalAmount: fields[2] as double,
      month: fields[3] as int,
      year: fields[4] as int,
      isIncome: fields[5] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, AnalyticsCategoryRecord obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.category)
      ..writeByte(2)
      ..write(obj.totalAmount)
      ..writeByte(3)
      ..write(obj.month)
      ..writeByte(4)
      ..write(obj.year)
      ..writeByte(5)
      ..write(obj.isIncome);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AnalyticsCategoryRecordAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class WalletSnapshotAdapter extends TypeAdapter<WalletSnapshot> {
  @override
  final int typeId = 6;

  @override
  WalletSnapshot read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return WalletSnapshot(
      id: fields[0] as String,
      fullBalance: fields[1] as double,
      unallocatedBalance: fields[2] as double,
      month: fields[3] as int,
      year: fields[4] as int,
      savedAt: fields[5] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, WalletSnapshot obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.fullBalance)
      ..writeByte(2)
      ..write(obj.unallocatedBalance)
      ..writeByte(3)
      ..write(obj.month)
      ..writeByte(4)
      ..write(obj.year)
      ..writeByte(5)
      ..write(obj.savedAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WalletSnapshotAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
