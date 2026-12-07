import 'dart:convert';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'study_search_ui.dart';
import 'study_settings_ui.dart';
import 'study_dictionary_ui.dart';
import 'study_notes_ui.dart';
import 'study_guide_ui.dart';
import 'read_page_ui.dart' show PassagePicker;
import 'package:flutter_quill/flutter_quill.dart' as quill; // Added for Quill notes

class StudyPageUi extends StatefulWidget {
  final String? initialBook;
  final int? initialChapter;

  StudyPageUi({Key? key, this.initialBook, this.initialChapter}) : super(key: key);

  @override
  _StudyPageUiState createState() => _StudyPageUiState();
}

class _StudyPageUiState extends State<StudyPageUi> {
  String? selectedBook;
  int? selectedChapter;
  List<dynamic> books = [];
  List<dynamic> bibleData = [];
  Map<String, dynamic> hebrewDictionary = {};
  Map<String, dynamic> greekDictionary = {};
  List<Map<String, dynamic>> verses = [];
  bool isLoading = true;
  late Box<dynamic> userPrefsBox;
  String selectedFont = 'Arial';
  double selectedFontSize = 16.0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _loadSavedSelection();
  }

  Future<void> _loadSavedSelection() async {
    userPrefsBox = await Hive.openBox('userPreferences'); // Changed from 'userPrefs'
    setState(() {
      selectedBook = widget.initialBook ??
          userPrefsBox.get('lastSelectedStudyBook') ??
          "Genesis";
      selectedChapter = widget.initialChapter ??
          userPrefsBox.get('lastSelectedStudyChapter') ??
          1;
      selectedFont = userPrefsBox.get('selectedStudyFont') ?? 'Arial';
      selectedFontSize = userPrefsBox.get('selectedStudyFontSize') ?? 16.0;
    });
    await loadData();
  }

  Future<void> _saveSelection() async {
    if (selectedBook != null) {
      await userPrefsBox.put('lastSelectedStudyBook', selectedBook!);
      //print('[_saveSelection] lastSelectedStudyBook saved: $selectedBook'); // Debug print
    }
    if (selectedChapter != null) {
      await userPrefsBox.put('lastSelectedStudyChapter', selectedChapter);
      //print('[_saveSelection] lastSelectedStudyChapter saved: $selectedChapter'); // Debug print
    }
    await userPrefsBox.put('selectedStudyFont', selectedFont);
    await userPrefsBox.put('selectedStudyFontSize', selectedFontSize);
  }

  Future<void> loadData() async {
    setState(() => isLoading = true);
    try {
      String bookChapterData = await DefaultAssetBundle.of(context)
          .loadString('lib/bible_data/book.chapters.json');
      books = jsonDecode(bookChapterData);

      String kjvData = await DefaultAssetBundle.of(context)
          .loadString('lib/bible_data/kjv-strongs-numbers.json');
      bibleData = jsonDecode(kjvData);

      String hebrewDictData = await DefaultAssetBundle.of(context)
          .loadString('lib/bible_data/strongs-hebrew-dictionary.json');
      hebrewDictionary = jsonDecode(hebrewDictData);

      String greekDictData = await DefaultAssetBundle.of(context)
          .loadString('lib/bible_data/strongs-greek-dictionary.json');
      greekDictionary = jsonDecode(greekDictData);

      if (books.isNotEmpty) {
        bool isValidBook = books.any((book) => book['book'] == selectedBook);
        if (!isValidBook) {
          selectedBook = "Genesis";
          selectedChapter = 1;
          await _saveSelection();
        } else {
          int maxChapters = books
              .firstWhere((book) => book['book'] == selectedBook)['chapters'];
          if (selectedChapter! > maxChapters) {
            selectedChapter = 1;
            await _saveSelection();
          }
        }
        await loadChapter();
      } else {
        setState(() {
          verses = [
            {'verse': 0, 'text': "No books available."}
          ];
        });
      }
    } catch (e) {
      setState(() {
        verses = [
          {'verse': 0, 'text': "Error loading data: $e"}
        ];
      });
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> loadChapter() async {
    if (selectedBook == null || selectedChapter == null) {
      setState(() {
        verses = [
          {'verse': 0, 'text': "Please select a book and chapter."}
        ];
      });
      return;
    }

    setState(() => isLoading = true);
    try {
      String bookName = selectedBook!;
      int chapterNumber = selectedChapter!;

      verses = bibleData
          .where((verse) =>
              verse['book_name'] == bookName && verse['chapter'] == chapterNumber)
          .map<Map<String, dynamic>>((verse) => ({
        'verse': verse['verse'],
        'text': verse['text'],
      })).toList();

      if (verses.isEmpty) {
        verses = [
          {'verse': 0, 'text': "No verses found for $bookName $chapterNumber."}
        ];
      }
    } catch (e) {
      setState(() {
        verses = [
          {'verse': 0, 'text': "Error loading chapter: $e"}
        ];
      });
    } finally {
      setState(() => isLoading = false);
    }
  }

  List<Map<String, dynamic>> _parseVerseText(String text, String? bookName) {
    final List<Map<String, dynamic>> parsed = [];
    final RegExp segmentPattern = RegExp(r'([^{}]+)((?:\{[^{}]+\})*)');
    final RegExp validStrongsPattern = RegExp(r'\{[HG]\d+\}');
    final RegExp onlyPunctuationPattern = RegExp(r'^[.,;:!?]+$');

    int lastIndex = 0;

    for (final match in segmentPattern.allMatches(text)) {
      if (match.start > lastIndex) {
        String intermediateText = text.substring(lastIndex, match.start).trim();
        if (intermediateText.isNotEmpty) {
          final words = intermediateText.split(RegExp(r'\s+'));
          for (final word in words) {
            if (word.isNotEmpty) {
              parsed.add({
                'word': word,
                'strongs': [],
                'isPunctuation': onlyPunctuationPattern.hasMatch(word),
              });
            }
          }
        }
      }

      String wordPart = match.group(1)!.trim();
      String curlyBlocks = match.group(2) ?? '';

      List<String> strongs = [];
      final firstValidStrongsMatch = validStrongsPattern.firstMatch(curlyBlocks);
      if (firstValidStrongsMatch != null) {
        strongs.add(
            firstValidStrongsMatch.group(0)!.replaceAll(RegExp(r'[\{\}]'), ''));
      }

      if (wordPart.isEmpty) {
        lastIndex = match.end;
        continue;
      }

      final wordsAndPunctuation = wordPart.split(RegExp(r'\s+'));
      for (int i = 0; i < wordsAndPunctuation.length; i++) {
        String currentSegment = wordsAndPunctuation[i];
        if (currentSegment.isEmpty) continue;

        parsed.add({
          'word': currentSegment,
          'strongs': (i == wordsAndPunctuation.length - 1) ? strongs : [],
          'isPunctuation': onlyPunctuationPattern.hasMatch(currentSegment),
        });
      }
      lastIndex = match.end;
    }

    if (lastIndex < text.length) {
      String remainingText = text.substring(lastIndex).trim();
      if (remainingText.isNotEmpty) {
        final remainingWords = remainingText.split(RegExp(r'\s+'));
        for (final word in remainingWords) {
          if (word.isNotEmpty) {
            parsed.add({
              'word': word,
              'strongs': [],
              'isPunctuation': onlyPunctuationPattern.hasMatch(word),
            });
          }
        }
      }
    }

    return parsed;
  }

  void _openSettingsPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudySettingsPageUi(
          onFontChanged: (font, size) {
            setState(() {
              selectedFont = font;
              selectedFontSize = size;
              _saveSelection();
            });
          },
          initialFont: selectedFont,
          initialFontSize: selectedFontSize,
        ),
      ),
    ).then((_) => _scaffoldKey.currentState?.closeEndDrawer());
  }

  void _openSearchPage() {
    showSearch(
      context: context,
      delegate: BibleSearchDelegate(
        bibleData: bibleData,
      ),
    ).then((_) => _scaffoldKey.currentState?.closeEndDrawer());
  }

  void _openNotesPage() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const StudyNotesPageUi(),
      ),
    );
    _scaffoldKey.currentState?.closeEndDrawer();

    if (result != null && result is String) {
      // Parse the verse reference (e.g., "Genesis 1:1")
      final parts = result.split(' ');
      if (parts.length >= 2) {
        final book = parts.sublist(0, parts.length - 1).join(' ');
        final chapterVerse = parts.last.split(':');
        if (chapterVerse.length == 2) {
          final chapter = int.tryParse(chapterVerse[0]);
          if (chapter != null) {
            setState(() {
              selectedBook = book;
              selectedChapter = chapter;
            });
            await loadChapter();
            await _saveSelection();
          }
        }
      }
    }
  }

  void _openDictionaryPage(strongsNumber, String? bookName) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StrongsDictionaryPageUi(
          strongsNumber: strongsNumber,
          bookName: bookName,
          hebrewDictionary: hebrewDictionary,
          greekDictionary: greekDictionary,
        ),
      ),
    );
  }

  void _addVerseToBibleNotes(int verseNumber, String verseText) async {
    final bibleNotesBox = await Hive.openBox('bibleNotes');
    // Remove Strong's numbers from verseText before saving
    final cleanedVerseText = verseText.replaceAll(RegExp(r'\{[HG]\d+\}'), '').trim();
    final noteJson = jsonEncode(quill.Document.fromDelta(
      quill.Document().toDelta(), // Empty note to start
    ).toDelta().toJson());
    final verseData = {
      'verse': '$selectedBook $selectedChapter:$verseNumber',
      'verseText': cleanedVerseText,
      'note': noteJson,
    };
    await bibleNotesBox.add(jsonEncode(verseData));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Verse added to Bible Notes')),
    );
    // Update lastBibleNote in userPreferences
    final userPrefsBox = await Hive.openBox('userPreferences');
    userPrefsBox.put('lastBibleNote', '$selectedBook $selectedChapter:$verseNumber');
    // Navigate to the StudyNotesPageUi after adding the note
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const StudyNotesPageUi(),
      ),
    );
  }

  bool get _guideDismissed => userPrefsBox.get('studyGuideDismissed', defaultValue: false) == true;

  Future<void> _goTo(String book, int chapter) async {
    setState(() {
      selectedBook = book;
      selectedChapter = chapter;
    });
    await _saveSelection();
    await loadChapter();
  }

  int _chapterCount(String? book) =>
      (books.firstWhere((b) => b['book'] == book, orElse: () => {'chapters': 1})['chapters'] as int);

  Future<void> _openPicker() async {
    if (books.isEmpty) return;
    final result = await showModalBottomSheet<(String, int)>(
      context: context,
      isScrollControlled: true,
      builder: (_) => PassagePicker(
        books: books.map((e) => Map<String, dynamic>.from(e as Map)).toList(),
        currentBook: selectedBook ?? 'Genesis',
      ),
    );
    if (result != null) await _goTo(result.$1, result.$2);
  }

  void _openGuide() => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudyGuideUi()));

  Future<void> _step(int delta) async {
    if (selectedBook == null || selectedChapter == null || books.isEmpty) return;
    final i = books.indexWhere((b) => b['book'] == selectedBook);
    var c = selectedChapter! + delta;
    if (c < 1) {
      if (i == 0) return;
      final prev = books[i - 1]['book'] as String;
      await _goTo(prev, _chapterCount(prev));
    } else if (c > _chapterCount(selectedBook)) {
      if (i >= books.length - 1) return;
      await _goTo(books[i + 1]['book'] as String, 1);
    } else {
      await _goTo(selectedBook!, c);
    }
  }

  Widget _guideCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget legend(Widget sample, String text) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [SizedBox(width: 64, child: sample), Expanded(child: Text(text))],
          ),
        );
    return Card(
      color: scheme.tertiaryContainer.withValues(alpha: 0.55),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb_rounded, color: scheme.tertiary),
                const SizedBox(width: 8),
                Expanded(child: Text('Study mode', style: Theme.of(context).textTheme.titleMedium)),
                IconButton(
                  tooltip: 'Hide',
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () async {
                    await userPrefsBox.put('studyGuideDismissed', true);
                    setState(() {});
                  },
                ),
              ],
            ),
            const Text(
              'Read is for covering Scripture daily. Study is for slowing down on a few verses '
              'to understand them deeply.',
            ),
            legend(
              Text('word', style: TextStyle(color: scheme.primary, decoration: TextDecoration.underline)),
              'Tap a colored word to see its original Hebrew or Greek meaning.',
            ),
            legend(
              Container(
                width: 28,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(vertical: 2),
                decoration: BoxDecoration(color: scheme.primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)),
                child: Text('16', style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w700)),
              ),
              'Tap a verse number to save the verse to your notes.',
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _openGuide,
              icon: const Icon(Icons.menu_book_rounded),
              label: const Text('Read the full guide (Read vs Study, S.O.A.P. method)'),
            ),
          ],
        ),
      ),
    );
  }

  List<InlineSpan> _verseWords(BuildContext context, Map<String, dynamic> verse) {
    final scheme = Theme.of(context).colorScheme;
    final base = TextStyle(
      fontSize: selectedFontSize + 1,
      fontFamily: selectedFont,
      height: 1.75,
      color: scheme.onSurface,
    );
    final parsedWords = _parseVerseText(verse['text'], selectedBook);
    final spans = <InlineSpan>[];
    for (var index = 0; index < parsedWords.length; index++) {
      final wordData = parsedWords[index];
      final strongs = List<String>.from(wordData['strongs']);
      spans.add(TextSpan(
        text: wordData['word'],
        style: strongs.isNotEmpty
            ? base.copyWith(
                color: scheme.primary,
                decoration: TextDecoration.underline,
                decorationColor: scheme.primary.withValues(alpha: 0.35),
              )
            : base,
        recognizer: strongs.isNotEmpty
            ? (TapGestureRecognizer()..onTap = () => _openDictionaryPage(strongs.first, selectedBook))
            : null,
      ));
      if (index < parsedWords.length - 1) {
        final nextIsPunctuation = parsedWords[index + 1]['isPunctuation'] ?? false;
        if (!nextIsPunctuation) spans.add(TextSpan(text: ' ', style: base));
      }
    }
    return spans;
  }

  Widget _verseRow(BuildContext context, Map<String, dynamic> verse) {
    final scheme = Theme.of(context).colorScheme;
    final number = verse['verse'];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Tooltip(
              message: 'Save verse to notes',
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: number is int && number > 0 ? () => _addVerseToBibleNotes(number, verse['text']) : null,
                child: Container(
                  width: 34,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('$number',
                      style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w700, fontSize: 13)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: SelectableText.rich(TextSpan(children: _verseWords(context, verse)))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ready = !isLoading && books.isNotEmpty;
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _openPicker,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.school_rounded, color: scheme.tertiary, size: 22),
                const SizedBox(width: 8),
                Flexible(
                  child: Text('${selectedBook ?? ''} ${selectedChapter ?? ''}', overflow: TextOverflow.ellipsis),
                ),
                const Icon(Icons.expand_more),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.help_outline_rounded), tooltip: 'How to study', onPressed: _openGuide),
          IconButton(icon: const Icon(Icons.search_rounded), tooltip: 'Search', onPressed: _openSearchPage),
          IconButton(icon: const Icon(Icons.edit_note_rounded), tooltip: 'Notes', onPressed: _openNotesPage),
          IconButton(
            icon: const Icon(Icons.menu_rounded),
            tooltip: 'Menu',
            onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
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
                child: Text('Study', style: Theme.of(context).textTheme.titleLarge),
              ),
              ListTile(leading: const Icon(Icons.help_outline_rounded), title: const Text('How to study'), onTap: () {
                Navigator.pop(context);
                _openGuide();
              }),
              ListTile(leading: const Icon(Icons.edit_note_rounded), title: const Text('Notes'), onTap: _openNotesPage),
              ListTile(leading: const Icon(Icons.search_rounded), title: const Text('Search'), onTap: _openSearchPage),
              ListTile(leading: const Icon(Icons.settings_outlined), title: const Text('Settings'), onTap: _openSettingsPage),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: !ready
            ? const Center(child: CircularProgressIndicator())
            : Scrollbar(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!_guideDismissed) _guideCard(context),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Column(
                              children: [
                                Text((selectedBook ?? '').toUpperCase(),
                                    style: TextStyle(letterSpacing: 3, fontWeight: FontWeight.w700, fontSize: 13, color: scheme.tertiary)),
                                Text('Chapter ${selectedChapter ?? ''}',
                                    style: Theme.of(context).textTheme.headlineSmall),
                              ],
                            ),
                          ),
                          for (final v in verses) _verseRow(context, v),
                          const SizedBox(height: 28),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _step(-1),
                                  icon: const Icon(Icons.chevron_left),
                                  label: const Text('Previous'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: () => _step(1),
                                  icon: const Icon(Icons.chevron_right),
                                  iconAlignment: IconAlignment.end,
                                  label: const Text('Next chapter'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
