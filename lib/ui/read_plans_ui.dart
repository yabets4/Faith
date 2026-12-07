import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/reading_plan_service.dart';
import 'read_page_ui.dart';

/// Lists all reading plans; active plans are shown first.
class ReadPlansUi extends StatelessWidget {
  const ReadPlansUi({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reading Plans'), centerTitle: true),
      body: FutureBuilder<List<ReadingPlan>>(
        future: ReadingPlanService.plans(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          return ValueListenableBuilder<int>(
            valueListenable: ReadingPlanService.changes,
            builder: (context, _, __) {
              final plans = snap.data!;
              final active = plans.where((p) => ReadingPlanService.isActive(p.id)).toList();
              final other = plans.where((p) => !ReadingPlanService.isActive(p.id)).toList();
              return ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  if (active.isNotEmpty) ...[
                    _header(context, 'My plans'),
                    for (final p in active) _PlanTile(plan: p),
                    const SizedBox(height: 12),
                  ],
                  _header(context, active.isEmpty ? 'Choose a plan' : 'More plans'),
                  for (final p in other) _PlanTile(plan: p),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _header(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
        child: Text(text,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
      );
}

class _PlanTile extends StatelessWidget {
  final ReadingPlan plan;
  const _PlanTile({required this.plan});

  @override
  Widget build(BuildContext context) {
    final p = ReadingPlanService.progress(plan.id);
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ReadPlanDetailUi(plan: plan)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(plan.title,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                  ),
                  Text('${plan.days} days', style: Theme.of(context).textTheme.labelMedium),
                ],
              ),
              const SizedBox(height: 4),
              Text(plan.description, style: Theme.of(context).textTheme.bodySmall),
              if (p != null) ...[
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: p.daysDone(plan) / plan.days,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
                const SizedBox(height: 6),
                Builder(builder: (context) {
                  final behind = p.daysBehind(plan);
                  final next = p.nextDay(plan);
                  return Text(
                    next == null
                        ? 'Completed!'
                        : 'Day ${next + 1} of ${plan.days}'
                            '${behind > 1 ? '  ·  $behind days behind' : behind == 0 ? '  ·  on track' : ''}',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: behind > 1 ? scheme.error : scheme.primary,
                        ),
                  );
                }),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ReadPlanDetailUi extends StatefulWidget {
  final ReadingPlan plan;
  const ReadPlanDetailUi({super.key, required this.plan});

  @override
  State<ReadPlanDetailUi> createState() => _ReadPlanDetailUiState();
}

class _ReadPlanDetailUiState extends State<ReadPlanDetailUi> {
  final _scroll = ScrollController();
  bool _scrolled = false;

  ReadingPlan get plan => widget.plan;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToDay(int day) {
    if (_scrolled) return;
    _scrolled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        // Header is ~150px, collapsed day tiles ~80px.
        final target = (150.0 + day * 80.0 - 80.0).clamp(0.0, _scroll.position.maxScrollExtent);
        _scroll.jumpTo(target);
      }
    });
  }

  Future<void> _confirmStop() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Stop this plan?'),
        content: const Text('Your progress for this plan will be removed. Your streaks are kept.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Stop plan')),
        ],
      ),
    );
    if (ok == true) await ReadingPlanService.stop(plan.id);
  }

  void _openChapter(ChapterRef ref) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReadPageUi(
          initialBook: ref.book,
          initialChapter: ref.chapter,
          showBackButton: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: ReadingPlanService.changes,
      builder: (context, _, __) {
        final p = ReadingPlanService.progress(plan.id);
        return Scaffold(
          appBar: AppBar(
            title: Text(plan.title),
            actions: [
              if (p != null)
                IconButton(
                  icon: const Icon(Icons.stop_circle_outlined),
                  tooltip: 'Stop plan',
                  onPressed: _confirmStop,
                ),
            ],
          ),
          floatingActionButton: p == null
              ? FloatingActionButton.extended(
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Start plan'),
                  onPressed: () => ReadingPlanService.start(plan.id),
                )
              : null,
          body: _buildBody(context, p),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, PlanProgress? p) {
    final scheme = Theme.of(context).colorScheme;
    final next = p?.nextDay(plan);
    if (p != null && next != null) _scrollToDay(next);
    final fmt = DateFormat.MMMd();

    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: plan.days + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(plan.description),
                const SizedBox(height: 8),
                Text('${plan.totalChapters} chapters · ${plan.days} days',
                    style: Theme.of(context).textTheme.labelMedium),
                if (p != null) ...[
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: p.daysDone(plan) / plan.days,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 6),
                  Text('${p.daysDone(plan)} of ${plan.days} days done · started ${fmt.format(p.start)}'),
                ],
              ],
            ),
          );
        }
        final day = i - 1;
        final chapters = plan.schedule[day];
        final dayDone = p?.isDayDone(plan, day) ?? false;
        final isToday = p != null && p.scheduledDay(plan) == day;
        final date = p?.start.add(Duration(days: day));
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: isToday ? BorderSide(color: scheme.primary, width: 2) : BorderSide.none,
          ),
          child: ExpansionTile(
            initiallyExpanded: p != null && day == next,
            shape: const Border(),
            leading: p == null
                ? CircleAvatar(radius: 14, child: Text('${day + 1}', style: const TextStyle(fontSize: 11)))
                : Checkbox(
                    value: dayDone,
                    onChanged: (v) => ReadingPlanService.setDayDone(plan, day, v ?? false),
                  ),
            title: Text('Day ${day + 1}${isToday ? ' · Today' : ''}'
                '${date != null ? '  (${fmt.format(date)})' : ''}'),
            subtitle: Text(_summarize(chapters), maxLines: 2, overflow: TextOverflow.ellipsis),
            children: [
              for (var c = 0; c < chapters.length; c++)
                ListTile(
                  dense: true,
                  leading: p == null
                      ? const Icon(Icons.menu_book_outlined)
                      : Checkbox(
                          value: p.isChapterDone(day, c),
                          onChanged: (v) =>
                              ReadingPlanService.setChapterDone(plan.id, day, c, v ?? false),
                        ),
                  title: Text(chapters[c].toString()),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openChapter(chapters[c]),
                ),
            ],
          ),
        );
      },
    );
  }

  /// "Genesis 1–3, Matthew 1, Psalms 1"
  static String _summarize(List<ChapterRef> refs) {
    final parts = <String>[];
    var i = 0;
    while (i < refs.length) {
      var j = i;
      while (j + 1 < refs.length &&
          refs[j + 1].book == refs[i].book &&
          refs[j + 1].chapter == refs[j].chapter + 1) {
        j++;
      }
      parts.add(i == j
          ? '${refs[i].book} ${refs[i].chapter}'
          : '${refs[i].book} ${refs[i].chapter}–${refs[j].chapter}');
      i = j + 1;
    }
    return parts.join(', ');
  }
}
