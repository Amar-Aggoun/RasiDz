import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/transaction.dart';
import '../models/project.dart';
import '../models/debt.dart';
import '../models/analytics_record.dart';
import 'hive_service.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

// =================== WALLET PROVIDERS ===================

final walletProvider = StateNotifierProvider<WalletNotifier, WalletState>((ref) {
  return WalletNotifier();
});

class WalletState {
  final double fullBalance;
  final double allocatedToProjects;
  final List<Transaction> recentTransactions;

  const WalletState({
    this.fullBalance = 0,
    this.allocatedToProjects = 0,
    this.recentTransactions = const [],
  });

  double get unallocatedBalance => fullBalance - allocatedToProjects;

  WalletState copyWith({
    double? fullBalance,
    double? allocatedToProjects,
    List<Transaction>? recentTransactions,
  }) {
    return WalletState(
      fullBalance: fullBalance ?? this.fullBalance,
      allocatedToProjects: allocatedToProjects ?? this.allocatedToProjects,
      recentTransactions: recentTransactions ?? this.recentTransactions,
    );
  }
}

class WalletNotifier extends StateNotifier<WalletState> {
  WalletNotifier() : super(const WalletState()) {
    _load();
  }

  void _load() {
    final transactions = HiveService.transactions.values.toList();
    transactions.sort((a, b) => b.date.compareTo(a.date));

    double balance = 0;
    for (final t in transactions) {
      if (t.type == TransactionType.deposit) {
        balance += t.amount;
      } else if (t.type == TransactionType.withdrawal) {
        balance -= t.amount;
      }
      // Project allocation/return affects project balance not main
    }

    // Calculate allocated to projects
    final projects = HiveService.projects.values
        .where((p) => !p.isAbandoned)
        .fold<double>(0, (sum, p) => sum + p.currentFunds);

    state = WalletState(
      fullBalance: balance,
      allocatedToProjects: projects,
      recentTransactions: transactions.take(50).toList(),
    );
  }

  void refresh() => _load();

  Future<void> deposit(double amount, String category, {String? note}) async {
    final t = Transaction(
      id: _uuid.v4(),
      amount: amount,
      category: category,
      type: TransactionType.deposit,
      date: DateTime.now(),
      note: note,
    );
    await HiveService.transactions.put(t.id, t);
    _load();
  }

  Future<void> withdraw(double amount, String category, {String? note}) async {
    if (amount > state.unallocatedBalance) {
      throw Exception('Insufficient unallocated balance');
    }
    final t = Transaction(
      id: _uuid.v4(),
      amount: amount,
      category: category,
      type: TransactionType.withdrawal,
      date: DateTime.now(),
      note: note,
    );
    await HiveService.transactions.put(t.id, t);
    _load();
  }
}

// =================== PROJECTS PROVIDERS ===================

final projectsProvider = StateNotifierProvider<ProjectsNotifier, List<Project>>((ref) {
  return ProjectsNotifier(ref);
});

class ProjectsNotifier extends StateNotifier<List<Project>> {
  final Ref _ref;

  ProjectsNotifier(this._ref) : super([]) {
    _load();
  }

  void _load() {
    final projects = HiveService.projects.values
        .where((p) => !p.isAbandoned)
        .toList();
    projects.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    state = projects;
  }

  void refresh() => _load();

  Future<void> createProject(String name, double goalAmount, {String? description}) async {
    final project = Project(
      id: _uuid.v4(),
      name: name,
      goalAmount: goalAmount,
      currentFunds: 0,
      description: description,
      createdAt: DateTime.now(),
    );
    await HiveService.projects.put(project.id, project);
    _load();
    _ref.read(walletProvider.notifier).refresh();
  }

  Future<void> addFunds(String projectId, double amount) async {
    final project = HiveService.projects.get(projectId);
    if (project == null) return;
    
    final wallet = _ref.read(walletProvider);
    if (amount > wallet.unallocatedBalance) {
      throw Exception('Insufficient unallocated balance');
    }

    project.currentFunds += amount;
    await project.save();

    final t = Transaction(
      id: _uuid.v4(),
      amount: amount,
      category: 'Project: ${project.name}',
      type: TransactionType.projectAllocation,
      date: DateTime.now(),
      projectId: projectId,
    );
    await HiveService.transactions.put(t.id, t);

    _load();
    _ref.read(walletProvider.notifier).refresh();
  }

