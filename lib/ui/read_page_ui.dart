import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'read_settings_ui.dart';
import 'read_bookmarks_ui.dart';
import 'read_favorites_ui.dart';
import '../models/read_data_model.dart';
import '../services/bible_repository.dart';
import '../services/streak_service.dart';
import 'read_plans_ui.dart';
import 'read_amharic_audio_ui.dart';

/// Which text(s) the reader shows.
enum ReaderMode { english, amharic, parallel }

class ReadPageUi extends StatefulWidget {
  final String? initialBook;
  final int? initialChapter;
  final int? initialVerse;

  /// True when pushed as its own route (e.g. from a reading plan).
  final bool showBackButton;

  ReadPageUi({
    Key? key,
    this.initialBook,
    this.initialChapter,
    this.initialVerse,
    this.showBackButton = false,
  }) : super(key: key);

  @override
  _ReadPageUiState createState() => _ReadPageUiState();
}

class _ReadPageUiState extends State<ReadPageUi> {
  String selectedBook = 'Genesis';
  int selectedChapter = 1;
  List<Map<String, dynamic>> books = [];
  late Box userPrefsBox;
  String selectedFont = 'Roboto';
  double selectedFontSize = 18.0;
  bool _isAutoScrollingEnabled = false;
  bool _isFullScreen = false;
  String _autoScrollMode = 'Normal'; // 'Normal' or 'Continuous'
  ReaderMode _mode = ReaderMode.english;
  bool _versePerLine = true;
  bool _amharicAvailable = false;

  List<Verse> _english = const [];
  List<Verse> _amharic = const [];
  String? _amharicBookName;
  bool isLoading = true;
  String? _error;
  int? _selectedVerse;

  late ScrollController _scrollController;
  bool _isAutoScrolling = false;
  double _autoScrollSpeed = 0.5;
  Timer? _autoScrollTimer;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _init();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _autoScrollTimer?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    userPrefsBox = await Hive.openBox('userPreferences');
    final raw = await DefaultAssetBundle.of(context).loadString('lib/bible_data/book.chapters.json');
    books = (jsonDecode(raw) as List).map((e) => Map<String, dynamic>.from(e)).toList();
    _amharicAvailable = await BibleRepository.isAvailable(Translation.amharic1962);

    selectedBook = widget.initialBook ?? userPrefsBox.get('lastSelectedBook') ?? 'Genesis';
    selectedChapter = widget.initialChapter ?? userPrefsBox.get('lastSelectedChapter') ?? 1;
    selectedFont = userPrefsBox.get('selectedFont') ?? 'Roboto';
    selectedFontSize = (userPrefsBox.get('selectedFontSize') as num?)?.toDouble() ?? 18.0;
    _isAutoScrollingEnabled = userPrefsBox.get('isAutoScrollingEnabled') ?? false;
    _autoScrollMode = userPrefsBox.get('autoScrollMode') ?? 'Normal';
    _versePerLine = userPrefsBox.get('readVersePerLine') ?? true;
    final savedMode = userPrefsBox.get('readMode') as String?;
    _mode = ReaderMode.values.firstWhere((m) => m.name == savedMode, orElse: () => ReaderMode.english);
    if (!_amharicAvailable) _mode = ReaderMode.english;

