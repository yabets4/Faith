import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Bible translations bundled with the app.
enum Translation { kjv, amharic1962 }

extension TranslationInfo on Translation {
  String get asset {
    switch (this) {
      case Translation.kjv:
        return 'lib/bible_data/kjv.json';
      case Translation.amharic1962:
        return 'lib/bible_data/amharic_1962.json';
    }
  }

  String get shortName {
    switch (this) {
      case Translation.kjv:
        return 'KJV';
      case Translation.amharic1962:
        return 'አማርኛ 1954';
    }
  }

  String get fullName {
    switch (this) {
      case Translation.kjv:
        return 'King James Version';
      case Translation.amharic1962:
        return 'Amharic Bible, 1954 E.C. (1962)';
    }
  }
}

class Verse {
  final int number;
  final String text;
  const Verse(this.number, this.text);
}

/// Loads translations once (off the UI thread) and serves chapters by the
/// English book name used throughout the app ("Genesis", "1 John"…).
class BibleRepository {
  BibleRepository._();

  static final Map<Translation, Future<List<dynamic>?>> _cache = {};

  static Future<List<dynamic>?> _load(Translation t) => _cache.putIfAbsent(t, () async {
        try {
          final raw = await rootBundle.loadString(t.asset);
          return await compute(_decode, raw);
        } catch (e) {
          debugPrint('Bible ${t.name} not available: $e');
          return null;
        }
      });

  static List<dynamic> _decode(String raw) => jsonDecode(raw) as List<dynamic>;

  static Future<bool> isAvailable(Translation t) async => (await _load(t)) != null;

  /// Local book name, e.g. "የዮሐንስ ወንጌል" for John in Amharic.
  static Future<String?> bookName(Translation t, String englishBook) async {
    final data = await _load(t);
    final b = data?.firstWhere((x) => x['book'] == englishBook, orElse: () => null);
    if (b == null) return null;
    return (b['name'] as String?) ?? englishBook;
  }

  static Future<List<Verse>> chapter(Translation t, String englishBook, int chapter) async {
    final data = await _load(t);
    if (data == null) return const [];
    final b = data.firstWhere((x) => x['book'] == englishBook, orElse: () => null);
    if (b == null) return const [];
    final chapters = b['chapters'] as List;
    if (chapter < 1 || chapter > chapters.length) return const [];
    return [
      for (final v in chapters[chapter - 1]['verses'] as List)
        Verse(int.tryParse(v['verse'].toString()) ?? 0, v['text'].toString().trim()),
    ];
  }
}
