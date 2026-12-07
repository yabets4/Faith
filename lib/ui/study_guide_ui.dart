import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Explains the difference between Read and Study, how the study tools
/// work, and a simple method (S.O.A.P.) for studying a passage.
class StudyGuideUi extends StatelessWidget {
  const StudyGuideUi({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('How to study')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: AppTheme.heroGradient,
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Read vs. Study',
                          style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                      SizedBox(height: 8),
                      Text(
                        'Reading is about covering Scripture and hearing God daily. '
                        'Studying is about slowing down on one passage to understand what it '
                        'meant, what it means, and how to live it.',
                        style: TextStyle(color: Colors.white, height: 1.5, fontSize: 15),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                LayoutBuilder(builder: (context, c) {
                  final wide = c.maxWidth > 560;
                  final read = _CompareCard(
                    icon: Icons.menu_book_rounded,
                    title: 'Read tab',
                    color: scheme.primary,
                    points: const [
                      'Go through whole chapters or books',
                      'Follow a reading plan and build a streak',
                      'English (KJV), Amharic, or both side by side',
                      'Listen to the Amharic audio Bible',
                    ],
                    goal: 'Goal: breadth and daily habit',
                  );
                  final study = _CompareCard(
                    icon: Icons.school_rounded,
                    title: 'Study tab',
                    color: scheme.tertiary,
                    points: const [
                      'Stay on one passage, often a few verses',
                      'Tap highlighted words to see the original Hebrew or Greek',
                      'Look words up in the Strong\'s dictionary',
                      'Write observations and prayers in Notes',
                    ],
                    goal: 'Goal: depth and understanding',
                  );
                  return wide
                      ? IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [Expanded(child: read), const SizedBox(width: 12), Expanded(child: study)],
                          ),
                        )
                      : Column(children: [read, const SizedBox(height: 12), study]);
                }),
                const SizedBox(height: 24),
                Text('Using the Study tools', style: text.titleLarge),
                const SizedBox(height: 8),
                const _ToolRow(
                  icon: Icons.touch_app_rounded,
                  title: 'Highlighted words',
                  body: 'Words in color have a Strong\'s number. Tap one to see the original Hebrew (Old '
                      'Testament) or Greek (New Testament) word, how it is pronounced, and what it means.',
                ),
                const _ToolRow(
                  icon: Icons.format_list_numbered_rounded,
                  title: 'Verse numbers',
                  body: 'Tap a verse number to save that verse into your Bible Notes, then add your thoughts.',
                ),
                const _ToolRow(
                  icon: Icons.search_rounded,
                  title: 'Search',
                  body: 'Find every place a word appears. Comparing passages is one of the best ways to understand a word.',
                ),
                const _ToolRow(
                  icon: Icons.edit_note_rounded,
                  title: 'Notes',
                  body: 'Keep Bible notes, personal notes and study notes. Use them for the S.O.A.P. steps below.',
                ),
                const SizedBox(height: 24),
                Text('A simple method: S.O.A.P.', style: text.titleLarge),
                const SizedBox(height: 4),
                Text('Pick a short passage (5–15 verses) and work through four steps.',
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                const SizedBox(height: 12),
                const _Step(
                  letter: 'S',
                  title: 'Scripture',
                  body: 'Read the passage slowly, twice. Save the verse that stands out to you in Notes.',
                ),
                const _Step(
                  letter: 'O',
                  title: 'Observation',
                  body: 'Ask: Who is speaking, and to whom? What happens? What words repeat? '
                      'Tap key words to see their original meaning.',
                ),
                const _Step(
                  letter: 'A',
                  title: 'Application',
                  body: 'What does this teach about God? Is there a command to obey, a promise to trust, '
                      'or a sin to avoid? Write one practical step for today.',
                ),
                const _Step(
                  letter: 'P',
                  title: 'Prayer',
                  body: 'Pray the passage back to God. You can add it to the Pray tab to follow up later.',
                ),
                const SizedBox(height: 24),
                Text('Good places to start', style: text.titleLarge),
                const SizedBox(height: 8),
                const Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(label: Text('John 1 – who Jesus is')),
                    Chip(label: Text('Romans 3–8 – the gospel')),
                    Chip(label: Text('Psalm 23 – trust')),
                    Chip(label: Text('Matthew 5–7 – Sermon on the Mount')),
                    Chip(label: Text('Ephesians 2 – grace')),
                    Chip(label: Text('James 1 – faith in trials')),
                  ],
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.school_rounded),
                  label: const Text('Start studying'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompareCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final List<String> points;
  final String goal;
  const _CompareCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.points,
    required this.goal,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, color: color),
              const SizedBox(width: 8),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
            ]),
            const SizedBox(height: 10),
            for (final p in points)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(p)),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Text(goal, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

class _ToolRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  const _ToolRow({required this.icon, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: scheme.primary, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(body, style: TextStyle(color: scheme.onSurfaceVariant, height: 1.45)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final String letter;
  final String title;
  final String body;
  const _Step({required this.letter, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: scheme.tertiaryContainer,
              child: Text(letter,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: scheme.onTertiaryContainer)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(body, style: const TextStyle(height: 1.45)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
