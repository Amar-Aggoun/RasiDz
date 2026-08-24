import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../models/debt.dart';
import '../settings/app_drawer.dart';

class DebtsScreen extends ConsumerWidget {
  const DebtsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final debts = ref.watch(debtsProvider);
    final fmt = NumberFormat('#,##0.00');
    final activeDebts = debts.where((d) => !d.isSettled).toList();
    final settledDebts = debts.where((d) => d.isSettled).toList();

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('Debts'),
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showNewDebtSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('New Debt'),
        backgroundColor: AppTheme.accentCoral,
      ),
      body: debts.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.handshake_outlined, size: 64, color: Colors.white24),
                  const SizedBox(height: 16),
                  Text('No debts tracked', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white38)),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              children: [
                if (activeDebts.isNotEmpty) ...[
                  _SectionHeader(title: 'Active (${activeDebts.length})'),
                  ...activeDebts.asMap().entries.map((e) => _DebtCard(
                    debt: e.value,
                    fmt: fmt,
                  ).animate().fadeIn(delay: (e.key * 50).ms).slideY(begin: 0.05)),
                ],
                if (settledDebts.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _SectionHeader(title: 'Settled (${settledDebts.length})'),
                  ...settledDebts.asMap().entries.map((e) => _DebtCard(
                    debt: e.value,
                    fmt: fmt,
                  ).animate().fadeIn(delay: (e.key * 30).ms)),
                ],
              ],
            ),
    );
  }

  void _showNewDebtSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _NewDebtSheet(),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(title,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Colors.white54)),
    );
  }
}

class _DebtCard extends ConsumerWidget {
  final Debt debt;
  final NumberFormat fmt;

  const _DebtCard({required this.debt, required this.fmt});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isIowe = debt.type == DebtType.iOwe;
    final baseColor = isIowe ? AppTheme.accentCoral : AppTheme.primaryGreen;
    final urgent = debt.isUrgent && !debt.isSettled;
    final overdue = debt.isOverdue;
    final borderColor = overdue ? AppTheme.accentCoral : (urgent ? AppTheme.accentGold : AppTheme.darkBorder);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: urgent || overdue ? 2 : 1),
        boxShadow: urgent || overdue
            ? [BoxShadow(color: borderColor.withOpacity(0.2), blurRadius: 8)]
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: baseColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    isIowe ? 'I Owe' : 'They Owe',
                    style: TextStyle(color: baseColor, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
                if (overdue) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.accentCoral.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text('OVERDUE',
                        style: TextStyle(color: AppTheme.accentCoral, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ] else if (urgent) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.accentGold.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text('Due Soon',
                        style: TextStyle(color: AppTheme.accentGold, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ],
                const Spacer(),
                if (!debt.isSettled) ...[
                  IconButton(
                    icon: const Icon(Icons.check_circle_outline, color: AppTheme.primaryGreen, size: 20),
                    onPressed: () => ref.read(debtsProvider.notifier).settleDebt(debt.id),
                    visualDensity: VisualDensity.compact,
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppTheme.accentCoral, size: 20),
                    onPressed: () => ref.read(debtsProvider.notifier).deleteDebt(debt.id),
                    visualDensity: VisualDensity.compact,
                  ),
                ] else
                  const Icon(Icons.check_circle, color: AppTheme.primaryGreen, size: 20),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(debt.personName,
                          style: Theme.of(context).textTheme.titleMedium,
                          overflow: TextOverflow.ellipsis),
                      if (debt.description?.isNotEmpty ?? false)
                        Text(debt.description!,
                            style: Theme.of(context).textTheme.bodySmall,
                            overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('DZD ${fmt.format(debt.amount)}',
                        style: TextStyle(
                            color: baseColor, fontWeight: FontWeight.bold, fontSize: 16)),
                    Row(
                      children: [
                        Icon(Icons.calendar_today_outlined,
                            size: 12,
                            color: overdue ? AppTheme.accentCoral : Colors.white38),
                        const SizedBox(width: 4),
                        Text(
                          DateFormat('MMM d, y').format(debt.deadline),
                          style: TextStyle(
                              color: overdue ? AppTheme.accentCoral : Colors.white38,
                              fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NewDebtSheet extends ConsumerStatefulWidget {
  const _NewDebtSheet();

  @override
  ConsumerState<_NewDebtSheet> createState() => _NewDebtSheetState();
}

class _NewDebtSheetState extends ConsumerState<_NewDebtSheet> {
  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  DebtType _type = DebtType.iOwe;
  DateTime _deadline = DateTime.now().add(const Duration(days: 30));
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 40),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? AppTheme.darkSurface : AppTheme.lightSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 24, right: 24, top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('New Debt', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            // Type Toggle
            Row(
              children: [
                Expanded(
                  child: _TypeButton(
                    label: 'I Owe',
                    icon: Icons.arrow_upward,
                    selected: _type == DebtType.iOwe,
                    color: AppTheme.accentCoral,
                    onTap: () => setState(() => _type = DebtType.iOwe),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TypeButton(
                    label: 'They Owe',
                    icon: Icons.arrow_downward,
                    selected: _type == DebtType.theyOwe,
                    color: AppTheme.primaryGreen,
                    onTap: () => setState(() => _type = DebtType.theyOwe),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Person Name')),
            const SizedBox(height: 12),
            TextField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount (DZD)'),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _pickDeadline,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Deadline',
                  prefixIcon: Icon(Icons.calendar_today_outlined),
                ),
                child: Text(DateFormat('MMMM d, yyyy').format(_deadline)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(controller: _descCtrl, decoration: const InputDecoration(labelText: 'Description (optional)')),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _submit,
                child: const Text('Add Debt'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (date != null) setState(() => _deadline = date);
  }

  Future<void> _submit() async {
    if (_nameCtrl.text.isEmpty) return;
    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', '')) ?? 0;
    setState(() => _loading = true);
    await ref.read(debtsProvider.notifier).addDebt(
      personName: _nameCtrl.text,
      amount: amount,
      type: _type,
      deadline: _deadline,
      description: _descCtrl.text.isEmpty ? null : _descCtrl.text,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }
}

class _TypeButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _TypeButton({required this.label, required this.icon, required this.selected, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? color : Colors.white24, width: selected ? 2 : 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: selected ? color : Colors.white38, size: 18),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(color: selected ? color : Colors.white38, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
