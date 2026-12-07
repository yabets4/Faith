import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

class AudioBook {
  final String code; // USFM code, e.g. GEN
  final String english;
  final String amharic;
  final int chapters;
  final bool isNewTestament;
  const AudioBook(this.code, this.english, this.amharic, this.chapters, this.isNewTestament);

  /// 1-based canonical order (Genesis = 1, Matthew = 40).
  int get order => AmharicAudioService.books.indexOf(this) + 1;
}

/// Amharic audio Bible without any online API.
///
/// Two sources, tried in this order:
/// 1. Local files the user imported (MP3/M4A/etc.), matched to book and
///    chapter from their file and folder names.
/// 2. An optional URL template, e.g. `https://example.org/amh/{order2}_{code}/{chapter3}.mp3`.
///
/// Library is stored in the `amharicAudio` box: key 'GEN:1' -> file path.
class AmharicAudioService {
  AmharicAudioService._();

  static const String boxName = 'amharicAudio';
  static const String _templateKey = '_urlTemplate';
  static const String _lastKey = '_lastPlayed';
  static const List<String> audioExtensions = ['mp3', 'm4a', 'aac', 'ogg', 'opus', 'wav', 'flac'];

  /// Free Amharic audio Bible (all 66 books, one ZIP per book) on
  /// WordProject. Their terms allow linking to their site but not apps that
  /// stream the whole audio Bible from their servers, so the app links here
  /// and the user downloads the ZIPs and imports them.
  static const String wordProjectAmharicUrl =
      'https://www.wordproject.org/bibles/audio/17_amharic/index.htm';

  static final ValueNotifier<int> changes = ValueNotifier<int>(0);
  static Box get _box => Hive.box(boxName);

  static Future<void> init() async {
    if (!Hive.isBoxOpen(boxName)) await Hive.openBox(boxName);
  }