  Future<void> removeFunds(String projectId, double amount) async {
    final project = HiveService.projects.get(projectId);
    if (project == null) return;
    
    final actualAmount = amount.clamp(0, project.currentFunds).toDouble();
    project.currentFunds -= actualAmount;
    await project.save();

    final t = Transaction(
      id: _uuid.v4(),
      amount: actualAmount,
      category: 'Project Return: ${project.name}',
      type: TransactionType.projectReturn,
      date: DateTime.now(),
      projectId: projectId,
    );
    await HiveService.transactions.put(t.id, t);

    _load();
    _ref.read(walletProvider.notifier).refresh();
  }

  Future<void> abandonProject(String projectId) async {
    final project = HiveService.projects.get(projectId);
    if (project == null) return;

    // Return funds to unallocated
    if (project.currentFunds > 0) {
      final t = Transaction(
        id: _uuid.v4(),
        amount: project.currentFunds,
        category: 'Abandoned: ${project.name}',
        type: TransactionType.projectReturn,
        date: DateTime.now(),
        projectId: projectId,
      );
      await HiveService.transactions.put(t.id, t);
    }

    project.isAbandoned = true;
    await project.save();

    _load();
    _ref.read(walletProvider.notifier).refresh();
  }
}

// =================== DEBTS PROVIDERS ===================

final debtsProvider = StateNotifierProvider<DebtsNotifier, List<Debt>>((ref) {
  return DebtsNotifier();
});

class DebtsNotifier extends StateNotifier<List<Debt>> {
  DebtsNotifier() : super([]) {
    _load();
  }

  void _load() {
    final debts = HiveService.debts.values.toList();
    debts.sort((a, b) => a.deadline.compareTo(b.deadline));
    state = debts;
  }

  Future<void> addDebt({
    required String personName,
    required double amount,
    required DebtType type,
    required DateTime deadline,
    String? description,
  }) async {
    final debt = Debt(
      id: _uuid.v4(),
      personName: personName,
      amount: amount,
      type: type,
      deadline: deadline,
      description: description,
      createdAt: DateTime.now(),
    );
    await HiveService.debts.put(debt.id, debt);
    _load();
  }

  Future<void> settleDebt(String debtId) async {
    final debt = HiveService.debts.get(debtId);
    if (debt == null) return;
    debt.isSettled = true;
    await debt.save();
    _load();
  }

  Future<void> deleteDebt(String debtId) async {
    await HiveService.debts.delete(debtId);
    _load();
  }
}

// =================== ANALYTICS PROVIDERS ===================

final analyticsProvider = Provider<AnalyticsData>((ref) {
  ref.watch(walletProvider);
  return _computeAnalytics();
});

class AnalyticsData {
  final Map<String, double> expensesByCategory;
  final Map<String, double> incomeByCategory;
  final List<AnalyticsCategoryRecord> history;
  final double totalExpenses;
  final double totalIncome;

  const AnalyticsData({
    required this.expensesByCategory,
    required this.incomeByCategory,
    required this.history,
    required this.totalExpenses,
    required this.totalIncome,
  });
}

AnalyticsData _computeAnalytics() {
  final now = DateTime.now();
  final transactions = HiveService.transactions.values
      .where((t) => t.date.month == now.month && t.date.year == now.year)
      .toList();

  final expenses = <String, double>{};
  final income = <String, double>{};

  for (final t in transactions) {
    if (t.type == TransactionType.withdrawal) {
      expenses[t.category] = (expenses[t.category] ?? 0) + t.amount;
    } else if (t.type == TransactionType.deposit) {
      income[t.category] = (income[t.category] ?? 0) + t.amount;
    }
  }

  return AnalyticsData(
    expensesByCategory: expenses,
    incomeByCategory: income,
    history: HiveService.analytics.values.toList(),
    totalExpenses: expenses.values.fold(0, (a, b) => a + b),
    totalIncome: income.values.fold(0, (a, b) => a + b),
  );
}

