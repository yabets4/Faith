import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// KJV verses (public domain) rotated daily on the dashboard.
const List<(String, String)> _dailyVerses = [
  ('Hebrews 11:1', 'Now faith is the substance of things hoped for, the evidence of things not seen.'),
  ('Proverbs 3:5', 'Trust in the LORD with all thine heart; and lean not unto thine own understanding.'),
  ('Psalms 119:105', 'Thy word is a lamp unto my feet, and a light unto my path.'),
  ('Isaiah 40:31', 'But they that wait upon the LORD shall renew their strength; they shall mount up with wings as eagles.'),
  ('Matthew 28:19', 'Go ye therefore, and teach all nations, baptizing them in the name of the Father, and of the Son, and of the Holy Ghost.'),
  ('John 3:16', 'For God so loved the world, that he gave his only begotten Son, that whosoever believeth in him should not perish, but have everlasting life.'),
  ('Romans 8:28', 'And we know that all things work together for good to them that love God, to them who are the called according to his purpose.'),
  ('Philippians 4:13', 'I can do all things through Christ which strengtheneth me.'),
  ('Joshua 1:9', 'Be strong and of a good courage; be not afraid, neither be thou dismayed: for the LORD thy God is with thee whithersoever thou goest.'),
  ('Psalms 46:10', 'Be still, and know that I am God.'),
  ('2 Corinthians 5:7', 'For we walk by faith, not by sight.'),
  ('Romans 10:17', 'So then faith cometh by hearing, and hearing by the word of God.'),
  ('Matthew 6:33', 'But seek ye first the kingdom of God, and his righteousness; and all these things shall be added unto you.'),
  ('Psalms 23:1', 'The LORD is my shepherd; I shall not want.'),
  ('Jeremiah 29:11', 'For I know the thoughts that I think toward you, saith the LORD, thoughts of peace, and not of evil, to give you an expected end.'),
  ('1 Thessalonians 5:17', 'Pray without ceasing.'),
  ('Galatians 2:20', 'I am crucified with Christ: nevertheless I live; yet not I, but Christ liveth in me.'),
  ('Ephesians 2:8', 'For by grace are ye saved through faith; and that not of yourselves: it is the gift of God.'),
  ('Mark 16:15', 'Go ye into all the world, and preach the gospel to every creature.'),
  ('Psalms 34:8', 'O taste and see that the LORD is good: blessed is the man that trusteth in him.'),
  ('Lamentations 3:22-23', 'It is of the LORD\'s mercies that we are not consumed, because his compassions fail not. They are new every morning.'),
  ('Romans 12:2', 'And be not conformed to this world: but be ye transformed by the renewing of your mind.'),
  ('James 1:5', 'If any of you lack wisdom, let him ask of God, that giveth to all men liberally, and upbraideth not.'),
  ('Isaiah 41:10', 'Fear thou not; for I am with thee: be not dismayed; for I am thy God: I will strengthen thee.'),
  ('John 14:6', 'Jesus saith unto him, I am the way, the truth, and the life: no man cometh unto the Father, but by me.'),
  ('Psalms 37:4', 'Delight thyself also in the LORD; and he shall give thee the desires of thine heart.'),
  ('Matthew 11:28', 'Come unto me, all ye that labour and are heavy laden, and I will give you rest.'),
  ('1 John 1:9', 'If we confess our sins, he is faithful and just to forgive us our sins, and to cleanse us from all unrighteousness.'),
  ('Colossians 3:23', 'And whatsoever ye do, do it heartily, as to the Lord, and not unto men.'),
  ('Micah 6:8', 'He hath shewed thee, O man, what is good; and what doth the LORD require of thee, but to do justly, and to love mercy, and to walk humbly with thy God?'),
  ('Romans 1:16', 'For I am not ashamed of the gospel of Christ: for it is the power of God unto salvation to every one that believeth.'),
];

(String, String) verseOfTheDay([DateTime? date]) {
  final d = date ?? DateTime.now();
  final dayOfYear = d.difference(DateTime(d.year)).inDays;
  return _dailyVerses[dayOfYear % _dailyVerses.length];
}

String greeting([DateTime? now]) {
  final h = (now ?? DateTime.now()).hour;
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}

/// Gradient hero card with today's verse.
class VerseOfDayCard extends StatelessWidget {
  final VoidCallback? onTap;
  const VerseOfDayCard({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    final (ref, text) = verseOfTheDay();
    return Material(
      color: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(AppTheme.radius + 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius + 4),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            gradient: AppTheme.heroGradient,
            borderRadius: BorderRadius.circular(AppTheme.radius + 4),
            boxShadow: [
              BoxShadow(
                color: AppTheme.indigo.withValues(alpha: 0.25),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                right: -20,
                top: -20,
                child: Icon(Icons.auto_awesome, size: 140, color: Colors.white.withValues(alpha: 0.06)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.gold.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'VERSE OF THE DAY',
                            style: TextStyle(
                              color: AppTheme.gold,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '“$text”',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        height: 1.45,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '— $ref',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Square-ish shortcut tile with a tinted icon.
class QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final Color? color;
  final VoidCallback onTap;
  const QuickActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = color ?? scheme.primary;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: c.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: c, size: 22),
              ),
              const SizedBox(height: 12),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              if (subtitle != null)
                Text(subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Number + label tile, used for prayer stats.
class StatTile extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final IconData icon;
  const StatTile({super.key, required this.label, required this.value, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text('$value',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: color)),
          Text(label, style: Theme.of(context).textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

/// Row inside a grouped card: icon, title, value, chevron.
class InfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback? onTap;
  const InfoRow({super.key, required this.icon, required this.title, required this.value, this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final empty = value == 'N/A' || value.isEmpty;
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: scheme.primary.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: scheme.primary),
      ),
      title: Text(title, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
      subtitle: Text(
        empty ? 'Nothing yet' : value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: empty ? scheme.outline : scheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
      ),
      trailing: onTap == null ? null : Icon(Icons.chevron_right, color: scheme.outline),
    );
  }
}

/// Card that groups [InfoRow]s with thin dividers.
class GroupCard extends StatelessWidget {
  final List<Widget> children;
  const GroupCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) items.add(const Divider(indent: 68, endIndent: 16));
      items.add(children[i]);
    }
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: items),
      ),
    );
  }
}