    if (!books.any((b) => b['book'] == selectedBook)) {
      selectedBook = 'Genesis';
      selectedChapter = 1;
    }
    if (selectedChapter > _chapterCount(selectedBook)) selectedChapter = 1;
    await loadChapter();
  }

  int _chapterCount(String book) =>
      (books.firstWhere((b) => b['book'] == book, orElse: () => {'chapters': 1})['chapters'] as int);

  Future<void> _saveSelection() async {
    // A chapter opened from a reading plan should not move the main reader.
    if (widget.showBackButton) return;
    await userPrefsBox.put('lastSelectedBook', selectedBook);
    await userPrefsBox.put('lastSelectedChapter', selectedChapter);
  }

  Future<void> _savePrefs() async {
    await userPrefsBox.put('selectedFont', selectedFont);
    await userPrefsBox.put('selectedFontSize', selectedFontSize);
    await userPrefsBox.put('isAutoScrollingEnabled', _isAutoScrollingEnabled);
    await userPrefsBox.put('autoScrollMode', _autoScrollMode);
    await userPrefsBox.put('readVersePerLine', _versePerLine);
    await userPrefsBox.put('readMode', _mode.name);
  }

  Future<void> loadChapter() async {
    setState(() {
      isLoading = true;
      _error = null;
      _selectedVerse = null;
    });
    try {
      final needEn = _mode != ReaderMode.amharic;
      final needAm = _mode != ReaderMode.english;
      final results = await Future.wait([
        needEn ? BibleRepository.chapter(Translation.kjv, selectedBook, selectedChapter) : Future.value(<Verse>[]),
        needAm
            ? BibleRepository.chapter(Translation.amharic1962, selectedBook, selectedChapter)
            : Future.value(<Verse>[]),
      ]);
      _english = results[0];
      _amharic = results[1];
      _amharicBookName =
          needAm ? await BibleRepository.bookName(Translation.amharic1962, selectedBook) : null;
      if (_english.isEmpty && _amharic.isEmpty) _error = 'Chapter not found.';
      StreakService.log(HabitType.read, ref: '$selectedBook $selectedChapter');
    } catch (e) {
      _error = 'Error loading chapter: $e';
    }
    if (!mounted) return;
    setState(() => isLoading = false);
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  Future<void> _goTo(String book, int chapter) async {
    selectedBook = book;
    selectedChapter = chapter;
    await _saveSelection();
    await loadChapter();
  }

  /// Next chapter, crossing into the next book. Returns false at Revelation 22.
  Future<bool> _loadNextContent() async {
    if (selectedChapter < _chapterCount(selectedBook)) {
      await _goTo(selectedBook, selectedChapter + 1);
      return true;
    }
    final i = books.indexWhere((b) => b['book'] == selectedBook);
    if (i < books.length - 1) {
      await _goTo(books[i + 1]['book'], 1);
      return true;
    }
    return false;
  }

  Future<void> _previous() async {
    if (selectedChapter > 1) {
      await _goTo(selectedBook, selectedChapter - 1);
      return;
    }
    final i = books.indexWhere((b) => b['book'] == selectedBook);
    if (i > 0) await _goTo(books[i - 1]['book'], _chapterCount(books[i - 1]['book']));
  }

  bool get _isFirst => selectedBook == books.first['book'] && selectedChapter == 1;
  bool get _isLast => selectedBook == books.last['book'] && selectedChapter == _chapterCount(selectedBook);

  // ---------- Auto scroll ----------

  void _startAutoScroll() {
    if (_isAutoScrolling || !_isAutoScrollingEnabled) return;
    setState(() => _isAutoScrolling = true);
    _autoScrollTimer?.cancel();
    _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) async {
      if (!_scrollController.hasClients || !_isAutoScrolling) {
        _stopAutoScroll();
        return;
      }
      final max = _scrollController.position.maxScrollExtent;
      final cur = _scrollController.position.pixels;
      if (cur >= max - 10) {
        if (_autoScrollMode == 'Continuous') {
          final more = await _loadNextContent();
          if (!more) {
            _stopAutoScroll();
            if (mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('Reached the end of the Bible.')));
            }
          }
        } else {
          _stopAutoScroll();
        }
      } else {
        _scrollController.animateTo(cur + _autoScrollSpeed,
            duration: const Duration(milliseconds: 50), curve: Curves.linear);
      }
    });
  }

  void _stopAutoScroll() {
    if (!_isAutoScrolling) return;
    _autoScrollTimer?.cancel();
    setState(() => _isAutoScrolling = false);
  }

  void _toggleFullScreen() {
    setState(() {
      _isFullScreen = !_isFullScreen;
      if (_isFullScreen && _isAutoScrollingEnabled) {
        _startAutoScroll();
      } else {
        _stopAutoScroll();
      }
    });
  }

  // ---------- Verse actions ----------

  void _showVerseOptions(int verse) {
    final en = _english.where((v) => v.number == verse).map((v) => v.text).firstOrNull;
    final am = _amharic.where((v) => v.number == verse).map((v) => v.text).firstOrNull;
    final text = en ?? am ?? '';
    final data = VerseData(book: selectedBook, chapter: selectedChapter, verse: verse, text: text);
    setState(() => _selectedVerse = verse);
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('$selectedBook $selectedChapter:$verse',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            ListTile(
              leading: const Icon(Icons.bookmark_add_outlined),
              title: const Text('Add to Bookmarks'),
              onTap: () {
                Navigator.pop(context);
                _addVerseToBookmarks(data);
              },
            ),
            ListTile(
              leading: const Icon(Icons.favorite_border),
              title: const Text('Add to Favorites'),
              onTap: () {
                Navigator.pop(context);
                _addVerseToFavorites(data);
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_rounded),
              title: const Text('Copy verse'),
              onTap: () {
                Navigator.pop(context);
                final parts = [if (en != null) en, if (am != null && _mode != ReaderMode.english) am];
                Clipboard.setData(
                    ClipboardData(text: '${parts.join('\n')}\n— $selectedBook $selectedChapter:$verse'));
                ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(content: Text('Copied')));
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ).whenComplete(() {
      if (mounted) setState(() => _selectedVerse = null);
    });
  }

  Future<void> _addVerseToBookmarks(VerseData verseData) async {
    final box = await Hive.openBox<Bookmark>('bookmarks');
    final exists = box.values.any((b) =>
        b.verseData.book == verseData.book &&
        b.verseData.chapter == verseData.chapter &&
        b.verseData.verse == verseData.verse);
    if (!exists) {
      await box.add(Bookmark(verseData: verseData, timestamp: DateTime.now()));
      await userPrefsBox.put('lastBookmark', '${verseData.book} ${verseData.chapter}:${verseData.verse}');
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(exists ? 'Verse is already in Bookmarks.' : 'Verse added to Bookmarks!')),
    );
  }

  Future<void> _addVerseToFavorites(VerseData verseData) async {
    final box = await Hive.openBox<Favorite>('favorites');
    final exists = box.values.any((f) =>
        f.verseData.book == verseData.book &&
        f.verseData.chapter == verseData.chapter &&
        f.verseData.verse == verseData.verse);
    if (!exists) {
      await box.add(Favorite(verseData: verseData, timestamp: DateTime.now()));
      await userPrefsBox.put('lastFavorite', '${verseData.book} ${verseData.chapter}:${verseData.verse}');
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(exists ? 'Verse is already in Favorites.' : 'Verse added to Favorites!')),
    );
  }

  // ---------- Pickers & settings ----------

  Future<void> _openPassagePicker() async {
    final result = await showModalBottomSheet<(String, int)>(
      context: context,
      isScrollControlled: true,
      builder: (context) => PassagePicker(books: books, currentBook: selectedBook),
    );
    if (result != null) await _goTo(result.$1, result.$2);
  }

  void _openTextSheet() {
    showModalBottomSheet(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) {
          void update(VoidCallback f) {
            setState(f);
            setSheet(() {});
            _savePrefs();
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Text', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text('A', style: TextStyle(fontSize: 14)),
                      Expanded(
                        child: Slider(
                          value: selectedFontSize.clamp(12, 32),
                          min: 12,
                          max: 32,
                          divisions: 20,
                          label: selectedFontSize.round().toString(),
                          onChanged: (v) => update(() => selectedFontSize = v),
                        ),
                      ),
                      const Text('A', style: TextStyle(fontSize: 26)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Layout', style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 8),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, icon: Icon(Icons.format_list_numbered), label: Text('Verse by verse')),
                      ButtonSegment(value: false, icon: Icon(Icons.notes), label: Text('Paragraph')),
                    ],
                    selected: {_versePerLine},
                    onSelectionChanged: (s) => update(() => _versePerLine = s.first),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _setMode(ReaderMode m) {
    setState(() => _mode = m);
    _savePrefs();
    loadChapter();
  }

  void _openSettingsPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ReadSettingsUi(
          onFontChanged: (font, size) {
            setState(() {
              selectedFont = font;
              selectedFontSize = size;
            });
            _savePrefs();
          },
          initialFont: selectedFont,
          initialFontSize: selectedFontSize,
          onAutoScrollChanged: (isEnabled) {
            setState(() {
              _isAutoScrollingEnabled = isEnabled;
              if (!isEnabled) {
                _stopAutoScroll();
              } else if (_isFullScreen) {
                _startAutoScroll();
              }
            });
            _savePrefs();
          },
          initialAutoScrollState: _isAutoScrollingEnabled,
          onAutoScrollModeChanged: (mode) {
            setState(() => _autoScrollMode = mode);
            _savePrefs();
          },
          initialAutoScrollMode: _autoScrollMode,
        ),
      ),
    );
  }

  // ---------- Build ----------

  TextStyle _textStyle(BuildContext context, {bool amharic = false, bool muted = false}) {
    final scheme = Theme.of(context).colorScheme;
    return TextStyle(
      fontSize: amharic ? selectedFontSize * 1.02 : selectedFontSize,
      // Amharic uses system Ethiopic fonts (Ebrima/Nyala on Windows, Noto on Android).
      fontFamily: amharic ? null : selectedFont,
      fontFamilyFallback: const ['Ebrima', 'Nyala', 'Noto Sans Ethiopic', 'Abyssinica SIL'],
      height: amharic ? 1.85 : 1.7,
      color: muted ? scheme.onSurfaceVariant : scheme.onSurface,
    );
  }

  TextSpan _num(BuildContext context, int n) => TextSpan(
        text: '$n ',
        style: TextStyle(
          fontSize: selectedFontSize * 0.62,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.primary,
          fontFeatures: const [FontFeature.superscripts()],
        ),
      );

  Widget _chapterHeader(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final title = _mode == ReaderMode.amharic && _amharicBookName != null ? _amharicBookName! : selectedBook;
    final subtitle = _mode == ReaderMode.parallel && _amharicBookName != null ? _amharicBookName : null;
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 28),
      child: Column(
        children: [
          Text(
            title.toUpperCase(),
            textAlign: TextAlign.center,
            style: TextStyle(
              letterSpacing: 3,
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: scheme.primary,
              fontFamilyFallback: const ['Ebrima', 'Nyala', 'Noto Sans Ethiopic'],
            ),
          ),
          if (subtitle != null)
            Text(subtitle,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontFamilyFallback: const ['Ebrima', 'Nyala', 'Noto Sans Ethiopic'],
                )),
          const SizedBox(height: 4),
          Text(
            '$selectedChapter',
            style: TextStyle(fontSize: 56, fontWeight: FontWeight.w300, color: scheme.onSurface, height: 1.1),
          ),
          const SizedBox(height: 8),
          Container(width: 40, height: 3, decoration: BoxDecoration(color: scheme.tertiary, borderRadius: BorderRadius.circular(2))),
        ],
      ),
    );
  }

  Widget _verseBlock(BuildContext context, Verse v, {Verse? second}) {
    final scheme = Theme.of(context).colorScheme;
    final selected = _selectedVerse == v.number;
    final amharicOnly = _mode == ReaderMode.amharic;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => _showVerseOptions(v.number),
      child: Container(
        decoration: BoxDecoration(
          color: selected ? scheme.primary.withValues(alpha: 0.08) : null,
          borderRadius: BorderRadius.circular(10),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(children: [
                _num(context, v.number),
                TextSpan(text: v.text, style: _textStyle(context, amharic: amharicOnly)),
              ]),
            ),
            if (second != null)
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 2),
                child: Container(
                  padding: const EdgeInsets.only(left: 10),
                  decoration: BoxDecoration(
                    border: Border(left: BorderSide(color: scheme.tertiary.withValues(alpha: 0.6), width: 2)),
                  ),
                  child: Text(second.text, style: _textStyle(context, amharic: true, muted: true)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _paragraph(BuildContext context, List<Verse> verses, {bool amharic = false}) {
    return Text.rich(
      TextSpan(children: [
        for (final v in verses) ...[
          _num(context, v.number),
          TextSpan(
            text: '${v.text} ',
            style: _textStyle(context, amharic: amharic).copyWith(
              backgroundColor: _selectedVerse == v.number
                  ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.12)
                  : null,
            ),
            recognizer: null,
          ),
        ],
      ]),
    );
  }

  Widget _body(BuildContext context) {
    if (isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return Center(child: Text(_error!));

    final primary = _mode == ReaderMode.amharic ? _amharic : _english;
    final amByNumber = {for (final v in _amharic) v.number: v};
    final parallel = _mode == ReaderMode.parallel;

    final content = <Widget>[_chapterHeader(context)];
    if (_versePerLine || parallel) {
      for (final v in primary) {
        content.add(_verseBlock(context, v, second: parallel ? amByNumber[v.number] : null));
      }
    } else {
      content.add(GestureDetector(
        onLongPress: () {},
        child: _paragraph(context, primary, amharic: _mode == ReaderMode.amharic),
      ));
      content.add(Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text('Tip: switch to "Verse by verse" (Aa) to bookmark or copy a verse.',
            style: Theme.of(context).textTheme.bodySmall),
      ));
    }
    if (_mode != ReaderMode.english && _amharic.isNotEmpty) {
      content.add(Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Text('Amharic text: 1954 E.C. (1962) Bible, via wordproject.org',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Theme.of(context).colorScheme.outline)),
      ));
    }
    content.add(_chapterNav(context));

    return Scrollbar(
      controller: _scrollController,
      child: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: content),
          ),
        ),
      ),
    );
  }

  Widget _chapterNav(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 32),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _isFirst ? null : _previous,
              icon: const Icon(Icons.chevron_left),
              label: const Text('Previous'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              onPressed: _isLast ? null : () => _loadNextContent(),
              icon: const Icon(Icons.chevron_right),
              label: const Text('Next chapter'),
              iconAlignment: IconAlignment.end,
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeSelector() {
    if (!_amharicAvailable) return const SizedBox.shrink();
    return PopupMenuButton<ReaderMode>(
      tooltip: 'Translation',
      initialValue: _mode,
      onSelected: _setMode,
      itemBuilder: (_) => const [
        PopupMenuItem(value: ReaderMode.english, child: Text('English (KJV)')),
        PopupMenuItem(value: ReaderMode.amharic, child: Text('አማርኛ (1954)')),
        PopupMenuItem(value: ReaderMode.parallel, child: Text('Both: KJV + አማርኛ')),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              switch (_mode) {
                ReaderMode.english => 'KJV',
                ReaderMode.amharic => 'አማርኛ',
                ReaderMode.parallel => 'KJV + አማ',
              },
              style: const TextStyle(fontWeight: FontWeight.w700, fontFamilyFallback: ['Ebrima', 'Nyala', 'Noto Sans Ethiopic']),
            ),
            const Icon(Icons.arrow_drop_down, size: 18),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (books.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: _isFullScreen
          ? null
          : AppBar(
              leading: widget.showBackButton ? const BackButton() : null,
              automaticallyImplyLeading: widget.showBackButton,
              titleSpacing: widget.showBackButton ? 0 : 16,
              title: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _openPassagePicker,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text('$selectedBook $selectedChapter', overflow: TextOverflow.ellipsis),
                      ),
                      const Icon(Icons.expand_more),
                    ],
                  ),
                ),
              ),
              actions: [
                _modeSelector(),
                IconButton(icon: const Icon(Icons.text_fields_rounded), tooltip: 'Text size & layout', onPressed: _openTextSheet),
                IconButton(icon: const Icon(Icons.fullscreen), tooltip: 'Focus mode', onPressed: _toggleFullScreen),
                Builder(
                  builder: (context) => IconButton(
                    icon: const Icon(Icons.menu_rounded),
                    onPressed: () => Scaffold.of(context).openEndDrawer(),
                  ),
                ),
              ],
            ),
      endDrawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
                child: Text('Read', style: Theme.of(context).textTheme.titleLarge),
              ),
              _drawerItem(Icons.event_note_rounded, 'Reading Plans', const ReadPlansUi()),
              _drawerItem(Icons.headphones_rounded, 'Amharic Audio Bible', const ReadAmharicAudioUi()),
              _drawerItem(Icons.bookmark_rounded, 'Bookmarks', const ReadBookmarksUi()),
              _drawerItem(Icons.favorite_rounded, 'Favorites', const ReadFavoritesUi()),
              const Divider(height: 24),
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: const Text('Reader settings'),
                onTap: () {
                  Navigator.pop(context);
                  _openSettingsPage();
                },
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            _body(context),
            if (_isFullScreen)
              Positioned(
                bottom: 16,
                left: 0,
                right: 0,
                child: Center(
                  child: Material(
                    elevation: 4,
                    color: scheme.surfaceContainerHigh,
                    shape: const StadiumBorder(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.fullscreen_exit),
                            tooltip: 'Exit focus mode',
                            onPressed: _toggleFullScreen,
                          ),
                          if (_isAutoScrollingEnabled) ...[
                            IconButton(
                              icon: const Icon(Icons.remove),
                              tooltip: 'Slower',
                              onPressed: () => setState(() => _autoScrollSpeed = (_autoScrollSpeed - 0.1).clamp(0.1, 5.0)),
                            ),
                            IconButton.filled(
                              icon: Icon(_isAutoScrolling ? Icons.pause : Icons.play_arrow),
                              onPressed: _isAutoScrolling ? _stopAutoScroll : _startAutoScroll,
                            ),
                            IconButton(
                              icon: const Icon(Icons.add),
                              tooltip: 'Faster',
                              onPressed: () => setState(() => _autoScrollSpeed = (_autoScrollSpeed + 0.1).clamp(0.1, 5.0)),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem(IconData icon, String title, Widget page) => ListTile(
        leading: Icon(icon),
        title: Text(title),
        onTap: () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (_) => page));
        },
      );
}

