import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/amharic_audio_service.dart';
import '../services/streak_service.dart';

/// App-wide Amharic audio player, so playback keeps going while the user
/// moves around the app.
class AmharicPlayer extends ChangeNotifier {
  AmharicPlayer._() {
    _player.onPlayerStateChanged.listen((s) {
      _state = s;
      notifyListeners();
    });
    _player.onDurationChanged.listen((d) {
      duration = d;
      notifyListeners();
    });
    _player.onPositionChanged.listen((p) {
      position = p;
      if (!_logged && duration.inMilliseconds > 0 && p.inMilliseconds > duration.inMilliseconds * 0.6) {
        _markListened();
      }
      notifyListeners();
    });
    _player.onPlayerComplete.listen((_) async {
      _markListened();
      if (autoAdvance) {
        final ok = await next();
        if (!ok) notifyListeners();
      }
    });
  }

  static final AmharicPlayer instance = AmharicPlayer._();

  final AudioPlayer _player = AudioPlayer();
  PlayerState _state = PlayerState.stopped;
  AudioBook? book;
  int chapter = 1;
  Duration duration = Duration.zero;
  Duration position = Duration.zero;
  double speed = 1.0;
  bool autoAdvance = true;
  bool loading = false;
  String? error;
  bool _logged = false;
  Timer? _sleepTimer;
  DateTime? sleepAt;

  bool get isPlaying => _state == PlayerState.playing;
  bool get hasTrack => book != null;

  void _markListened() {
    if (_logged || book == null) return;
    _logged = true;
    StreakService.log(HabitType.listen, ref: '${book!.english} $chapter');
  }

  Future<bool> play(AudioBook b, int ch) async {
    book = b;
    chapter = ch;
    position = Duration.zero;
    duration = Duration.zero;
    error = null;
    _logged = false;
    loading = true;
    notifyListeners();
    try {
      final local = AmharicAudioService.localPath(b, ch);
      final url = AmharicAudioService.streamUrl(b, ch);
      if (local != null) {
        await _player.play(DeviceFileSource(local));
      } else if (url != null) {
        await _player.play(UrlSource(url));
      } else {
        error = 'No audio for ${b.amharic} $ch. Import files or set a stream URL.';
        await _player.stop();
        return false;
      }
      await _player.setPlaybackRate(speed);
      await AmharicAudioService.setLastPlayed(b, ch);
      return true;
    } catch (e) {
      error = 'Could not play ${b.amharic} $ch: $e';
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> toggle() async {
    if (!hasTrack) return;
    if (isPlaying) {
      await _player.pause();
    } else if (_state == PlayerState.paused) {
      await _player.resume();
    } else {
      await play(book!, chapter);
    }
  }

  Future<void> seek(Duration d) => _player.seek(d);

  Future<void> skip(int seconds) async {
    var t = position + Duration(seconds: seconds);
    if (t < Duration.zero) t = Duration.zero;
    if (duration > Duration.zero && t > duration) t = duration;
    await _player.seek(t);
  }

  Future<void> setSpeed(double s) async {
    speed = s;
    await _player.setPlaybackRate(s);
    notifyListeners();
  }

  /// Moves to the next chapter that has audio. Returns false at the end.
  Future<bool> next() async {
    if (book == null) return false;
    var b = book!;
    var c = chapter;
    for (var guard = 0; guard < 1200; guard++) {
      if (c < b.chapters) {
        c++;
      } else {
        final i = AmharicAudioService.books.indexOf(b);
        if (i + 1 >= AmharicAudioService.books.length) return false;
        b = AmharicAudioService.books[i + 1];
        c = 1;
      }
      if (AmharicAudioService.isAvailable(b, c)) return play(b, c);
    }
    return false;
  }

  Future<bool> previous() async {
    if (book == null) return false;
    if (position > const Duration(seconds: 5)) {
      await seek(Duration.zero);
      return true;
    }
    var b = book!;
    var c = chapter;
    for (var guard = 0; guard < 1200; guard++) {
      if (c > 1) {
        c--;
      } else {
        final i = AmharicAudioService.books.indexOf(b);
        if (i == 0) return false;
        b = AmharicAudioService.books[i - 1];
        c = b.chapters;
      }
      if (AmharicAudioService.isAvailable(b, c)) return play(b, c);
    }
    return false;
  }

  void setSleepTimer(Duration? d) {
    _sleepTimer?.cancel();
    sleepAt = null;
    if (d != null) {
      sleepAt = DateTime.now().add(d);
      _sleepTimer = Timer(d, () async {
        await _player.pause();
        sleepAt = null;
        notifyListeners();
      });
    }
    notifyListeners();
  }
}

class ReadAmharicAudioUi extends StatefulWidget {
  const ReadAmharicAudioUi({super.key});

  @override
  State<ReadAmharicAudioUi> createState() => _ReadAmharicAudioUiState();
}

class _ReadAmharicAudioUiState extends State<ReadAmharicAudioUi> {
  final player = AmharicPlayer.instance;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('የአማርኛ የድምፅ መጽሐፍ ቅዱስ'),
          actions: [
            IconButton(
              icon: const Icon(Icons.library_music),
              tooltip: 'Audio sources',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AmharicAudioSourcesUi()),
              ),
            ),
          ],
          bottom: const TabBar(tabs: [Tab(text: 'ብሉይ ኪዳን (OT)'), Tab(text: 'አዲስ ኪዳን (NT)')]),
        ),
        body: ValueListenableBuilder<int>(
          valueListenable: AmharicAudioService.changes,
          builder: (context, _, __) {
            final empty = AmharicAudioService.totalLocalChapters == 0 &&
                AmharicAudioService.urlTemplate == null;
            return Column(
              children: [
                if (empty) _EmptyBanner(),
                Expanded(
                  child: TabBarView(
                    children: [
                      _BookList(books: AmharicAudioService.books.where((b) => !b.isNewTestament).toList()),
                      _BookList(books: AmharicAudioService.books.where((b) => b.isNewTestament).toList()),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        bottomNavigationBar: const AmharicPlayerBar(),
      ),
    );
  }
}

class _EmptyBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialBanner(
      leading: const Icon(Icons.info_outline),
      content: const Text(
          'No Amharic audio yet. Download the free Amharic audio Bible (WordProject) and import the ZIPs. No account or API key needed.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AmharicAudioSourcesUi()),
          ),
          child: const Text('Get audio'),
        ),
      ],
    );
  }
}

