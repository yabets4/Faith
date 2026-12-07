import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Kinds of daily habits the app tracks.
enum HabitType { read, listen, pray }

extension HabitTypeLabel on HabitType {
  String get label {
    switch (this) {
      case HabitType.read:
        return 'Read';
      case HabitType.listen:
        return 'Listen';
      case HabitType.pray:
        return 'Pray';
    }
  }
}

/// Stores one entry per calendar day in the `habits` Hive box:
///   key 'yyyy-MM-dd' -> {'read': n, 'listen': n, 'pray': n}
/// Settings live under keys prefixed with '_'.
class StreakService {
  StreakService._();

  static const String boxName = 'habits';
  static const String _goalKey = '_dailyChapterGoal';

  /// Bumped on every change so widgets can rebuild.
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  static Box get _box => Hive.box(boxName);

  static Future<void> init() async {
    if (!Hive.isBoxOpen(boxName)) {
      await Hive.openBox(boxName);
    }
  }

  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Records one unit of activity for today. When [ref] is given (for
  /// example 'John 3'), the same ref is counted at most once per day.
  static Future<void> log(HabitType type, {String? ref}) async {
    if (!Hive.isBoxOpen(boxName)) return;
    final key = dayKey(DateTime.now());
    final raw = _box.get(key);
    final day = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    if (ref != null) {
      final refsKey = '${type.name}Refs';
      final refs = ((day[refsKey] as List?) ?? const []).map((e) => e.toString()).toList();
      if (refs.contains(ref)) return;
      day[refsKey] = [...refs, ref];
    }
    day[type.name] = ((day[type.name] as num?)?.toInt() ?? 0) + 1;
    await _box.put(key, day);
    changes.value++;
  }

  static int countOn(DateTime date, HabitType type) {
    if (!Hive.isBoxOpen(boxName)) return 0;
    final raw = _box.get(dayKey(date));
    if (raw is! Map) return 0;
    return (raw[type.name] as num?)?.toInt() ?? 0;
  }

  static int get dailyChapterGoal =>
      Hive.isBoxOpen(boxName) ? (_box.get(_goalKey) as int? ?? 1) : 1;

  static Future<void> setDailyChapterGoal(int goal) async {
    await _box.put(_goalKey, goal.clamp(1, 50));
    changes.value++;
  }

  /// A day counts toward the Word streak when chapters read + chapters
  /// listened reach the daily goal.
  static bool wordGoalMet(DateTime date) =>
      countOn(date, HabitType.read) + countOn(date, HabitType.listen) >= dailyChapterGoal;

  static bool habitDone(DateTime date, HabitType type) => countOn(date, type) > 0;

  /// Consecutive days ending today. If today is not done yet, the streak
  /// still counts from yesterday so it is not shown as broken mid-day.
  static int currentStreak(bool Function(DateTime) done) {
    var day = _dateOnly(DateTime.now());
    if (!done(day)) day = day.subtract(const Duration(days: 1));
    var streak = 0;
    while (done(day)) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  static int bestStreak(bool Function(DateTime) done) {
    if (!Hive.isBoxOpen(boxName)) return 0;
    final days = _box.keys
        .whereType<String>()
        .where((k) => !k.startsWith('_'))
        .map(DateTime.tryParse)
        .whereType<DateTime>()
        .where(done)
        .map(_dateOnly)
        .toSet()
        .toList()
      ..sort();
    var best = 0;
    var run = 0;
    DateTime? prev;
    for (final d in days) {
      run = (prev != null && d.difference(prev).inDays == 1) ? run + 1 : 1;
      if (run > best) best = run;
      prev = d;
    }
    return best;
  }

  static int wordStreak() => currentStreak(wordGoalMet);
  static int bestWordStreak() => bestStreak(wordGoalMet);
  static int habitStreak(HabitType t) => currentStreak((d) => habitDone(d, t));
  static int bestHabitStreak(HabitType t) => bestStreak((d) => habitDone(d, t));

  static int totalDaysActive() {
    if (!Hive.isBoxOpen(boxName)) return 0;
    return _box.keys
        .whereType<String>()
        .where((k) => !k.startsWith('_'))
        .map(DateTime.tryParse)
        .whereType<DateTime>()
        .where(wordGoalMet)
        .length;
  }
}