/// Bottom sheet: pick a book (OT/NT tabs), then a chapter.
class PassagePicker extends StatefulWidget {
  final List<Map<String, dynamic>> books;
  final String currentBook;
  const PassagePicker({required this.books, required this.currentBook});

  @override
  State<PassagePicker> createState() => PassagePickerState();
}

class PassagePickerState extends State<PassagePicker> {
  String? _book;
  String _filter = '';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final height = MediaQuery.sizeOf(context).height * 0.8;
    if (_book != null) {
      final count = widget.books.firstWhere((b) => b['book'] == _book)['chapters'] as int;
      return SizedBox(
        height: height,
        child: Column(
          children: [
            ListTile(
              leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => setState(() => _book = null)),
              title: Text(_book!, style: Theme.of(context).textTheme.titleLarge),
              subtitle: const Text('Choose a chapter'),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 64,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: count,
                itemBuilder: (context, i) => Material(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.pop(context, (_book!, i + 1)),
                    child: Center(child: Text('${i + 1}', style: const TextStyle(fontWeight: FontWeight.w600))),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final ot = widget.books.sublist(0, 39);
    final nt = widget.books.sublist(39);
    Widget list(List<Map<String, dynamic>> items) {
      final f = items.where((b) => (b['book'] as String).toLowerCase().contains(_filter)).toList();
      return ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: f.length,
        itemBuilder: (context, i) {
          final b = f[i];
          final current = b['book'] == widget.currentBook;
          return ListTile(
            selected: current,
            selectedTileColor: scheme.primary.withValues(alpha: 0.08),
            title: Text(b['book'], style: TextStyle(fontWeight: current ? FontWeight.w700 : FontWeight.w500)),
            trailing: Text('${b['chapters']} ch', style: Theme.of(context).textTheme.labelSmall),
            onTap: () => setState(() => _book = b['book']),
          );
        },
      );
    }

    return SizedBox(
      height: height,
      child: DefaultTabController(
        length: 2,
        initialIndex: nt.any((b) => b['book'] == widget.currentBook) ? 1 : 0,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                autofocus: false,
                decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Find a book'),
                onChanged: (v) => setState(() => _filter = v.trim().toLowerCase()),
              ),
            ),
            const TabBar(tabs: [Tab(text: 'Old Testament'), Tab(text: 'New Testament')]),
            Expanded(child: TabBarView(children: [list(ot), list(nt)])),
          ],
        ),
      ),
    );
  }
}
