import 'package:intl/intl.dart';

/// Початок доби (00:00) для заданої дати.
DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

/// Початок наступної доби.
DateTime nextDay(DateTime d) => DateTime(d.year, d.month, d.day + 1);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String formatDayLong(DateTime d) => DateFormat('EEEE, d MMMM', 'uk').format(d);
String formatDayShort(DateTime d) => DateFormat('d.MM', 'uk').format(d);
String formatTime(DateTime d) => DateFormat('HH:mm', 'uk').format(d);

/// Людський підпис дня: "Сьогодні", "Вчора" або дата.
String dayTitle(DateTime d) {
  final today = startOfDay(DateTime.now());
  if (isSameDay(d, today)) return 'Сьогодні';
  if (isSameDay(d, DateTime(today.year, today.month, today.day - 1))) {
    return 'Вчора';
  }
  return formatDayLong(d);
}

/// Групує калорії по днях: ключ — початок доби.
Map<DateTime, int> sumByDay(Iterable<({DateTime date, int calories})> items) {
  final map = <DateTime, int>{};
  for (final i in items) {
    final k = startOfDay(i.date);
    map[k] = (map[k] ?? 0) + i.calories;
  }
  return map;
}
