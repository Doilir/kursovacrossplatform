import 'package:calorie_tracker/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sumByDay групує калорії по днях', () {
    final res = sumByDay([
      (date: DateTime(2026, 11, 1, 8), calories: 300),
      (date: DateTime(2026, 11, 1, 19), calories: 700),
      (date: DateTime(2026, 11, 2, 12), calories: 500),
    ]);
    expect(res[DateTime(2026, 11, 1)], 1000);
    expect(res[DateTime(2026, 11, 2)], 500);
  });

  test('nextDay переходить через кінець місяця', () {
    expect(nextDay(DateTime(2026, 11, 30)), DateTime(2026, 12, 1));
  });
}