  static const List<AudioBook> books = [
    AudioBook('GEN', 'Genesis', 'ኦሪት ዘፍጥረት', 50, false),
    AudioBook('EXO', 'Exodus', 'ኦሪት ዘጸአት', 40, false),
    AudioBook('LEV', 'Leviticus', 'ኦሪት ዘሌዋውያን', 27, false),
    AudioBook('NUM', 'Numbers', 'ኦሪት ዘኍልቍ', 36, false),
    AudioBook('DEU', 'Deuteronomy', 'ኦሪት ዘዳግም', 34, false),
    AudioBook('JOS', 'Joshua', 'መጽሐፈ ኢያሱ', 24, false),
    AudioBook('JDG', 'Judges', 'መጽሐፈ መሳፍንት', 21, false),
    AudioBook('RUT', 'Ruth', 'መጽሐፈ ሩት', 4, false),
    AudioBook('1SA', '1 Samuel', '1ኛ ሳሙኤል', 31, false),
    AudioBook('2SA', '2 Samuel', '2ኛ ሳሙኤል', 24, false),
    AudioBook('1KI', '1 Kings', '1ኛ ነገሥት', 22, false),
    AudioBook('2KI', '2 Kings', '2ኛ ነገሥት', 25, false),
    AudioBook('1CH', '1 Chronicles', '1ኛ ዜና መዋዕል', 29, false),
    AudioBook('2CH', '2 Chronicles', '2ኛ ዜና መዋዕል', 36, false),
    AudioBook('EZR', 'Ezra', 'መጽሐፈ ዕዝራ', 10, false),
    AudioBook('NEH', 'Nehemiah', 'መጽሐፈ ነህምያ', 13, false),
    AudioBook('EST', 'Esther', 'መጽሐፈ አስቴር', 10, false),
    AudioBook('JOB', 'Job', 'መጽሐፈ ኢዮብ', 42, false),
    AudioBook('PSA', 'Psalms', 'መዝሙረ ዳዊት', 150, false),
    AudioBook('PRO', 'Proverbs', 'መጽሐፈ ምሳሌ', 31, false),
    AudioBook('ECC', 'Ecclesiastes', 'መጽሐፈ መክብብ', 12, false),
    AudioBook('SNG', 'Song of Solomon', 'መኃልየ መኃልይ', 8, false),
    AudioBook('ISA', 'Isaiah', 'ትንቢተ ኢሳይያስ', 66, false),
    AudioBook('JER', 'Jeremiah', 'ትንቢተ ኤርምያስ', 52, false),
    AudioBook('LAM', 'Lamentations', 'ሰቆቃው ኤርምያስ', 5, false),
    AudioBook('EZK', 'Ezekiel', 'ትንቢተ ሕዝቅኤል', 48, false),
    AudioBook('DAN', 'Daniel', 'ትንቢተ ዳንኤል', 12, false),
    AudioBook('HOS', 'Hosea', 'ትንቢተ ሆሴዕ', 14, false),
    AudioBook('JOL', 'Joel', 'ትንቢተ ኢዩኤል', 3, false),
    AudioBook('AMO', 'Amos', 'ትንቢተ አሞጽ', 9, false),
    AudioBook('OBA', 'Obadiah', 'ትንቢተ አብድዩ', 1, false),
    AudioBook('JON', 'Jonah', 'ትንቢተ ዮናስ', 4, false),
    AudioBook('MIC', 'Micah', 'ትንቢተ ሚክያስ', 7, false),
    AudioBook('NAM', 'Nahum', 'ትንቢተ ናሆም', 3, false),
    AudioBook('HAB', 'Habakkuk', 'ትንቢተ ዕንባቆም', 3, false),
    AudioBook('ZEP', 'Zephaniah', 'ትንቢተ ሶፎንያስ', 3, false),
    AudioBook('HAG', 'Haggai', 'ትንቢተ ሐጌ', 2, false),
    AudioBook('ZEC', 'Zechariah', 'ትንቢተ ዘካርያስ', 14, false),
    AudioBook('MAL', 'Malachi', 'ትንቢተ ሚልክያስ', 4, false),
    AudioBook('MAT', 'Matthew', 'የማቴዎስ ወንጌል', 28, true),
    AudioBook('MRK', 'Mark', 'የማርቆስ ወንጌል', 16, true),
    AudioBook('LUK', 'Luke', 'የሉቃስ ወንጌል', 24, true),
    AudioBook('JHN', 'John', 'የዮሐንስ ወንጌል', 21, true),
    AudioBook('ACT', 'Acts', 'የሐዋርያት ሥራ', 28, true),
    AudioBook('ROM', 'Romans', 'ወደ ሮሜ ሰዎች', 16, true),
    AudioBook('1CO', '1 Corinthians', '1ኛ ወደ ቆሮንቶስ', 16, true),
    AudioBook('2CO', '2 Corinthians', '2ኛ ወደ ቆሮንቶስ', 13, true),
    AudioBook('GAL', 'Galatians', 'ወደ ገላትያ ሰዎች', 6, true),
    AudioBook('EPH', 'Ephesians', 'ወደ ኤፌሶን ሰዎች', 6, true),
    AudioBook('PHP', 'Philippians', 'ወደ ፊልጵስዩስ ሰዎች', 4, true),
    AudioBook('COL', 'Colossians', 'ወደ ቈላስይስ ሰዎች', 4, true),
    AudioBook('1TH', '1 Thessalonians', '1ኛ ወደ ተሰሎንቄ', 5, true),
    AudioBook('2TH', '2 Thessalonians', '2ኛ ወደ ተሰሎንቄ', 3, true),
    AudioBook('1TI', '1 Timothy', '1ኛ ወደ ጢሞቴዎስ', 6, true),
    AudioBook('2TI', '2 Timothy', '2ኛ ወደ ጢሞቴዎስ', 4, true),
    AudioBook('TIT', 'Titus', 'ወደ ቲቶ', 3, true),
    AudioBook('PHM', 'Philemon', 'ወደ ፊልሞና', 1, true),
    AudioBook('HEB', 'Hebrews', 'ወደ ዕብራውያን', 13, true),
    AudioBook('JAS', 'James', 'የያዕቆብ መልእክት', 5, true),
    AudioBook('1PE', '1 Peter', '1ኛ የጴጥሮስ', 5, true),
    AudioBook('2PE', '2 Peter', '2ኛ የጴጥሮስ', 3, true),
    AudioBook('1JN', '1 John', '1ኛ የዮሐንስ', 5, true),
    AudioBook('2JN', '2 John', '2ኛ የዮሐንስ', 1, true),
    AudioBook('3JN', '3 John', '3ኛ የዮሐንስ', 1, true),
    AudioBook('JUD', 'Jude', 'የይሁዳ መልእክት', 1, true),
    AudioBook('REV', 'Revelation', 'የዮሐንስ ራእይ', 22, true),
  ];

