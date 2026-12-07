import 'package:by_faith_app/models/gospel_map_info_model.dart';
import '../providers/page_notifier.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/pray_model.dart';
import 'package:by_faith_app/ui/gospel_page_ui.dart';
import 'package:by_faith_app/ui/gospel_offline_maps_ui.dart';
import 'package:provider/provider.dart';
import '../providers/theme_notifier.dart';
import 'home_settings_ui.dart';
import 'home_app_support_ui.dart';
import 'home_app_info_ui.dart';
import 'home_streaks_ui.dart';
import 'read_plans_ui.dart';
import 'read_amharic_audio_ui.dart';
import '../models/gospel_profile_model.dart';
import '../theme/app_theme.dart';
import 'widgets/modern_widgets.dart';
import 'read_bookmarks_ui.dart';
import 'read_favorites_ui.dart';
import 'gospel_onboarding_ui.dart';

// Enum for page navigation indices
enum AppPages { home, gospel, pray, read, study }

class HomePageUi extends StatefulWidget {
  const HomePageUi({super.key});

  @override
  _HomePageUiState createState() => _HomePageUiState();
}

class _HomePageUiState extends State<HomePageUi> {
  late Box<Prayer> _prayerBox;
  late Box _userPrefsBox;
  late Box<MapInfo> _mapBox;
  PageNotifier? _pageNotifier; // Nullable PageNotifier instance

  int _newPrayersCount = 0;
  int _answeredPrayersCount = 0;
  int _unansweredPrayersCount = 0;
  String _lastRead = 'N/A';
  String _lastBookmark = 'N/A';
  String _lastFavorite = 'N/A';
  String _lastStudied = 'N/A';
  String _lastBibleNote = 'N/A';
  String _lastPersonalNote = 'N/A';
  String _lastStudyNote = 'N/A';
  String _lastSearch = 'N/A';
  String _lastContact = 'N/A';
  String _currentMap = 'N/A';
  int _downloadedMapsCount = 0;
  String _selectedFont = 'Roboto';
  double _selectedFontSize = 16.0;

  bool _isInitialized = false;
  bool _isLoading = false; // Added for loading state during data updates
  double _opacity = 0.0; // For fade-in animation

