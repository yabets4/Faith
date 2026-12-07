// Imports WordProject Amharic audio ZIPs (17_1.zip … 17_66.zip) into the
// app's Amharic audio library, the same way "Import folder" does in the app.
//
// Close the app first (Hive keeps the box locked while it runs), then:
//   dart run tool/import_amharic_audio.dart <zip folder> [<documents folder>]
//
// The documents folder defaults to %USERPROFILE%\Documents on Windows, which is
// where the app's Hive boxes and the amharic_audio folder live.
import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:hive/hive.dart';

const codes = [
  'GEN', 'EXO', 'LEV', 'NUM', 'DEU', 'JOS', 'JDG', 'RUT', '1SA', '2SA', '1KI', '2KI', '1CH', '2CH', //
  'EZR', 'NEH', 'EST', 'JOB', 'PSA', 'PRO', 'ECC', 'SNG', 'ISA', 'JER', 'LAM', 'EZK', 'DAN', 'HOS', //
  'JOL', 'AMO', 'OBA', 'JON', 'MIC', 'NAM', 'HAB', 'ZEP', 'HAG', 'ZEC', 'MAL', 'MAT', 'MRK', 'LUK', //
  'JHN', 'ACT', 'ROM', '1CO', '2CO', 'GAL', 'EPH', 'PHP', 'COL', '1TH', '2TH', '1TI', '2TI', 'TIT', //
  'PHM', 'HEB', 'JAS', '1PE', '2PE', '1JN', '2JN', '3JN', 'JUD', 'REV',
];

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln('usage: dart run tool/import_amharic_audio.dart <zip folder> [<documents folder>]');
    exit(64);
  }
  final zipDir = Directory(args[0]);
  final docs = args.length > 1
      ? args[1]
      : '${Platform.environment['USERPROFILE'] ?? Platform.environment['HOME']}${Platform.pathSeparator}Documents';
  final sep = Platform.pathSeparator;
  final outDir = Directory('$docs${sep}amharic_audio')..createSync(recursive: true);

  Hive.init(docs);
  final box = await Hive.openBox('amharicAudio');

  var chapters = 0;
  final zips = zipDir.listSync().whereType<File>().where((f) => f.path.toLowerCase().endsWith('.zip')).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final zip in zips) {
    final name = zip.uri.pathSegments.last;
    final m = RegExp(r'^17_(\d{1,2})\.zip$', caseSensitive: false).firstMatch(name);
    if (m == null) {
      stdout.writeln('skip $name (not a WordProject Amharic ZIP)');
      continue;
    }
    final order = int.parse(m.group(1)!);
    if (order < 1 || order > 66) continue;
    final code = codes[order - 1];
    final input = InputFileStream(zip.path);
    var n = 0;
    try {
      final archive = ZipDecoder().decodeBuffer(input);
      for (final entry in archive.files) {
        if (!entry.isFile || !entry.name.toLowerCase().endsWith('.mp3')) continue;
        final ch = int.tryParse(entry.name.split('/').last.replaceAll(RegExp(r'\.mp3$', caseSensitive: false), ''));
        if (ch == null || ch < 1) continue;
        final dest = '${outDir.path}$sep${code}_${ch.toString().padLeft(3, '0')}.mp3';
        final out = OutputFileStream(dest);
        entry.writeContent(out);
        await out.close();
        await box.put('$code:$ch', dest);
        n++;
      }
    } finally {
      await input.close();
    }
    chapters += n;
    stdout.writeln('$code: $n chapters');
  }
  await box.close();
  stdout.writeln('Imported $chapters chapters into ${outDir.path}');
}