  static AudioBook? bookByCode(String code) {
    for (final b in books) {
      if (b.code == code) return b;
    }
    return null;
  }

  static AudioBook? bookByEnglish(String name) {
    for (final b in books) {
      if (b.english.toLowerCase() == name.toLowerCase()) return b;
    }
    return null;
  }

  // ---------- Library ----------

  static String _key(String code, int chapter) => '$code:$chapter';

  static String? localPath(AudioBook book, int chapter) {
    final v = _box.get(_key(book.code, chapter));
    if (v is! String) return null;
    return File(v).existsSync() ? v : null;
  }

  static int localChapterCount(AudioBook book) {
    var n = 0;
    for (var c = 1; c <= book.chapters; c++) {
      if (_box.get(_key(book.code, c)) is String) n++;
    }
    return n;
  }

  static int get totalLocalChapters =>
      _box.keys.whereType<String>().where((k) => !k.startsWith('_')).length;

  static String? get urlTemplate {
    final v = _box.get(_templateKey);
    return (v is String && v.trim().isNotEmpty) ? v.trim() : null;
  }

  static Future<void> setUrlTemplate(String? template) async {
    if (template == null || template.trim().isEmpty) {
      await _box.delete(_templateKey);
    } else {
      await _box.put(_templateKey, template.trim());
    }
    changes.value++;
  }

  /// Fills a URL template. Placeholders:
  ///   {code} GEN · {code_lower} gen · {book} Genesis · {book_} 1_Samuel
  ///   {order} 1 · {order2} 01 · {nt_order2} Matthew = 01 (0 for OT)
  ///   {chapter} 1 · {chapter2} 01 · {chapter3} 001
  static String? streamUrl(AudioBook book, int chapter) {
    final t = urlTemplate;
    if (t == null) return null;
    final ntOrder = book.isNewTestament ? book.order - 39 : 0;
    return t
        .replaceAll('{code}', book.code)
        .replaceAll('{code_lower}', book.code.toLowerCase())
        .replaceAll('{book_}', book.english.replaceAll(' ', '_'))
        .replaceAll('{book}', Uri.encodeComponent(book.english))
        .replaceAll('{order2}', book.order.toString().padLeft(2, '0'))
        .replaceAll('{nt_order2}', ntOrder.toString().padLeft(2, '0'))
        .replaceAll('{order}', book.order.toString())
        .replaceAll('{chapter3}', chapter.toString().padLeft(3, '0'))
        .replaceAll('{chapter2}', chapter.toString().padLeft(2, '0'))
        .replaceAll('{chapter}', chapter.toString());
  }

  static bool isAvailable(AudioBook book, int chapter) =>
      localPath(book, chapter) != null || urlTemplate != null;

  /// Chapters of [book] stored on this device, ascending.
  static List<int> localChapters(AudioBook book) => [
        for (var c = 1; c <= book.chapters; c++)
          if (localPath(book, c) != null) c,
      ];

  /// Bytes used on this device by [book]'s audio.
  static int bookBytes(AudioBook book) {
    var total = 0;
    for (final c in localChapters(book)) {
      total += File(localPath(book, c)!).lengthSync();
    }
    return total;
  }

  /// Where a chapter received from another device is stored.
  static Future<String> storagePathFor(AudioBook book, int chapter, {String ext = 'mp3'}) async {
    final dir = await _storageDir();
    await dir.create(recursive: true);
    return '${dir.path}${Platform.pathSeparator}${book.code}_${chapter.toString().padLeft(3, '0')}.$ext';
  }

  /// Registers an already-written file as [book] [chapter].
  static Future<void> registerLocal(AudioBook book, int chapter, String path, {bool notify = true}) async {
    await _box.put(_key(book.code, chapter), path);
    if (notify) changes.value++;
  }

