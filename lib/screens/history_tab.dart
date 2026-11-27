import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/meal.dart';
import '../services/auth_service.dart';
import '../services/meal_service.dart';
import '../utils/format.dart';

/// Вкладка "Історія": калорії по днях у вигляді списку та стовпчастої діаграми.
class HistoryTab extends StatefulWidget {
  const HistoryTab({super.key});

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  int _days = 7;
  bool _showChart = true;
  late Stream<List<Meal>> _stream = _buildStream();
  late final Stream<Map<String, dynamic>> _profileStream =
      AuthService.instance.profileStream();

  Stream<List<Meal>> _buildStream() {
    final today = startOfDay(DateTime.now());
    final from = DateTime(today.year, today.month, today.day - (_days - 1));
    return MealService.instance.mealsSince(from);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Історія калорій')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                        value: true,
                        icon: Icon(Icons.bar_chart),
                        label: Text('Графік')),
                    ButtonSegment(
                        value: false,
                        icon: Icon(Icons.list),
                        label: Text('Список')),
                  ],
                  selected: {_showChart},
                  onSelectionChanged: (s) =>
                      setState(() => _showChart = s.first),
                ),
                const Spacer(),
                DropdownButton<int>(
                  value: _days,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: 7, child: Text('7 днів')),
                    DropdownMenuItem(value: 14, child: Text('14 днів')),
                    DropdownMenuItem(value: 30, child: Text('30 днів')),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _days = v;
                      _stream = _buildStream();
                    });
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Meal>>(
              stream: _stream,
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(child: Text(authErrorMessage(snap.error!)));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final meals = snap.data!;
                return StreamBuilder<Map<String, dynamic>>(
                  stream: _profileStream,
                  builder: (context, pSnap) {
                    final goal = ((pSnap.data?['dailyGoal'] ??
                            kDefaultDailyGoal) as num)
                        .toInt();
                    return _showChart
                        ? _ChartView(meals: meals, days: _days, goal: goal)
                        : _ListView(meals: meals);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Графік

class _ChartView extends StatelessWidget {
  const _ChartView(
      {required this.meals, required this.days, required this.goal});
  final List<Meal> meals;
  final int days;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sums = sumByDay(meals.map((m) => (date: m.date, calories: m.calories)));
    final today = startOfDay(DateTime.now());
    final dates = List.generate(
      days,
      (i) => DateTime(today.year, today.month, today.day - (days - 1 - i)),
    );
    final values = dates.map((d) => sums[d] ?? 0).toList();

    final daysWithData = values.where((v) => v > 0).toList();
    final total = values.fold<int>(0, (a, b) => a + b);
    final avg = daysWithData.isEmpty ? 0 : (total / daysWithData.length).round();
    final maxValue = max(values.fold<int>(0, max), goal).toDouble();
    final labelStep = days <= 7 ? 1 : (days <= 14 ? 2 : 5);
    final barWidth = days <= 7 ? 22.0 : (days <= 14 ? 14.0 : 6.0);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(label: 'Середнє за день', value: '$avg ккал'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(label: 'Усього за період', value: '$total ккал'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 300,
          child: BarChart(
            BarChartData(
              maxY: maxValue * 1.15,
              alignment: BarChartAlignment.spaceAround,
              gridData: const FlGridData(show: true, drawVerticalLine: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 44,
                    getTitlesWidget: (value, meta) => Text(
                      value.round().toString(),
                      style: const TextStyle(fontSize: 10),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (value, meta) {
                      final i = value.toInt();
                      if (i < 0 || i >= dates.length || i % labelStep != 0) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(formatDayShort(dates[i]),
                            style: const TextStyle(fontSize: 10)),
                      );
                    },
                  ),
                ),
              ),
              extraLinesData: ExtraLinesData(horizontalLines: [
                HorizontalLine(
                  y: goal.toDouble(),
                  color: Colors.green,
                  strokeWidth: 2,
                  dashArray: [6, 4],
                  label: HorizontalLineLabel(
                    show: true,
                    alignment: Alignment.topRight,
                    labelResolver: (_) => 'Норма $goal',
                    style: const TextStyle(
                        color: Colors.green, fontWeight: FontWeight.bold),
                  ),
                ),
              ]),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                      BarTooltipItem(
                    '${formatDayShort(dates[group.x])}\n${rod.toY.round()} ккал',
                    const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ),
              barGroups: [
                for (var i = 0; i < values.length; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: values[i].toDouble(),
                        width: barWidth,
                        color: values[i] > goal ? scheme.error : scheme.primary,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4)),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _Legend(color: scheme.primary, text: 'У межах норми'),
            const SizedBox(width: 16),
            _Legend(color: scheme.error, text: 'Перевищення'),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(value, style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(width: 12, height: 12, color: color),
      const SizedBox(width: 6),
      Text(text, style: const TextStyle(fontSize: 12)),
    ]);
  }
}

// ---------------------------------------------------------------- Список

class _ListView extends StatelessWidget {
  const _ListView({required this.meals});
  final List<Meal> meals;

  @override
  Widget build(BuildContext context) {
    if (meals.isEmpty) {
      return const Center(child: Text('За цей період записів немає.'));
    }
    final byDay = <DateTime, List<Meal>>{};
    for (final m in meals) {
      byDay.putIfAbsent(startOfDay(m.date), () => []).add(m);
    }
    final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));

    return ListView.builder(
      itemCount: days.length,
      itemBuilder: (context, i) {
        final day = days[i];
        final list = byDay[day]!..sort((a, b) => a.date.compareTo(b.date));
        final total = list.fold<int>(0, (s, m) => s + m.calories);
        return ExpansionTile(
          initiallyExpanded: i == 0,
          title: Text(dayTitle(day)),
          subtitle: Text('${list.length} запис(ів)'),
          trailing: Text('$total ккал',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          children: [
            for (final m in list)
              ListTile(
                dense: true,
                leading: Icon(m.type.icon),
                title: Text(m.name),
                subtitle: Text('${m.type.label} • ${formatTime(m.date)}'),
                trailing: Text('${m.calories} ккал'),
              ),
          ],
        );
      },
    );
  }
}
