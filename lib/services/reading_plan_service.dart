import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:hive_flutter/hive_flutter.dart';
import 'streak_service.dart';

class ChapterRef {
  final String book;
  final int chapter;
  const ChapterRef(this.book, this.chapter);

  @override
  String toString() => '$book $chapter';
}

class ReadingPlan {
  final String id;
  final String title;
  final String description;
  final int days;

  /// days[i] = chapters to read on day i (0-based).
  final List<List<ChapterRef>> schedule;

  const ReadingPlan({
    required this.id,
    required this.title,
    required this.description,
    required this.days,
    required this.schedule,
  });

  int get totalChapters => schedule.fold(0, (s, d) => s + d.length);
}

/// Progress for one started plan, stored in the `readingPlans` box as a Map:
///   {'start': ISO date, 'done': ['day:index', ...]}
class PlanProgress {
  final DateTime start;
  final Set<String> done;
  PlanProgress(this.start, this.done);

  bool isChapterDone(int day, int index) => done.contains('$day:$index');

  bool isDayDone(ReadingPlan plan, int day) {
    final n = plan.schedule[day].length;
    for (var i = 0; i < n; i++) {
      if (!isChapterDone(day, i)) return false;
    }
    return true;
  }

  int daysDone(ReadingPlan plan) =>
      List.generate(plan.days, (d) => d).where((d) => isDayDone(plan, d)).length;

  /// Day index the reader should be on today (0-based, clamped).
  int scheduledDay(ReadingPlan plan) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final s = DateTime(start.year, start.month, start.day);
    return today.difference(s).inDays.clamp(0, plan.days - 1);
  }

  /// First unfinished day, or null when the plan is complete.
  int? nextDay(ReadingPlan plan) {
    for (var d = 0; d < plan.days; d++) {
      if (!isDayDone(plan, d)) return d;
    }
    return null;
  }

  /// Number of scheduled days (up to and including today) not yet finished.
  int daysBehind(ReadingPlan plan) {
    final upTo = scheduledDay(plan);
    var behind = 0;
    for (var d = 0; d <= upTo; d++) {
      if (!isDayDone(plan, d)) behind++;
    }
    return behind;
  }
}

class ReadingPlanService {
  ReadingPlanService._();