  /// Removes [book] from this device. Files inside the app's own storage
  /// are deleted; files elsewhere (desktop folder imports) are only unlinked.
  static Future<void> removeBook(AudioBook book) async {
    final dir = (await _storageDir()).path;
    for (var c = 1; c <= book.chapters; c++) {
      final v = _box.get(_key(book.code, c));
      if (v is String) {
        if (v.startsWith(dir)) {
          final f = File(v);
          if (await f.exists()) await f.delete();
        }
        await _box.delete(_key(book.code, c));
      }
    }
    changes.value++;
  }

  static Future<void> clearLibrary() async {
    final keys = _box.keys.whereType<String>().where((k) => !k.startsWith('_')).toList();
    await _box.deleteAll(keys);
    final dir = await _storageDir();
    if (await dir.exists()) await dir.delete(recursive: true);
    changes.value++;
  }

  static ({String code, int chapter})? get lastPlayed {
    final v = _box.get(_lastKey);
    if (v is! String || !v.contains(':')) return null;
    final parts = v.split(':');
    final ch = int.tryParse(parts[1]);
    if (ch == null || bookByCode(parts[0]) == null) return null;
    return (code: parts[0], chapter: ch);
  }

  static Future<void> setLastPlayed(AudioBook book, int chapter) =>
      _box.put(_lastKey, _key(book.code, chapter));

  // ---------- Import ----------

  static Future<Directory> _storageDir() async {
    final docs = await getApplicationDocumentsDirectory();
    return Directory('${docs.path}${Platform.pathSeparator}amharic_audio');
  }

  /// Mobile file pickers hand back temporary copies, so files are copied
  /// into app storage there. On desktop the original paths are kept.
  static bool get _mustCopy => Platform.isAndroid || Platform.isIOS;

  /// Imports [paths]; returns (matched, unmatched file names).
  static Future<({int matched, List<String> unmatched})> importFiles(List<String> paths) async {
    var matched = 0;
    final unmatched = <String>[];
    final dir = await _storageDir();
    if (_mustCopy) await dir.create(recursive: true);

    for (final path in paths) {
      final ext = path.split('.').last.toLowerCase();
      if (ext == 'zip') {
        final r = await importZip(path);
        matched += r.matched;
        unmatched.addAll(r.unmatched);
        continue;
      }
      if (!audioExtensions.contains(ext)) continue;
      final m = matchFile(path);
      if (m == null) {
        unmatched.add(path.split(RegExp(r'[\\/]')).last);
        continue;
      }
      var stored = path;
      if (_mustCopy) {
        stored = '${dir.path}${Platform.pathSeparator}${m.book.code}_${m.chapter.toString().padLeft(3, '0')}.$ext';
        await File(path).copy(stored);
      }
      await _box.put(_key(m.book.code, m.chapter), stored);
      matched++;
    }
    changes.value++;
    return (matched: matched, unmatched: unmatched);
  }

  /// Extracts audio from a ZIP (e.g. WordProject's `17_43.zip`, which holds
  /// `43/1.mp3` …) into app storage.
  static Future<({int matched, List<String> unmatched})> importZip(String zipPath) async {
    var matched = 0;
    final unmatched = <String>[];
    final dir = await _storageDir();
    await dir.create(recursive: true);
    final zipName = zipPath.split(RegExp(r'[\\/]')).last.replaceAll(RegExp(r'\.zip$', caseSensitive: false), '');
    final input = InputFileStream(zipPath);
    try {
      final archive = ZipDecoder().decodeBuffer(input);
      for (final entry in archive.files) {
        if (!entry.isFile) continue;
        final ext = entry.name.split('.').last.toLowerCase();
        if (!audioExtensions.contains(ext)) continue;
        // Entries without a folder take the ZIP name as their folder.
        final name = entry.name.contains('/') ? entry.name : '$zipName/${entry.name}';
        final m = matchFile(name);
        if (m == null) {
          unmatched.add('$zipName: ${entry.name}');
          continue;
        }
        final dest = '${dir.path}${Platform.pathSeparator}${m.book.code}_${m.chapter.toString().padLeft(3, '0')}.$ext';
        final out = OutputFileStream(dest);
        entry.writeContent(out);
        await out.close();
        await _box.put(_key(m.book.code, m.chapter), dest);
        matched++;
      }
    } finally {
      await input.close();
    }
    changes.value++;
    return (matched: matched, unmatched: unmatched);
  }

