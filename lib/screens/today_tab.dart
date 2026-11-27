import 'package:flutter/material.dart';

import '../models/meal.dart';
import '../services/auth_service.dart';
import '../services/meal_service.dart';
import '../utils/format.dart';
import 'add_edit_meal_screen.dart';

/// Вкладка "Щоденник": записи за вибраний день, сума калорій та прогрес.
class TodayTab extends StatefulWidget {
  const TodayTab({super.key});

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
  DateTime _day = startOfDay(DateTime.now());
  late Stream<List<Meal>> _mealsStream = MealService.instance.mealsForDay(_day);
  late final Stream<Map<String, dynamic>> _profileStream =
      AuthService.instance.profileStream();

  void _setDay(DateTime d) {
    setState(() {
      _day = startOfDay(d);
      _mealsStream = MealService.instance.mealsForDay(_day);
    });
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) _setDay(picked);
  }

  Future<void> _confirmDelete(Meal m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Видалити запис?'),
        content: Text('«${m.name}» (${m.calories} ккал)'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Скасувати')),
          FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(100, 40)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Видалити')),
        ],
      ),
    );
    if (ok == true) await MealService.instance.delete(m.id);
  }

  void _openEditor({Meal? meal}) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => AddEditMealScreen(meal: meal, initialDay: _day),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isToday = isSameDay(_day, DateTime.now());
    return Scaffold(
      appBar: AppBar(
        title: InkWell(
          onTap: _pickDay,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(dayTitle(_day), overflow: TextOverflow.ellipsis),
                ),
                const Icon(Icons.arrow_drop_down),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Попередній день',
            icon: const Icon(Icons.chevron_left),
            onPressed: () => _setDay(DateTime(_day.year, _day.month, _day.day - 1)),
          ),
          IconButton(
            tooltip: 'Наступний день',
            icon: const Icon(Icons.chevron_right),
            onPressed: () => _setDay(nextDay(_day)),
          ),
          if (!isToday)
            IconButton(
              tooltip: 'Сьогодні',
              icon: const Icon(Icons.today),
              onPressed: () => _setDay(DateTime.now()),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('Додати'),
      ),
      body: StreamBuilder<List<Meal>>(
        stream: _mealsStream,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text(authErrorMessage(snap.error!)));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final meals = snap.data!;
          final total = meals.fold<int>(0, (s, m) => s + m.calories);
          return Column(
            children: [
              StreamBuilder<Map<String, dynamic>>(
                stream: _profileStream,
                builder: (context, pSnap) {
                  final goal =
                      ((pSnap.data?['dailyGoal'] ?? kDefaultDailyGoal) as num)
                          .toInt();
                  return _SummaryCard(total: total, goal: goal);
                },
              ),
              Expanded(
                child: meals.isEmpty
                    ? const Center(
                        child: Text('Записів ще немає.\nНатисніть «Додати».',
                            textAlign: TextAlign.center))
                    : ListView.separated(
                        padding: const EdgeInsets.only(bottom: 96),
                        itemCount: meals.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final m = meals[i];
                          return ListTile(
                            leading: CircleAvatar(child: Icon(m.type.icon)),
                            title: Text(m.name),
                            subtitle:
                                Text('${m.type.label} • ${formatTime(m.date)}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('${m.calories} ккал',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold)),
                                IconButton(
                                  tooltip: 'Видалити',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => _confirmDelete(m),
                                ),
                              ],
                            ),
                            onTap: () => _openEditor(meal: m),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.total, required this.goal});
  final int total;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final over = total > goal;
    final progress = goal == 0 ? 0.0 : (total / goal).clamp(0.0, 1.0);
    final color = over ? scheme.error : scheme.primary;
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('$total',
                    style: Theme.of(context)
                        .textTheme
                        .displaySmall
                        ?.copyWith(color: color, fontWeight: FontWeight.bold)),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('/ $goal ккал'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              borderRadius: BorderRadius.circular(6),
              color: color,
            ),
            const SizedBox(height: 8),
            Text(over
                ? 'Перевищення норми на ${total - goal} ккал'
                : 'Залишилось ${goal - total} ккал'),
          ],
        ),
      ),
    );
  }
}