class _BookList extends StatelessWidget {
  final List<AudioBook> books;
  const _BookList({required this.books});

  @override
  Widget build(BuildContext context) {
    final hasStream = AmharicAudioService.urlTemplate != null;
    return ListView.builder(
      itemCount: books.length,
      itemBuilder: (context, i) {
        final b = books[i];
        final local = AmharicAudioService.localChapterCount(b);
        return ListTile(
          title: Text(b.amharic),
          subtitle: Text(b.english),
          trailing: Text(
            local > 0
                ? '$local/${b.chapters} offline'
                : hasStream
                    ? 'stream'
                    : '${b.chapters} ch.',
            style: Theme.of(context).textTheme.labelSmall,
          ),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => _ChapterGrid(book: b)),
          ),
        );
      },
    );
  }
}

class _ChapterGrid extends StatelessWidget {
  final AudioBook book;
  const _ChapterGrid({required this.book});

  @override
  Widget build(BuildContext context) {
    final player = AmharicPlayer.instance;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text('${book.amharic} · ${book.english}')),
      body: AnimatedBuilder(
        animation: player,
        builder: (context, _) => GridView.builder(
          padding: const EdgeInsets.all(12),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 64,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: book.chapters,
          itemBuilder: (context, i) {
            final ch = i + 1;
            final local = AmharicAudioService.localPath(book, ch) != null;
            final available = AmharicAudioService.isAvailable(book, ch);
            final current = player.book == book && player.chapter == ch;
            return Material(
              color: current
                  ? scheme.primary
                  : local
                      ? scheme.primaryContainer
                      : scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: available
                    ? () async {
                        final ok = await player.play(book, ch);
                        if (!ok && context.mounted && player.error != null) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(player.error!)));
                        }
                      }
                    : null,
                child: Center(
                  child: Text(
                    '$ch',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: current
                          ? scheme.onPrimary
                          : available
                              ? scheme.onSurface
                              : scheme.outline,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: const AmharicPlayerBar(),
    );
  }
}

/// Mini player shown at the bottom of the audio screens.
class AmharicPlayerBar extends StatelessWidget {
  const AmharicPlayerBar({super.key});