  /// Imports every audio file (and ZIP) under [directory] (desktop).
  static Future<({int matched, List<String> unmatched})> importDirectory(String directory) async {
    final files = await Directory(directory)
        .list(recursive: true, followLinks: false)
        .where((e) => e is File)
        .map((e) => e.path)
        .toList();
    return importFiles(files);
  }

  // ---------- Filename matching ----------

  static final Map<String, AudioBook> _nameIndex = () {
    String norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[\s_\-\.]'), '');
    final map = <String, AudioBook>{};
    for (final b in books) {
      map[norm(b.code)] = b;
      map[norm(b.english)] = b;
      map[norm(b.amharic)] = b;
      // Amharic name without the ኦሪት/መጽሐፈ/ትንቢተ/የ…ወንጌል prefixes.
      final short = b.amharic
          .replaceAll(RegExp(r'^(ኦሪት|መጽሐፈ|ትንቢተ|ወደ)\s*'), '')
          .replaceAll(RegExp(r'\s*(ወንጌል|ሰዎች|መልእክት)$'), '');
      map[norm(short)] = b;
    }
    // Common alternates.
    map['psalm'] = bookByCode('PSA')!;
    map['songofsongs'] = bookByCode('SNG')!;
    map['canticles'] = bookByCode('SNG')!;
    map['revelations'] = bookByCode('REV')!;
    map['ezk'] = bookByCode('EZK')!;
    map['eze'] = bookByCode('EZK')!;
    map['jdg'] = bookByCode('JDG')!;
    map['jud'] = bookByCode('JUD')!;
    map['phil'] = bookByCode('PHP')!;
    map['mrk'] = bookByCode('MRK')!;
    map['mar'] = bookByCode('MRK')!;
    map['jhn'] = bookByCode('JHN')!;
    map['joh'] = bookByCode('JHN')!;
    map['firstsamuel'] = bookByCode('1SA')!;
    return map;
  }();

  /// Guesses book and chapter from a file path.
  ///
  /// Handles names like `Genesis_01.mp3`, `GEN001.mp3`, `ዘፍጥረት 3.mp3`,
  /// `01_Genesis_003.mp3`, FCBH-style `B04___03_John____AMHxxx.mp3`, and
  /// folder layouts like `Genesis/03.mp3` or `01/003.mp3`.
  static ({AudioBook book, int chapter})? matchFile(String path) {
    final segments = path.split(RegExp(r'[\\/]'));
    final file = segments.last.replaceAll(RegExp(r'\.[^.]+$'), '');
    final parent = segments.length > 1 ? segments[segments.length - 2] : '';

    final fromFile = _matchName(file);
    if (fromFile != null) return fromFile;

    // Book from parent folder, chapter from file. WordProject ZIP names look
    // like "17_43" (language 17 = Amharic, book 43).
    final wp = RegExp(r'^17_(\d{1,2})$').firstMatch(parent);
    final folderBook = wp != null
        ? _bookFromOrderToken(wp.group(1)!)
        : _findBookByName(parent) ?? _bookFromOrderToken(parent);
    final nums = _numbers(file);
    if (folderBook != null && nums.isNotEmpty) {
      final ch = nums.last;
      if (ch >= 1 && ch <= folderBook.book.chapters) return (book: folderBook.book, chapter: ch);
    }
    return null;
  }