  @override
  void initState() {
    super.initState();
    _openBoxes();
    // Store PageNotifier instance and add listener
    _pageNotifier = Provider.of<PageNotifier>(context, listen: false);
    _pageNotifier?.addListener(_onPageNotifierChanged);
    // Trigger fade-in animation
    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {
        _opacity = 1.0;
      });
    });
  }

  @override
  void dispose() {
    // Remove listeners only if initialized
    if (_isInitialized) {
      _prayerBox.listenable().removeListener(_updateDashboardData);
      _userPrefsBox.listenable().removeListener(_updateDashboardData);
      _mapBox.listenable().removeListener(_updateDashboardData);
    }
    _pageNotifier?.removeListener(_onPageNotifierChanged);
    super.dispose();
  }

  /// Handles page change events from PageNotifier
  void _onPageNotifierChanged() {
    if (_pageNotifier?.selectedIndex == AppPages.home.index) {
      _updateDashboardData();
    }
  }

  /// Opens Hive boxes and sets up listeners
  Future<void> _openBoxes() async {
    try {
      // Remove existing listeners if initialized
      if (_isInitialized) {
        _prayerBox.listenable().removeListener(_updateDashboardData);
        _userPrefsBox.listenable().removeListener(_updateDashboardData);
        _mapBox.listenable().removeListener(_updateDashboardData);
      }

      _isInitialized = false;
      setState(() => _isLoading = true);

      _prayerBox = await Hive.openBox<Prayer>('prayers');
      _userPrefsBox = await Hive.openBox('userPreferences');
      _mapBox = await Hive.openBox<MapInfo>('maps');

      setState(() {
        _selectedFont = _userPrefsBox.get('homeSelectedFont') ?? 'Roboto';
        _selectedFontSize = _userPrefsBox.get('homeSelectedFontSize') ?? 16.0;
        _isInitialized = true;
        _isLoading = false;
      });

      // Add listeners to boxes
      _prayerBox.listenable().addListener(_updateDashboardData);
      _userPrefsBox.listenable().addListener(_updateDashboardData);
      _mapBox.listenable().addListener(_updateDashboardData);

      _updateDashboardData();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitialized = false;
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error opening storage: $e')),
        );
      }
    }
  }

  /// Updates dashboard data from Hive boxes with debouncing
  void _updateDashboardData() {
    if (!mounted || !_isInitialized) return;

    Future.delayed(const Duration(milliseconds: 100), () {
      if (!mounted || !_prayerBox.isOpen || !_userPrefsBox.isOpen || !_mapBox.isOpen) {
        _openBoxes();
        return;
      }

      setState(() {
        _isLoading = true;
        _newPrayersCount = _prayerBox.values.where((p) => p.status == 'new').length;
        _answeredPrayersCount = _prayerBox.values.where((p) => p.status == 'answered').length;
        _unansweredPrayersCount = _prayerBox.values.where((p) => p.status == 'unanswered').length;

        final lastReadBook = _userPrefsBox.get('lastSelectedBook');
        final lastReadChapter = _userPrefsBox.get('lastSelectedChapter');
        _lastRead = (lastReadBook != null && lastReadChapter != null)
            ? '$lastReadBook $lastReadChapter'
            : 'N/A';

        final lastStudiedBook = _userPrefsBox.get('lastSelectedStudyBook');
        final lastStudiedChapter = _userPrefsBox.get('lastSelectedStudyChapter');
        _lastStudied = (lastStudiedBook != null && lastStudiedChapter != null)
            ? '$lastStudiedBook $lastStudiedChapter'
            : 'N/A';

        _lastBookmark = _userPrefsBox.get('lastBookmark') ?? 'N/A';
        _lastFavorite = _userPrefsBox.get('lastFavorite') ?? 'N/A';
        _lastBibleNote = _userPrefsBox.get('lastBibleNote') ?? 'N/A';
        _lastPersonalNote = _userPrefsBox.get('lastPersonalNote') ?? 'N/A';
        _lastStudyNote = _userPrefsBox.get('lastStudyNote') ?? 'N/A';
        _lastSearch = _userPrefsBox.get('lastSearch') ?? 'N/A';
        _lastContact = _userPrefsBox.get('lastContact') ?? 'N/A';
        _currentMap = _userPrefsBox.get('currentMap') ?? 'N/A';

        _downloadedMapsCount = _mapBox.values.where((map) => map is MapInfo && !map.isTemporary).length;
        _isLoading = false;
      });
    });
  }

  /// Saves font and font size settings
  void _saveSettings(String font, double fontSize) {
    setState(() {
      _selectedFont = font;
      _selectedFontSize = fontSize;
    });
    _userPrefsBox.put('homeSelectedFont', font);
    _userPrefsBox.put('homeSelectedFontSize', fontSize);
  }

  /// Opens the settings page
  void _openSettingsPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HomeSettingsUi(
          onFontChanged: _saveSettings,
          initialFont: _selectedFont,
          initialFontSize: _selectedFontSize,
        ),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isInitialized) {
      _updateDashboardData();
    }
  }


  void _go(AppPages page) =>
      Provider.of<PageNotifier>(context, listen: false).setSelectedIndex(page.index);

  void _push(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  String get _firstName {
    try {
      final name = Hive.box<GospelProfile>('userProfileBox').get('currentProfile')?.firstName;
      return (name == null || name.trim().isEmpty) ? '' : ', ${name.trim()}';
    } catch (_) {
      return '';
    }
  }

  Widget _header(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 0, 16),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset('lib/assets/app_icon/app_icon.png', width: 48, height: 48),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${greeting()}$_firstName',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                Text('Faith',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          Builder(
            builder: (context) => IconButton.filledTonal(
              icon: const Icon(Icons.menu_rounded),
              onPressed: () => Scaffold.of(context).openEndDrawer(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickActions(BuildContext context, int columns) {
    final scheme = Theme.of(context).colorScheme;
    final actions = [
      QuickActionTile(
        icon: Icons.auto_stories_rounded,
        label: 'Continue',
        subtitle: _lastRead == 'N/A' ? 'Start reading' : _lastRead,
        onTap: () => _go(AppPages.read),
      ),
      QuickActionTile(
        icon: Icons.event_note_rounded,
        label: 'Reading Plans',
        subtitle: 'Daily structure',
        color: scheme.tertiary,
        onTap: () => _push(const ReadPlansUi()),
      ),
      QuickActionTile(
        icon: Icons.headphones_rounded,
        label: 'Amharic Audio',
        subtitle: 'የድምፅ መጽሐፍ ቅዱስ',
        color: Colors.teal,
        onTap: () => _push(const ReadAmharicAudioUi()),
      ),
      QuickActionTile(
        icon: Icons.volunteer_activism_rounded,
        label: 'Pray',
        subtitle: '$_newPrayersCount new',
        color: Colors.pink,
        onTap: () => _go(AppPages.pray),
      ),
    ];
    return GridView.count(
      crossAxisCount: columns,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.25,
      children: actions,
    );
  }

  Widget _prayerStats(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: () => _go(AppPages.pray),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: StatTile(
                    label: 'New', value: _newPrayersCount, color: scheme.primary, icon: Icons.fiber_new_rounded),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                    label: 'Answered',
                    value: _answeredPrayersCount,
                    color: Colors.green.shade600,
                    icon: Icons.check_circle_rounded),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                    label: 'Waiting',
                    value: _unansweredPrayersCount,
                    color: scheme.tertiary,
                    icon: Icons.hourglass_top_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _leftColumn(BuildContext context, int quickColumns) => [
        const VerseOfDayCard(),
        const SizedBox(height: 16),
        const StreakSummaryCard(),
        const SizedBox(height: 16),
        _quickActions(context, quickColumns),
        const SizedBox(height: 8),
        const SectionHeader(title: 'Prayer', icon: Icons.volunteer_activism_rounded),
        _prayerStats(context),
      ];

  List<Widget> _rightColumn(BuildContext context) => [
        const SectionHeader(title: 'Reading', icon: Icons.menu_book_rounded),
        GroupCard(children: [
          InfoRow(icon: Icons.history_rounded, title: 'Last read', value: _lastRead, onTap: () => _go(AppPages.read)),
          InfoRow(
              icon: Icons.bookmark_rounded,
              title: 'Last bookmark',
              value: _lastBookmark,
              onTap: () => _push(const ReadBookmarksUi())),
          InfoRow(
              icon: Icons.favorite_rounded,
              title: 'Last favorite',
              value: _lastFavorite,
              onTap: () => _push(const ReadFavoritesUi())),
        ]),
        const SizedBox(height: 8),
        const SectionHeader(title: 'Study', icon: Icons.school_rounded),
        GroupCard(children: [
          InfoRow(icon: Icons.school_rounded, title: 'Last studied', value: _lastStudied, onTap: () => _go(AppPages.study)),
          InfoRow(icon: Icons.sticky_note_2_rounded, title: 'Bible note', value: _lastBibleNote, onTap: () => _go(AppPages.study)),
          InfoRow(icon: Icons.edit_note_rounded, title: 'Personal note', value: _lastPersonalNote, onTap: () => _go(AppPages.study)),
          InfoRow(icon: Icons.notes_rounded, title: 'Study note', value: _lastStudyNote, onTap: () => _go(AppPages.study)),
          InfoRow(icon: Icons.search_rounded, title: 'Last search', value: _lastSearch, onTap: () => _go(AppPages.study)),
        ]),
        const SizedBox(height: 8),
        const SectionHeader(title: 'Missions', icon: Icons.public_rounded),
        GroupCard(children: [
          InfoRow(
              icon: Icons.map_rounded,
              title: 'Current map · $_downloadedMapsCount offline',
              value: _currentMap,
              onTap: () => _go(AppPages.gospel)),
          InfoRow(icon: Icons.person_rounded, title: 'Last contact', value: _lastContact, onTap: () => _go(AppPages.gospel)),
        ]),
      ];

  Widget _drawerTile(IconData icon, String title, VoidCallback onTap) => ListTile(
        leading: Icon(icon),
        title: Text(title),
        onTap: () {
          Navigator.pop(context);
          onTap();
        },
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      endDrawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 20),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset('lib/assets/app_icon/app_icon.png', width: 40, height: 40),
                    ),
                    const SizedBox(width: 12),
                    Text('Faith', style: Theme.of(context).textTheme.titleLarge),
                  ],
                ),
              ),
              _drawerTile(Icons.local_fire_department_rounded, 'Habit Streaks', () => _push(const HomeStreaksUi())),
              _drawerTile(Icons.event_note_rounded, 'Reading Plans', () => _push(const ReadPlansUi())),
              _drawerTile(Icons.headphones_rounded, 'Amharic Audio Bible', () => _push(const ReadAmharicAudioUi())),
              _drawerTile(Icons.route_rounded, 'Romans Road intro', () => _push(const GospelOnboardingUI())),
              const Divider(height: 24),
              _drawerTile(Icons.info_outline_rounded, 'App Info', () => _push(const HomeAppInfoUi())),
              _drawerTile(Icons.support_agent_rounded, 'App Support', () => _push(const HomeAppSupportUi())),
              _drawerTile(Icons.settings_outlined, 'Settings', _openSettingsPage),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _openBoxes,
          child: _isInitialized && !_isLoading
              ? AnimatedOpacity(
                  opacity: _opacity,
                  duration: const Duration(milliseconds: 500),
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final wide = c.maxWidth >= 900;
                      return SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.symmetric(horizontal: wide ? 32 : 16, vertical: 8),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1200),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _header(context),
                                if (wide)
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        flex: 5,
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.stretch,
                                          children: _leftColumn(context, 4),
                                        ),
                                      ),
                                      const SizedBox(width: 24),
                                      Expanded(
                                        flex: 4,
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.stretch,
                                          children: _rightColumn(context),
                                        ),
                                      ),
                                    ],
                                  )
                                else ...[
                                  ..._leftColumn(context, 2),
                                  const SizedBox(height: 8),
                                  ..._rightColumn(context),
                                ],
                                const SizedBox(height: 24),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                )
              : const Center(child: CircularProgressIndicator()),
        ),
      ),
    );
  }
}