  static String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final p = AmharicPlayer.instance;
    return AnimatedBuilder(
      animation: p,
      builder: (context, _) {
        if (!p.hasTrack) {
          final last = AmharicAudioService.lastPlayed;
          final lastBook = last == null ? null : AmharicAudioService.bookByCode(last.code);
          if (lastBook == null) return const SizedBox.shrink();
          return SafeArea(
            child: ListTile(
              tileColor: Theme.of(context).colorScheme.surfaceContainer,
              leading: const Icon(Icons.history),
              title: Text('Continue ${lastBook.amharic} ${last!.chapter}'),
              trailing: const Icon(Icons.play_arrow),
              onTap: () => p.play(lastBook, last.chapter),
            ),
          );
        }
        final maxMs = p.duration.inMilliseconds.toDouble();
        final posMs = p.position.inMilliseconds.toDouble().clamp(0.0, maxMs > 0 ? maxMs : 0.0);
        return SafeArea(
          child: Material(
            color: Theme.of(context).colorScheme.surfaceContainer,
            elevation: 8,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${p.book!.amharic} ${p.chapter}',
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                            Text('${p.book!.english} ${p.chapter}'
                                '${p.sleepAt != null ? '  ·  sleep ${_fmt(p.sleepAt!.difference(DateTime.now()))}' : ''}',
                                style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      PopupMenuButton<double>(
                        tooltip: 'Speed',
                        initialValue: p.speed,
                        onSelected: p.setSpeed,
                        itemBuilder: (_) => [0.75, 1.0, 1.25, 1.5, 2.0]
                            .map((s) => PopupMenuItem(value: s, child: Text('${s}x')))
                            .toList(),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text('${p.speed}x'),
                        ),
                      ),
                      PopupMenuButton<int>(
                        tooltip: 'Sleep timer',
                        icon: Icon(p.sleepAt != null ? Icons.bedtime : Icons.bedtime_outlined),
                        onSelected: (m) => p.setSleepTimer(m == 0 ? null : Duration(minutes: m)),
                        itemBuilder: (_) => [
                          const PopupMenuItem(value: 0, child: Text('Off')),
                          for (final m in [10, 20, 30, 60])
                            PopupMenuItem(value: m, child: Text('$m minutes')),
                        ],
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text(_fmt(p.position), style: const TextStyle(fontSize: 11)),
                      Expanded(
                        child: Slider(
                          value: maxMs > 0 ? posMs : 0,
                          max: maxMs > 0 ? maxMs : 1,
                          onChanged: maxMs > 0 ? (v) => p.seek(Duration(milliseconds: v.round())) : null,
                        ),
                      ),
                      Text(_fmt(p.duration), style: const TextStyle(fontSize: 11)),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(icon: const Icon(Icons.skip_previous), onPressed: p.previous),
                      IconButton(icon: const Icon(Icons.replay_10), onPressed: () => p.skip(-10)),
                      p.loading
                          ? const SizedBox(
                              width: 48, height: 48, child: Padding(
                                padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2)))
                          : IconButton.filled(
                              iconSize: 32,
                              icon: Icon(p.isPlaying ? Icons.pause : Icons.play_arrow),
                              onPressed: p.toggle,
                            ),
                      IconButton(icon: const Icon(Icons.forward_10), onPressed: () => p.skip(10)),
                      IconButton(icon: const Icon(Icons.skip_next), onPressed: p.next),
                    ],
                  ),
                  if (p.error != null)
                    Text(p.error!,
                        style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class AmharicAudioSourcesUi extends StatefulWidget {
  const AmharicAudioSourcesUi({super.key});

  @override
  State<AmharicAudioSourcesUi> createState() => _AmharicAudioSourcesUiState();
}

class _AmharicAudioSourcesUiState extends State<AmharicAudioSourcesUi> {
  late final TextEditingController _url =
      TextEditingController(text: AmharicAudioService.urlTemplate ?? '');
  bool _busy = false;

  bool get _isDesktop => Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _run(Future<({int matched, List<String> unmatched})> Function() job) async {
    setState(() => _busy = true);
    try {
      final r = await job();
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: Text('Imported ${r.matched} chapter${r.matched == 1 ? '' : 's'}'),
          content: r.unmatched.isEmpty
              ? const Text('All files matched a book and chapter.')
              : SizedBox(
                  width: 360,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${r.unmatched.length} file(s) could not be matched. '
                          'Rename them like "Genesis 01.mp3" or "ዘፍጥረት 1.mp3".'),
                      const SizedBox(height: 8),
                      Flexible(
                        child: ListView(
                          shrinkWrap: true,
                          children: r.unmatched
                              .take(50)
                              .map((n) => Text(n, style: const TextStyle(fontSize: 12)))
                              .toList(),
                        ),
                      ),
                    ],
                  ),
                ),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Import failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickFiles() async {
    final res = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: [...AmharicAudioService.audioExtensions, 'zip'],
    );
    if (res == null) return;
    final paths = res.files.map((f) => f.path).whereType<String>().toList();
    await _run(() => AmharicAudioService.importFiles(paths));
  }

  Future<void> _pickFolder() async {
    final dir = await FilePicker.platform.getDirectoryPath();
    if (dir == null) return;
    await _run(() => AmharicAudioService.importDirectory(dir));
  }

  Future<void> _clear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Remove imported audio?'),
        content: Text(_isDesktop
            ? 'The library list is cleared. Your original files are not deleted.'
            : 'Audio copied into the app is deleted. Your original files are not touched.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Remove')),
        ],
      ),
    );
    if (ok == true) {
      await AmharicAudioService.clearLibrary();
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = AmharicAudioService.urlTemplate == null
        ? null
        : AmharicAudioService.streamUrl(AmharicAudioService.bookByCode('JHN')!, 3);
    return Scaffold(
      appBar: AppBar(title: const Text('Audio sources')),
      body: AbsorbPointer(
        absorbing: _busy,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_busy) const LinearProgressIndicator(),
            const _FreeAudioCard(),
            const SizedBox(height: 24),
            Text('Offline library', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('${AmharicAudioService.totalLocalChapters} of 1189 chapters imported'),
            const SizedBox(height: 8),
            const Text(
              'Import ZIPs from WordProject as they are, or any Amharic audio files you have. '
              'Files are matched by name, for example "Genesis_01.mp3", "GEN001.mp3", '
              '"01_003.mp3", "ዘፍጥረት 1.mp3", or a folder named after the book holding "01.mp3"…',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  icon: const Icon(Icons.audio_file),
                  label: const Text('Import files or ZIPs'),
                  onPressed: _pickFiles,
                ),
                if (_isDesktop)
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.folder_open),
                    label: const Text('Import folder'),
                    onPressed: _pickFolder,
                  ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Clear library'),
                  onPressed: AmharicAudioService.totalLocalChapters > 0 ? _clear : null,
                ),
              ],
            ),
            const Divider(height: 40),
            Text('Stream from a URL (optional)', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            const Text(
              'If your audio is hosted online, enter its address pattern. Chapters not in the '
              'offline library are streamed from here. No API key needed.\n\n'
              'Placeholders: {code} GEN · {code_lower} gen · {book} Genesis · {book_} 1_Samuel · '
              '{order} 1 · {order2} 01 · {nt_order2} (Matthew = 01) · '
              '{chapter} 1 · {chapter2} 01 · {chapter3} 001',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _url,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'URL template',
                hintText: 'https://example.org/amharic/{order2}/{chapter3}.mp3',
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                FilledButton(
                  onPressed: () async {
                    await AmharicAudioService.setUrlTemplate(_url.text);
                    if (mounted) setState(() {});
                  },
                  child: const Text('Save'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () async {
                    _url.clear();
                    await AmharicAudioService.setUrlTemplate(null);
                    if (mounted) setState(() {});
                  },
                  child: const Text('Remove'),
                ),
              ],
            ),
            if (preview != null) ...[
              const SizedBox(height: 8),
              Text('John 3 → $preview', style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

/// Points to the free WordProject Amharic audio Bible and explains the steps.
class _FreeAudioCard extends StatelessWidget {
  const _FreeAudioCard();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget step(int n, String text) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 10,
                backgroundColor: scheme.primary,
                child: Text('$n', style: TextStyle(fontSize: 11, color: scheme.onPrimary)),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(text)),
            ],
          ),
        );
    return Card(
      color: scheme.primaryContainer.withValues(alpha: 0.5),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.download_for_offline_rounded, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Free Amharic audio Bible',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text('All 66 books, read aloud in Amharic, from WordProject. One ZIP per book.'),
            step(1, 'Open the WordProject Amharic page and pick a book.'),
            step(2, 'Download the book ZIP (the download link on the book page).'),
            step(3, 'Come back here and tap "Import files or ZIPs". No need to unzip.'),
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.open_in_new),
              label: const Text('Open WordProject Amharic audio'),
              onPressed: () async {
                final ok = await launchUrl(
                  Uri.parse(AmharicAudioService.wordProjectAmharicUrl),
                  mode: LaunchMode.externalApplication,
                );
                if (!ok && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Could not open the browser.')),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