  static ({AudioBook book, int chapter})? _matchName(String name) {
    // FCBH style: A01 / B01 = OT / NT book index, then chapter.
    final fcbh = RegExp(r'^([AB])(\d{2})_+(\d{1,3})', caseSensitive: false).firstMatch(name);
    if (fcbh != null) {
      final idx = int.parse(fcbh.group(2)!);
      final order = fcbh.group(1)!.toUpperCase() == 'A' ? idx : 39 + idx;
      final ch = int.parse(fcbh.group(3)!);
      if (order >= 1 && order <= 66 && ch >= 1 && ch <= books[order - 1].chapters) {
        return (book: books[order - 1], chapter: ch);
      }
    }

    final found = _findBookByName(name);
    if (found != null) {
      // Chapter = first number after the book name, else last number before it.
      final after = _numbers(name.substring(found.end));
      final before = _numbers(name.substring(0, found.start));
      final candidates = [...after, ...before.reversed];
      for (final ch in candidates) {
        if (ch >= 1 && ch <= found.book.chapters) return (book: found.book, chapter: ch);
      }
      if (found.book.chapters == 1) return (book: found.book, chapter: 1);
      return null;
    }

    // Pure numbers: "01_003" or "01003" = book order + chapter.
    final nums = _numbers(name);
    if (nums.length >= 2) {
      final order = nums[nums.length - 2];
      final ch = nums.last;
      if (order >= 1 && order <= 66 && ch >= 1 && ch <= books[order - 1].chapters) {
        return (book: books[order - 1], chapter: ch);
      }
    }
    final packed = RegExp(r'^(\d{2})(\d{3})$').firstMatch(name.trim());
    if (packed != null) {
      final order = int.parse(packed.group(1)!);
      final ch = int.parse(packed.group(2)!);
      if (order >= 1 && order <= 66 && ch >= 1 && ch <= books[order - 1].chapters) {
        return (book: books[order - 1], chapter: ch);
      }
    }
    return null;
  }

  static ({AudioBook book, int start, int end})? _bookFromOrderToken(String s) {
    final m = RegExp(r'^\s*(\d{1,2})\b').firstMatch(s);
    if (m == null) return null;
    final order = int.parse(m.group(1)!);
    if (order < 1 || order > 66) return null;
    return (book: books[order - 1], start: m.start, end: m.end);
  }

  /// Finds the longest book name occurring in [s]. A leading 1/2/3 joined
  /// to the name ("1John", "2_Kings", "1ኛ ሳሙኤል") is part of the match.
  static ({AudioBook book, int start, int end})? _findBookByName(String s) {
    final lower = s.toLowerCase();
    // Map each normalized char back to its index in the original string.
    final buf = StringBuffer();
    final idx = <int>[];
    for (var i = 0; i < lower.length; i++) {
      final ch = lower[i];
      if (RegExp(r'[\s_\-\.]').hasMatch(ch)) continue;
      buf.write(ch);
      idx.add(i);
    }
    final norm = buf.toString();
    ({AudioBook book, int start, int end})? best;
    var bestLen = 0;
    _nameIndex.forEach((key, book) {
      if (key.length < 3 || key.length <= bestLen) return;
      var from = 0;
      while (true) {
        final at = norm.indexOf(key, from);
        if (at < 0) break;
        final endNorm = at + key.length;
        // Reject codes glued inside longer words ("gen" in "agenda").
        final isCode = key.length == 3 && key == book.code.toLowerCase();
        final prevOk = at == 0 || !RegExp(r'[a-z]').hasMatch(norm[at - 1]);
        final nextOk = endNorm >= norm.length || !RegExp(r'[a-z]').hasMatch(norm[endNorm]);
        if (!isCode || (prevOk && nextOk)) {
          // A numbered book must have its number right before the name.
          final digit = RegExp(r'^[123]').firstMatch(book.code)?.group(0);
          if (digit != null && !key.startsWith(digit)) {
            if (at == 0 || norm[at - 1] != digit) {
              from = at + 1;
              continue;
            }
          }
          // Plain "John"/"Samuel" etc. must not be preceded by a 1/2/3.
          if (digit == null && at > 0 && RegExp(r'[123]').hasMatch(norm[at - 1]) &&
              _nameIndex.containsKey('${norm[at - 1]}$key')) {
            from = at + 1;
            continue;
          }
          bestLen = key.length;
          best = (book: book, start: idx[at], end: idx[endNorm - 1] + 1);
          break;
        }
        from = at + 1;
      }
    });
    return best;
  }

  static List<int> _numbers(String s) =>
      RegExp(r'\d+').allMatches(s).map((m) => int.parse(m.group(0)!)).toList();
}
