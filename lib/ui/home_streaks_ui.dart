import 'package:flutter/material.dart';
import '../services/streak_service.dart';

/// Compact card for the dashboard. Tapping opens [HomeStreaksUi].
class StreakSummaryCard extends StatelessWidget {
  const StreakSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ValueListenableBuilder<int>(
      valueListenable: StreakService.changes,
      builder: (context, _, __) {
        final streak = StreakService.wordStreak();
        final today = DateTime.now();
        final doneToday = StreakService.wordGoalMet(today);
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const HomeStreaksUi()),
          ),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(Icons.local_fire_department,
                      size: 40, color: streak > 0 ? Colors.deepOrange : scheme.outline),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$streak day${streak == 1 ? '' : 's'} streak',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          doneToday
                              ? 'Today\'s goal done'
                              : 'Read or listen to ${StreakService.dailyChapterGoal} chapter${StreakService.dailyChapterGoal == 1 ? '' : 's'} today',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        _WeekDots(today: today),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WeekDots extends StatelessWidget {
  final DateTime today;
  const _WeekDots({required this.today});

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: List.generate(7, (i) {
        final d = DateTime(today.year, today.month, today.day).subtract(Duration(days: 6 - i));
        final done = StreakService.wordGoalMet(d);
        return Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Column(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? Colors.deepOrange : scheme.surfaceContainerHighest,
                  border: i == 6 ? Border.all(color: scheme.primary, width: 1.5) : null,
                ),
                child: done ? const Icon(Icons.check, size: 12, color: Colors.white) : null,
              ),
              Text(_letters[d.weekday - 1], style: const TextStyle(fontSize: 10)),
            ],
          ),
        );
      }),
    );
  }
}

class HomeStreaksUi extends StatelessWidget {
  const HomeStreaksUi({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Habit Streaks'), centerTitle: true),
      body: ValueListenableBuilder<int>(
        valueListenable: StreakService.changes,
        builder: (context, _, __) {
          final goal = StreakService.dailyChapterGoal;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _BigStreak(
                current: StreakService.wordStreak(),
                best: StreakService.bestWordStreak(),
                total: StreakService.totalDaysActive(),
              ),
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.flag),
                  title: const Text('Daily goal'),
                  subtitle: Text('$goal chapter${goal == 1 ? '' : 's'} read or listened'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: goal > 1 ? () => StreakService.setDailyChapterGoal(goal - 1) : null,
                      ),
                      Text('$goal', style: Theme.of(context).textTheme.titleMedium),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () => StreakService.setDailyChapterGoal(goal + 1),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Habits', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              for (final t in HabitType.values) _HabitRow(type: t),
              const SizedBox(height: 16),
              Text('Last 16 weeks', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              const _Heatmap(weeks: 16),
            ],
          );
        },
      ),
    );
  }
}

class _BigStreak extends StatelessWidget {
  final int current;
  final int best;
  final int total;
  const _BigStreak({required this.current, required this.best, required this.total});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget stat(String label, int value) => Expanded(
          child: Column(
            children: [
              Text('$value',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        );
    return Card(
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
        child: Column(
          children: [
            Icon(Icons.local_fire_department,
                size: 56, color: current > 0 ? Colors.deepOrange : scheme.outline),
            Text('$current day${current == 1 ? '' : 's'}',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
            const Text('Word streak'),
            const SizedBox(height: 16),
            Row(children: [stat('Best streak', best), stat('Days in the Word', total)]),
          ],
        ),
      ),
    );
  }
}

class _HabitRow extends StatelessWidget {
  final HabitType type;
  const _HabitRow({required this.type});

  IconData get _icon {
    switch (type) {
      case HabitType.read:
        return Icons.menu_book;
      case HabitType.listen:
        return Icons.headphones;
      case HabitType.pray:
        return Icons.volunteer_activism;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cur = StreakService.habitStreak(type);
    final best = StreakService.bestHabitStreak(type);
    final today = StreakService.countOn(DateTime.now(), type);
    return Card(
      child: ListTile(
        leading: Icon(_icon),
        title: Text(type.label),
        subtitle: Text('Today: $today  ·  Best: $best days'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.local_fire_department, color: cur > 0 ? Colors.deepOrange : null),
            Text('$cur', style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}

class _Heatmap extends StatelessWidget {
  final int weeks;
  const _Heatmap({required this.weeks});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // Start on the Monday `weeks - 1` weeks ago.
    final start = today.subtract(Duration(days: today.weekday - 1 + (weeks - 1) * 7));
    final goal = StreakService.dailyChapterGoal;

    Color cellColor(DateTime d) {
      if (d.isAfter(today)) return Colors.transparent;
      final n = StreakService.countOn(d, HabitType.read) + StreakService.countOn(d, HabitType.listen);
      if (n == 0) return scheme.surfaceContainerHighest;
      final t = (n / goal).clamp(0.25, 1.0);
      return Color.lerp(Colors.orange.shade200, Colors.deepOrange.shade700, t)!;
    }

    return LayoutBuilder(builder: (context, c) {
      final size = ((c.maxWidth - (weeks - 1) * 3) / weeks).clamp(8.0, 22.0);
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(weeks, (w) {
          return Padding(
            padding: EdgeInsets.only(right: w == weeks - 1 ? 0 : 3),
            child: Column(
              children: List.generate(7, (dIdx) {
                final d = start.add(Duration(days: w * 7 + dIdx));
                return Container(
                  width: size,
                  height: size,
                  margin: const EdgeInsets.only(bottom: 3),
                  decoration: BoxDecoration(
                    color: cellColor(d),
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          );
        }),
      );
    });
  }
}
