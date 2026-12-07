import 'package:by_faith_app/models/gospel_contacts_model.dart';
import 'package:by_faith_app/models/gospel_map_info_model.dart';
import 'package:by_faith_app/models/pray_model.dart';
import 'package:by_faith_app/models/read_data_model.dart';
import 'package:by_faith_app/providers/page_notifier.dart';
import 'package:by_faith_app/providers/theme_notifier.dart';
import 'package:by_faith_app/services/amharic_audio_service.dart';
import 'package:by_faith_app/services/reading_plan_service.dart';
import 'package:by_faith_app/services/streak_service.dart';
import 'package:by_faith_app/theme/app_theme.dart';
import 'package:by_faith_app/ui/gospel_offline_maps_ui.dart';
import 'package:by_faith_app/ui/gospel_page_ui.dart';
import 'package:by_faith_app/ui/gospel_map_selection_ui.dart';
import 'package:by_faith_app/ui/home_page_ui.dart';
import 'package:by_faith_app/ui/pray_page_ui.dart';
import 'package:by_faith_app/ui/read_page_ui.dart';
import 'package:by_faith_app/ui/study_page_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:by_faith_app/models/gospel_profile_model.dart';
import 'package:by_faith_app/ui/gospel_onboarding_ui.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FMTCObjectBoxBackend().initialise();
  await Hive.initFlutter();

  // Register Hive adapters
  Hive.registerAdapter(ContactAdapter());
  Hive.registerAdapter(PrayerAdapter());
  Hive.registerAdapter(MapInfoAdapter());
  Hive.registerAdapter(GospelProfileAdapter());
  Hive.registerAdapter(VerseDataAdapter());
  Hive.registerAdapter(BookmarkAdapter());
  Hive.registerAdapter(FavoriteAdapter());

  // Open Hive boxes
  final themeBox = await Hive.openBox('themeBox'); // For theme persistence
  await Hive.openBox<Prayer>('prayers'); // For Prayer model
  await Hive.openBox('userPreferences'); // For ReadPage book and chapter
  await Hive.openBox<MapInfo>('maps'); // For maps
  await Hive.openBox<GospelProfile>('userProfileBox');
  await Hive.openBox<Bookmark>('bookmarks');
  await Hive.openBox<Favorite>('favorites');
  await StreakService.init(); // Habit streaks
  await ReadingPlanService.init(); // Reading plan progress
  await AmharicAudioService.init(); // Amharic audio library
  // Contacts box is opened in GospelPageUi._initHive

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeNotifier(themeBox)),
        ChangeNotifierProvider(create: (_) => PageNotifier()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);

    return MaterialApp(
      title: 'Faith',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        FlutterQuillLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en', 'US'),
      ],
      darkTheme: AppTheme.dark(),
      themeMode: themeNotifier.themeMode,
      home: const RootPage(), // Romans Road intro is optional: Settings > Romans Road intro
      routes: {
        '/home': (context) => const RootPage(),
      },
    );
  }
}

class RootPage extends StatefulWidget {
  const RootPage({super.key});

  void navigateToPage(BuildContext context, int index) {
    context.findAncestorStateOfType<_RootPageState>()?._onItemTapped(index);
  }

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  int _selectedIndex = 0;
  final List<Widget> _pages = [
    HomePageUi(),
    const GospelPageUi(),
    PrayPageUi(),
    ReadPageUi(),
    StudyPageUi(),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _selectedIndex = Provider.of<PageNotifier>(context).selectedIndex;
  }

  void _onItemTapped(int index) {
    Provider.of<PageNotifier>(context, listen: false).setSelectedIndex(index);
    setState(() {
      _selectedIndex = index;
    });
  }

  static const _destinations = [
    (icon: Icons.home_outlined, selected: Icons.home_rounded, label: 'Home'),
    (icon: Icons.public_outlined, selected: Icons.public, label: 'Gospel'),
    (icon: Symbols.folded_hands, selected: Symbols.folded_hands, label: 'Pray'),
    (icon: Icons.menu_book_outlined, selected: Icons.menu_book_rounded, label: 'Read'),
    (icon: Icons.school_outlined, selected: Icons.school_rounded, label: 'Study'),
  ];

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final page = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.02), end: Offset.zero).animate(anim),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey(_selectedIndex), child: _pages[_selectedIndex]),
    );

    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _onItemTapped,
              groupAlignment: -0.85,
              leading: Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 20),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.asset('lib/assets/app_icon/app_icon.png', width: 44, height: 44),
                ),
              ),
              destinations: [
                for (final d in _destinations)
                  NavigationRailDestination(
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.selected, fill: 1),
                    label: Text(d.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: page),
          ],
        ),
      );
    }

    return Scaffold(
      body: page,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onItemTapped,
        destinations: [
          for (final d in _destinations)
            NavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selected, fill: 1),
              label: d.label,
            ),
        ],
      ),
    );
  }
}
