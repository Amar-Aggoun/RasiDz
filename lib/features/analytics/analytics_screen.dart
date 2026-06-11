import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  int? _selectedIndex;
  bool _showIncome = false;
  final _fmt = NumberFormat('#,##0.00');

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(analyticsProvider);
    final categories = _showIncome ? data.incomeByCategory : data.expensesByCategory;
    final total = _showIncome ? data.totalIncome : data.totalExpenses;
    final entries = categories.entries.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SegmentedButton<bool>(
              selected: {_showIncome},
              onSelectionChanged: (s) => setState(() {
                _showIncome = s.first;
                _selectedIndex = null;
              }),
              segments: const [
                ButtonSegment(value: false, label: Text('Expenses', style: TextStyle(fontSize: 12))),
                ButtonSegment(value: true, label: Text('Income', style: TextStyle(fontSize: 12))),
              ],
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) return AppTheme.primaryGreen;
                  return Colors.transparent;
                }),
              ),
            ),
          ),
        ],
      ),
      body: entries.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.pie_chart_outline, size: 64, color: Colors.white24),
                  const SizedBox(height: 16),
                  Text('No data this month',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white38)),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              children: [
                // Ring Chart
                SizedBox(
                  height: 280,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          pieTouchData: PieTouchData(
                            touchCallback: (event, response) {
                              if (event is FlTapUpEvent && response?.touchedSection != null) {
                                final idx = response!.touchedSection!.touchedSectionIndex;
                                setState(() => _selectedIndex = _selectedIndex == idx ? null : idx);
                              }
                            },
                          ),
                          sections: entries.asMap().entries.map((e) {
                            final idx = e.key;
                            final entry = e.value;
                            final color = AppTheme.chartColors[idx % AppTheme.chartColors.length];
                            final isSelected = _selectedIndex == idx;
                            final pct = total > 0 ? (entry.value / total * 100) : 0.0;
                            return PieChartSectionData(
                              color: isSelected ? color : (_selectedIndex != null ? color.withOpacity(0.25) : color),
                              value: entry.value,
                              radius: isSelected ? 80 : 65,
                              title: '',
                              badgeWidget: null,
                            );
                          }).toList(),
                          sectionsSpace: 3,
                          centerSpaceRadius: 80,
                        ),
                        swapAnimationDuration: const Duration(milliseconds: 400),
                        swapAnimationCurve: Curves.easeInOut,
                      ),
                      // Center display
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: _selectedIndex != null && _selectedIndex! < entries.length
                            ? Column(
                                key: ValueKey(_selectedIndex),
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${(entries[_selectedIndex!].value / total * 100).toStringAsFixed(1)}%',
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryGreen,
                                    ),
                                  ),
                                  Text(
                                    'DZD ${_fmt.format(entries[_selectedIndex!].value)}',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              )
                            : Column(
                                key: const ValueKey('total'),
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Total',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  Text(
                                    'DZD ${_fmt.format(total)}',
                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ).animate().fadeIn().scale(begin: const Offset(0.9, 0.9)),
                const SizedBox(height: 16),
                Text('Categories', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                ...entries.asMap().entries.map((e) {
                  final idx = e.key;
                  final entry = e.value;
                  final color = AppTheme.chartColors[idx % AppTheme.chartColors.length];
                  final isSelected = _selectedIndex == idx;
                  final pct = total > 0 ? (entry.value / total * 100) : 0.0;
                  return _CategoryCard(
                    category: entry.key,
                    amount: entry.value,
                    percentage: pct,
                    color: color,
                    isSelected: isSelected,
                    fmt: _fmt,
                    onTap: () => setState(() => _selectedIndex = isSelected ? null : idx),
                  ).animate().fadeIn(delay: (idx * 40).ms).slideX(begin: 0.05);
                }),
              ],
            ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final String category;
  final double amount;
  final double percentage;
  final Color color;
  final bool isSelected;
  final NumberFormat fmt;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.category,
    required this.amount,
    required this.percentage,
    required this.color,
    required this.isSelected,
    required this.fmt,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.12) : Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? color : AppTheme.darkBorder,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [BoxShadow(color: color.withOpacity(0.2), blurRadius: 10)]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(category,
                      style: Theme.of(context).textTheme.labelLarge,
                      overflow: TextOverflow.ellipsis),
                ),
                if (isSelected)
                  Text('DZD ${fmt.format(amount)}',
                      style: TextStyle(color: color, fontWeight: FontWeight.bold))
                else
                  Text('${percentage.toStringAsFixed(1)}%',
                      style: TextStyle(color: color.withOpacity(0.8), fontWeight: FontWeight.w600)),
              ],
            ),
            if (isSelected) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: percentage / 100,
                  backgroundColor: color.withOpacity(0.15),
                  valueColor: AlwaysStoppedAnimation(color),
                  minHeight: 6,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
