import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../models/project.dart';
import '../settings/app_drawer.dart';

class ProjectsScreen extends ConsumerWidget {
  const ProjectsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projects = ref.watch(projectsProvider);
    final wallet = ref.watch(walletProvider);
    final fmt = NumberFormat('#,##0.00');

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('Projects'),
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showNewProjectSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('New Project'),
      ),
      body: projects.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.rocket_launch_outlined, size: 64, color: Colors.white24),
                  const SizedBox(height: 16),
                  Text('No projects yet', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white38)),
                  const SizedBox(height: 8),
                  Text('Create your first savings goal!',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: projects.length,
              itemBuilder: (ctx, i) => _ProjectCard(
                project: projects[i],
                fmt: fmt,
                unallocated: wallet.unallocatedBalance,
              ).animate().fadeIn(delay: (i * 50).ms).slideY(begin: 0.05),
            ),
    );
  }

  void _showNewProjectSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _NewProjectSheet(),
    );
  }
}

class _ProjectCard extends ConsumerStatefulWidget {
  final Project project;
  final NumberFormat fmt;
  final double unallocated;

  const _ProjectCard({required this.project, required this.fmt, required this.unallocated});

  @override
  ConsumerState<_ProjectCard> createState() => _ProjectCardState();
}

class _ProjectCardState extends ConsumerState<_ProjectCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.project;
    final isGoal = p.isGoalReached;
    final borderColor = isGoal ? AppTheme.primaryGreen : AppTheme.darkBorder;
    final fmt = widget.fmt;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isGoal ? AppTheme.primaryGreen : AppTheme.darkBorder,
          width: isGoal ? 2 : 1,
        ),
        boxShadow: isGoal
            ? [BoxShadow(color: AppTheme.primaryGreen.withOpacity(0.2), blurRadius: 12)]
            : null,
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            if (isGoal) ...[
                              const Icon(Icons.check_circle, color: AppTheme.primaryGreen, size: 20),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: Text(p.name,
                                  style: Theme.of(context).textTheme.titleMedium,
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        ),
                      ),
                      Icon(_expanded ? Icons.expand_less : Icons.expand_more,
                          color: Colors.white54),
                    ],
                  ),
                  if (isGoal)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryGreen.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text('Goal Reached!',
                          style: TextStyle(color: AppTheme.primaryGreen, fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: p.progressPercent,
                      backgroundColor: AppTheme.darkBorder,
                      valueColor: AlwaysStoppedAnimation(isGoal ? AppTheme.primaryGreen : AppTheme.accentBlue),
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('DZD ${fmt.format(p.currentFunds)}',
                          style: TextStyle(color: isGoal ? AppTheme.primaryGreen : AppTheme.accentBlue,
                              fontWeight: FontWeight.bold)),
                      Text('Goal: DZD ${fmt.format(p.goalAmount)}',
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_expanded) ...[
            const Divider(height: 1, color: AppTheme.darkBorder),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (p.description?.isNotEmpty ?? false) ...[
                    Text(p.description!, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white60)),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: _ProjectAction(
                          label: 'Add Funds',
                          icon: Icons.add,
                          color: AppTheme.primaryGreen,
                          onTap: () => _showFundsSheet(context, isAdding: true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ProjectAction(
                          label: 'Remove',
                          icon: Icons.remove,
                          color: AppTheme.accentGold,
                          onTap: () => _showFundsSheet(context, isAdding: false),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ProjectAction(
                          label: 'Abandon',
                          icon: Icons.delete_outline,
                          color: AppTheme.accentCoral,
                          onTap: () => _confirmAbandon(context),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showFundsSheet(BuildContext context, {required bool isAdding}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FundsSheet(
        project: widget.project,
        isAdding: isAdding,
        maxAmount: isAdding ? widget.unallocated : widget.project.currentFunds,
      ),
    );
  }

  Future<void> _confirmAbandon(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Abandon Project'),
        content: const Text('This will delete the project and return all funds to your wallet.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentCoral),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Abandon'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(projectsProvider.notifier).abandonProject(widget.project.id);
    }
  }
}

class _ProjectAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ProjectAction({required this.label, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _FundsSheet extends ConsumerStatefulWidget {
  final Project project;
  final bool isAdding;
  final double maxAmount;

  const _FundsSheet({required this.project, required this.isAdding, required this.maxAmount});

  @override
  ConsumerState<_FundsSheet> createState() => _FundsSheetState();
}

class _FundsSheetState extends ConsumerState<_FundsSheet> {
  final _ctrl = TextEditingController();
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.isAdding ? AppTheme.primaryGreen : AppTheme.accentGold;
    final title = widget.isAdding ? 'Add Funds' : 'Remove Funds';
    final fmt = NumberFormat('#,##0.00');

    return Container(
      margin: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 60),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? AppTheme.darkSurface : AppTheme.lightSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 24, right: 24, top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text('${widget.project.name}  •  Available: DZD ${fmt.format(widget.maxAmount)}',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 20),
          TextField(
            controller: _ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Amount (DZD)',
              prefixIcon: Icon(Icons.attach_money, color: color),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: color),
              onPressed: _loading ? null : _submit,
              child: Text(title),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_ctrl.text.replaceAll(',', ''));
    if (amount == null || amount <= 0) return;
    setState(() => _loading = true);
    try {
      if (widget.isAdding) {
        await ref.read(projectsProvider.notifier).addFunds(widget.project.id, amount);
      } else {
        await ref.read(projectsProvider.notifier).removeFunds(widget.project.id, amount);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.accentCoral),
        );
      }
    }
    setState(() => _loading = false);
  }
}

class _NewProjectSheet extends ConsumerStatefulWidget {
  const _NewProjectSheet();

  @override
  ConsumerState<_NewProjectSheet> createState() => _NewProjectSheetState();
}

class _NewProjectSheetState extends ConsumerState<_NewProjectSheet> {
  final _nameCtrl = TextEditingController();
  final _goalCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('New Project', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 20),
          TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Project Name')),
          const SizedBox(height: 12),
          TextField(
            controller: _goalCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Goal Amount (DZD)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Description (optional)'),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _loading ? null : _submit,
              child: const Text('Create Project'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (_nameCtrl.text.isEmpty) return;
    final goal = double.tryParse(_goalCtrl.text.replaceAll(',', '')) ?? 0;
    setState(() => _loading = true);
    await ref.read(projectsProvider.notifier).createProject(
      _nameCtrl.text, goal, description: _descCtrl.text.isEmpty ? null : _descCtrl.text,
    );
    if (mounted) Navigator.pop(context);
  }
}
