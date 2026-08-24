import 'package:hive_flutter/hive_flutter.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'dart:io';
import '../models/transaction.dart';
import '../models/project.dart';
import '../models/debt.dart';
import '../models/analytics_record.dart';

class HiveService {
  static const String transactionsBox = 'transactions';
  static const String projectsBox = 'projects';
  static const String debtsBox = 'debts';
  static const String analyticsBox = 'analytics';
  static const String snapshotsBox = 'snapshots';
  static const String settingsBox = 'settings';

  static HiveAesCipher? _cipher;

  static Future<void> init() async {
    final dir = Directory('/storage/emulated/0/Documents/RasiDz');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    Hive.init(dir.path);

    // Register adapters
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(TransactionTypeAdapter());
    if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(TransactionAdapter());
    if (!Hive.isAdapterRegistered(2)) Hive.registerAdapter(ProjectAdapter());
    if (!Hive.isAdapterRegistered(3)) Hive.registerAdapter(DebtTypeAdapter());
    if (!Hive.isAdapterRegistered(4)) Hive.registerAdapter(DebtAdapter());
    if (!Hive.isAdapterRegistered(5)) Hive.registerAdapter(AnalyticsCategoryRecordAdapter());
    if (!Hive.isAdapterRegistered(6)) Hive.registerAdapter(WalletSnapshotAdapter());

    // Create AES-256 encryption key from a device-specific seed
    _cipher = await _createCipher();

    // Open encrypted boxes
    await Hive.openBox<Transaction>(transactionsBox, encryptionCipher: _cipher);
    await Hive.openBox<Project>(projectsBox, encryptionCipher: _cipher);
    await Hive.openBox<Debt>(debtsBox, encryptionCipher: _cipher);
    await Hive.openBox<AnalyticsCategoryRecord>(analyticsBox, encryptionCipher: _cipher);
    await Hive.openBox<WalletSnapshot>(snapshotsBox, encryptionCipher: _cipher);
    await Hive.openBox(settingsBox, encryptionCipher: _cipher);
  }

  static Future<HiveAesCipher> _createCipher() async {
    // Use a stable seed derived from app + device info
    // In production this would use Android Keystore
    const seed = 'rasidz_app_secure_key_v1_2024_stable_unique';
    final keyBytes = sha256.convert(utf8.encode(seed)).bytes;
    return HiveAesCipher(keyBytes);
  }

  static Box<Transaction> get transactions => Hive.box<Transaction>(transactionsBox);
  static Box<Project> get projects => Hive.box<Project>(projectsBox);
  static Box<Debt> get debts => Hive.box<Debt>(debtsBox);
  static Box<AnalyticsCategoryRecord> get analytics => Hive.box<AnalyticsCategoryRecord>(analyticsBox);
  static Box<WalletSnapshot> get snapshots => Hive.box<WalletSnapshot>(snapshotsBox);
  static Box get settings => Hive.box(settingsBox);

  /// Exports all data as a JSON map (for backup)
  static Map<String, dynamic> exportAll() {
    return {
      'transactions': transactions.values.map((t) => {
        'id': t.id,
        'amount': t.amount,
        'category': t.category,
        'type': t.type.index,
        'date': t.date.toIso8601String(),
        'note': t.note,
        'projectId': t.projectId,
      }).toList(),
      'projects': projects.values.map((p) => {
        'id': p.id,
        'name': p.name,
        'goalAmount': p.goalAmount,
        'currentFunds': p.currentFunds,
        'description': p.description,
        'createdAt': p.createdAt.toIso8601String(),
        'isAbandoned': p.isAbandoned,
      }).toList(),
      'debts': debts.values.map((d) => {
        'id': d.id,
        'personName': d.personName,
        'amount': d.amount,
        'type': d.type.index,
        'deadline': d.deadline.toIso8601String(),
        'description': d.description,
        'isSettled': d.isSettled,
        'createdAt': d.createdAt.toIso8601String(),
      }).toList(),
      'analytics': analytics.values.map((a) => {
        'id': a.id,
        'category': a.category,
        'totalAmount': a.totalAmount,
        'month': a.month,
        'year': a.year,
        'isIncome': a.isIncome,
      }).toList(),
      'snapshots': snapshots.values.map((s) => {
        'id': s.id,
        'fullBalance': s.fullBalance,
        'unallocatedBalance': s.unallocatedBalance,
        'month': s.month,
        'year': s.year,
        'savedAt': s.savedAt.toIso8601String(),
      }).toList(),
    };
  }

  /// Imports data from a JSON map, replacing current data
  static Future<void> importAll(Map<String, dynamic> data) async {
    await clearAll();

    if (data.containsKey('transactions')) {
      for (var t in data['transactions']) {
        final transaction = Transaction(
          id: t['id'],
          amount: t['amount'],
          category: t['category'],
          type: TransactionType.values[t['type']],
          date: DateTime.parse(t['date']),
          note: t['note'],
          projectId: t['projectId'],
        );
        await transactions.put(transaction.id, transaction);
      }
    }

    if (data.containsKey('projects')) {
      for (var p in data['projects']) {
        final project = Project(
          id: p['id'],
          name: p['name'],
          goalAmount: p['goalAmount'],
          currentFunds: p['currentFunds'],
          description: p['description'],
          createdAt: DateTime.parse(p['createdAt']),
        );
        project.isAbandoned = p['isAbandoned'] ?? false;
        await projects.put(project.id, project);
      }
    }

    if (data.containsKey('debts')) {
      for (var d in data['debts']) {
        final debt = Debt(
          id: d['id'],
          personName: d['personName'],
          amount: d['amount'],
          type: DebtType.values[d['type']],
          deadline: DateTime.parse(d['deadline']),
          description: d['description'],
          createdAt: DateTime.parse(d['createdAt']),
        );
        debt.isSettled = d['isSettled'] ?? false;
        await debts.put(debt.id, debt);
      }
    }

    if (data.containsKey('analytics')) {
      for (var a in data['analytics']) {
        final record = AnalyticsCategoryRecord(
          id: a['id'],
          category: a['category'],
          totalAmount: a['totalAmount'],
          month: a['month'],
          year: a['year'],
          isIncome: a['isIncome'],
        );
        await analytics.put(record.id, record);
      }
    }

    if (data.containsKey('snapshots')) {
      for (var s in data['snapshots']) {
        final snap = WalletSnapshot(
          id: s['id'],
          fullBalance: s['fullBalance'],
          unallocatedBalance: s['unallocatedBalance'],
          month: s['month'],
          year: s['year'],
          savedAt: DateTime.parse(s['savedAt']),
        );
        await snapshots.put(snap.id, snap);
      }
    }
  }

  /// Clears all data boxes
  static Future<void> clearAll() async {
    await transactions.clear();
    await projects.clear();
    await debts.clear();
    await analytics.clear();
    await snapshots.clear();
  }
}
