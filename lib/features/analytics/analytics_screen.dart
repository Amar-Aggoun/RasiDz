import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../settings/app_drawer.dart';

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
    final filter = ref.watch(analyticsDateFilterProvider);
    final categories = _showIncome ? data.incomeByCategory : data.expensesByCategory;
    final total = _showIncome ? data.totalIncome : data.totalExpenses;
    final entries = categories.entries.toList();

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('Analytics'),
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today, size: 20),
            onPressed: () async {
              final currentFilter = ref.read(analyticsDateFilterProvider);
              final initialRange = currentFilter ?? DateTimeRange(
                start: DateTime(DateTime.now().year, DateTime.now().month, 1),
                end: DateTime.now(),
              );
              final newRange = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2020),
                lastDate: DateTime.now().add(const Duration(days: 365)),
                initialDateRange: initialRange,
                builder: (ctx, child) {
                  return Theme(
                    data: Theme.of(ctx).copyWith(
                      colorScheme: Theme.of(ctx).colorScheme.copyWith(
                        primary: AppTheme.primaryGreen,
                        onPrimary: Colors.black,
                      ),
                    ),
                    child: child!,
                  );
                },
              );
              if (newRange != null) {
                ref.read(analyticsDateFilterProvider.notifier).state = newRange;
                setState(() => _selectedIndex = null);
              }
            },
          ),
          if (filter != null)
            IconButton(
              icon: const Icon(Icons.clear, size: 20),
              onPressed: () {
                ref.read(analyticsDateFilterProvider.notifier).state = null;
                setState(() => _selectedIndex = null);
              },
            ),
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
      body: Column(
        children: [
          if (filter != null)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                'Showing: ${DateFormat('MMM d').format(filter.start)} - ${DateFormat('MMM d, yyyy').format(filter.end)}',
                style: const TextStyle(color: AppTheme.primaryGreen, fontWeight: FontWeight.bold),
              ),
            ),
          Expanded(
            child: entries.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.pie_chart_outline, size: 64, color: Colors.white24),
                        const SizedBox(height: 16),
                        Text('No data found for this period',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white38)),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              children: [
                if (data.monthlyTrends.isNotEmpty) ...[
                  Text('6-Month Trend', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 180,
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: data.monthlyTrends.fold(0.0, (m, t) {
                          final val = _showIncome ? t.income : t.expense;
                          return val > m ? val : m;
                        }) * 1.2,
                        barTouchData: BarTouchData(
                          touchTooltipData: BarTouchTooltipData(
                            getTooltipColor: (_) => Theme.of(context).cardColor,
                            getTooltipItem: (group, groupIndex, rod, rodIndex) {
                              return BarTooltipItem(
                                '${DateFormat('MMM').format(data.monthlyTrends[groupIndex].monthDate)}\n',
                                const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                children: [
                                  TextSpan(
                                    text: _fmt.format(rod.toY),
                                    style: TextStyle(
                                      color: _showIncome ? AppTheme.primaryGreen : AppTheme.accentCoral,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                        titlesData: FlTitlesData(
                          show: true,
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                if (value.toInt() < 0 || value.toInt() >= data.monthlyTrends.length) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Text(
                                    DateFormat('MMM').format(data.monthlyTrends[value.toInt()].monthDate),
                                    style: const TextStyle(fontSize: 10, color: Colors.white54),
                                  ),
                                );
                              },
                            ),
                          ),
                          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        ),
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        barGroups: data.monthlyTrends.asMap().entries.map((e) {
                          final idx = e.key;
                          final trend = e.value;
                          final val = _showIncome ? trend.income : trend.expense;
                          return BarChartGroupData(
                            x: idx,
                            barRods: [
                              BarChartRodData(
                                toY: val,
                                color: _showIncome ? AppTheme.primaryGreen : AppTheme.accentCoral,
                                width: 16,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ).animate().fadeIn().slideY(begin: 0.1),
                  const SizedBox(height: 24),
                ],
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
          ),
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