  static const String boxName = 'readingPlans';
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);
  static List<ReadingPlan>? _plans;
  static List<Map<String, dynamic>>? _books;

  static Box get _box => Hive.box(boxName);

  static Future<void> init() async {
    if (!Hive.isBoxOpen(boxName)) await Hive.openBox(boxName);
  }

  static Future<List<Map<String, dynamic>>> books() async {
    if (_books != null) return _books!;
    final raw = await rootBundle.loadString('lib/bible_data/book.chapters.json');
    _books = (jsonDecode(raw) as List).map((e) => Map<String, dynamic>.from(e)).toList();
    return _books!;
  }

  static Future<List<ReadingPlan>> plans() async {
    if (_plans != null) return _plans!;
    final b = await books();

    List<ChapterRef> range(String from, String to) {
      final start = b.indexWhere((x) => x['book'] == from);
      final end = b.indexWhere((x) => x['book'] == to);
      return [
        for (var i = start; i <= end; i++)
          for (var c = 1; c <= (b[i]['chapters'] as int); c++) ChapterRef(b[i]['book'], c),
      ];
    }

    List<List<ChapterRef>> split(List<ChapterRef> all, int days) => [
          for (var d = 0; d < days; d++)
            all.sublist((d * all.length) ~/ days, ((d + 1) * all.length) ~/ days),
        ];

    /// Weaves several tracks together so each day has some of each.
    List<List<ChapterRef>> weave(List<List<ChapterRef>> tracks, int days) {
      final parts = tracks.map((t) => split(t, days)).toList();
      return [
        for (var d = 0; d < days; d++) [for (final p in parts) ...p[d]],
      ];
    }

    final whole = range('Genesis', 'Revelation');
    final ot = range('Genesis', 'Malachi');
    final nt = range('Matthew', 'Revelation');
    final psalms = range('Psalms', 'Psalms');
    final proverbs = range('Proverbs', 'Proverbs');
    final otNoWisdom = ot
        .where((c) => c.book != 'Psalms' && c.book != 'Proverbs')
        .toList();

    _plans = [
      ReadingPlan(
        id: 'bible_1y_balanced',
        title: 'Bible in a Year (Balanced)',
        description: 'Old Testament, New Testament, Psalms and Proverbs each day.',
        days: 365,
        schedule: weave([otNoWisdom, nt, psalms, proverbs], 365),
      ),
      ReadingPlan(
        id: 'bible_1y_canonical',
        title: 'Bible in a Year (Cover to Cover)',
        description: 'Genesis to Revelation in order, about 3–4 chapters a day.',
        days: 365,
        schedule: split(whole, 365),
      ),
      ReadingPlan(
        id: 'nt_90',
        title: 'New Testament in 90 Days',
        description: 'Matthew to Revelation, about 3 chapters a day.',
        days: 90,
        schedule: split(nt, 90),
      ),
      ReadingPlan(
        id: 'gospels_30',
        title: 'The Gospels in 30 Days',
        description: 'Walk with Jesus through Matthew, Mark, Luke and John.',
        days: 30,
        schedule: split(range('Matthew', 'John'), 30),
      ),
      ReadingPlan(
        id: 'psalms_proverbs_31',
        title: 'Psalms & Proverbs in a Month',
        description: 'About 5 Psalms and 1 Proverb each day for 31 days.',
        days: 31,
        schedule: weave([psalms, proverbs], 31),
      ),
      ReadingPlan(
        id: 'acts_epistles_60',
        title: 'Acts & the Letters in 60 Days',
        description: 'The early church and the apostles\' letters.',
        days: 60,
        schedule: split(range('Acts', 'Jude'), 60),
      ),
      ReadingPlan(
        id: 'ot_1y',
        title: 'Old Testament in a Year',
        description: 'Genesis to Malachi, about 2–3 chapters a day.',
        days: 365,
        schedule: split(ot, 365),
      ),
    ];
    return _plans!;
  }

  static PlanProgress? progress(String planId) {
    final raw = _box.get(planId);
    if (raw is! Map) return null;
    final start = DateTime.tryParse(raw['start'] as String? ?? '') ?? DateTime.now();
    final done = ((raw['done'] as List?) ?? const []).map((e) => e.toString()).toSet();
    return PlanProgress(start, done);
  }

  static bool isActive(String planId) => _box.get(planId) is Map;

  static Future<void> _save(String planId, PlanProgress p) async {
    await _box.put(planId, {'start': p.start.toIso8601String(), 'done': p.done.toList()});
    changes.value++;
  }

  static Future<void> start(String planId) async {
    final now = DateTime.now();
    await _save(planId, PlanProgress(DateTime(now.year, now.month, now.day), {}));
  }

  static Future<void> stop(String planId) async {
    await _box.delete(planId);
    changes.value++;
  }

  static Future<void> setChapterDone(String planId, int day, int index, bool done) async {
    final p = progress(planId);
    if (p == null) return;
    final key = '$day:$index';
    final changed = done ? p.done.add(key) : p.done.remove(key);
    if (!changed) return;
    await _save(planId, p);
    if (done) {
      final plan = (await plans()).firstWhere((x) => x.id == planId);
      await StreakService.log(HabitType.read, ref: plan.schedule[day][index].toString());
    }
  }

  static Future<void> setDayDone(ReadingPlan plan, int day, bool done) async {
    final p = progress(plan.id);
    if (p == null) return;
    final added = <ChapterRef>[];
    for (var i = 0; i < plan.schedule[day].length; i++) {
      final key = '$day:$i';
      if (done) {
        if (p.done.add(key)) added.add(plan.schedule[day][i]);
      } else {
        p.done.remove(key);
      }
    }
    await _save(plan.id, p);
    for (final c in added) {
      await StreakService.log(HabitType.read, ref: c.toString());
    }
  }
}