// =================== SETTINGS PROVIDERS ===================

final themeProvider = StateNotifierProvider<ThemeNotifier, ThemeMode>((ref) {
  return ThemeNotifier();
});

class ThemeNotifier extends StateNotifier<ThemeMode> {
  ThemeNotifier() : super(ThemeMode.dark) {
    _load();
  }

  void _load() {
    final isDark = HiveService.settings.get('isDarkMode', defaultValue: true) as bool;
    state = isDark ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> toggle() async {
    final newMode = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    await HiveService.settings.put('isDarkMode', newMode == ThemeMode.dark);
    state = newMode;
  }
}

final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>((ref) {
  return LocaleNotifier();
});

class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier() : super(const Locale('en')) {
    _load();
  }

  void _load() {
    final lang = HiveService.settings.get('language', defaultValue: 'en') as String;
    state = Locale(lang);
  }

  Future<void> setLocale(Locale locale) async {
    await HiveService.settings.put('language', locale.languageCode);
    state = locale;
  }

  Future<void> toggle() async {
    final newLocale = state.languageCode == 'en' ? const Locale('ar') : const Locale('en');
    await setLocale(newLocale);
  }
}

// =================== ROLLOVER SERVICE ===================

class RolloverService {
  static Future<void> checkAndRollover() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final lastRolloverMonth = prefs.getInt('lastRolloverMonth') ?? 0;
    final lastRolloverYear = prefs.getInt('lastRolloverYear') ?? 0;

    if (lastRolloverMonth == now.month && lastRolloverYear == now.year) {
      return; // Already done this month
    }

    // Get last month
    final lastMonth = now.month == 1 ? 12 : now.month - 1;
    final lastYear = now.month == 1 ? now.year - 1 : now.year;

    // Aggregate last month's transactions
    final oldTransactions = HiveService.transactions.values
        .where((t) => t.date.month == lastMonth && t.date.year == lastYear)
        .toList();

    if (oldTransactions.isEmpty) {
      await prefs.setInt('lastRolloverMonth', now.month);
      await prefs.setInt('lastRolloverYear', now.year);
      return;
    }

    // Aggregate by category
    final expenses = <String, double>{};
    final income = <String, double>{};

    for (final t in oldTransactions) {
      if (t.type == TransactionType.withdrawal) {
        expenses[t.category] = (expenses[t.category] ?? 0) + t.amount;
      } else if (t.type == TransactionType.deposit) {
        income[t.category] = (income[t.category] ?? 0) + t.amount;
      }
    }

    // Save aggregated records
    for (final entry in expenses.entries) {
      final record = AnalyticsCategoryRecord(
        id: _uuid.v4(),
        category: entry.key,
        totalAmount: entry.value,
        month: lastMonth,
        year: lastYear,
        isIncome: false,
      );
      await HiveService.analytics.put(record.id, record);
    }

    for (final entry in income.entries) {
      final record = AnalyticsCategoryRecord(
        id: _uuid.v4(),
        category: entry.key,
        totalAmount: entry.value,
        month: lastMonth,
        year: lastYear,
        isIncome: true,
      );
      await HiveService.analytics.put(record.id, record);
    }

    // Save wallet snapshot
    final wallet = HiveService.settings.get('walletBalance', defaultValue: 0.0) as double;
    final snapshot = WalletSnapshot(
      id: _uuid.v4(),
      fullBalance: wallet,
      unallocatedBalance: wallet,
      month: lastMonth,
      year: lastYear,
      savedAt: DateTime.now(),
    );
    await HiveService.snapshots.put(snapshot.id, snapshot);

    // Delete old transactions (keep project allocations)
    final toDelete = oldTransactions
        .where((t) => t.type == TransactionType.deposit || t.type == TransactionType.withdrawal)
        .map((t) => t.key)
        .toList();
    await HiveService.transactions.deleteAll(toDelete);

    // Mark rollover done
    await prefs.setInt('lastRolloverMonth', now.month);
    await prefs.setInt('lastRolloverYear', now.year);
  }
}
