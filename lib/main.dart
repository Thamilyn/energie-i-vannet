import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'activity_screens.dart';
import 'exploration_screen.dart';
import 'learning_content.dart';
import 'learning_pages.dart';
import 'video_player_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SharedPreferencesWithCache? preferences;
  try {
    preferences = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
  } on Exception {
    // The training remains usable during a session if storage cannot open.
  }
  runApp(MyApp(preferences: preferences));
}

const _appName = 'Energien i vannet';
const _languageKey = 'language';
const _purple = Color(0xff9464f8);

enum _Language {
  device(null),
  english(Locale('en')),
  bokmal(Locale('nb'));

  const _Language(this.locale);
  final Locale? locale;
}

enum _Section {
  home(Icons.home_outlined, Icons.home),
  modules(Icons.menu_book_outlined, Icons.menu_book),
  progress(Icons.bar_chart_outlined, Icons.bar_chart);

  const _Section(this.icon, this.selectedIcon);
  final IconData icon;
  final IconData selectedIcon;

  String title(Copy copy) => switch (this) {
    home => copy.t('Home', 'Hjem'),
    modules => copy.t('Modules', 'Moduler'),
    progress => copy.t('My Progress', 'Min fremdrift'),
  };
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.preferences});
  final SharedPreferencesWithCache? preferences;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final ValueNotifier<_Language> _language;
  late final Map<Activity, DateTime> _completed;
  late bool _saveFailed;

  String _completionKey(Activity activity) =>
      'water_and_energy.${activity.name}.completed_at';

  @override
  void initState() {
    super.initState();
    final prefs = widget.preferences;
    final savedLanguage = prefs?.getString(_languageKey);
    _language = ValueNotifier(
      _Language.values
              .where((item) => item.name == savedLanguage)
              .firstOrNull ??
          _Language.device,
    );
    _completed = {
      for (final activity in Activity.values)
        activity: ?DateTime.tryParse(
          prefs?.getString(_completionKey(activity)) ?? '',
        ),
    };
    _saveFailed = prefs == null;
  }

  @override
  void dispose() {
    _language.dispose();
    super.dispose();
  }

  Future<void> _save(String key, String value) async {
    try {
      await widget.preferences?.setString(key, value);
    } on Exception {
      if (mounted) setState(() => _saveFailed = true);
    }
  }

  void _updateLanguage(_Language language) {
    _language.value = language;
    unawaited(_save(_languageKey, language.name));
  }

  void _complete(Activity activity) {
    if (_completed.containsKey(activity)) return;
    final now = DateTime.now().toUtc();
    setState(() => _completed[activity] = now);
    unawaited(_save(_completionKey(activity), now.toIso8601String()));
  }

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.fromSeed(
      seedColor: _purple,
      brightness: Brightness.dark,
      surface: const Color(0xff101923),
    );
    return ValueListenableBuilder(
      valueListenable: _language,
      builder: (context, language, _) => MaterialApp(
        title: _appName,
        debugShowCheckedModeBanner: false,
        locale: language.locale,
        supportedLocales: [_Language.english.locale!, _Language.bokmal.locale!],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: colors,
          scaffoldBackgroundColor: const Color(0xff0b121b),
          appBarTheme: AppBarTheme(
            backgroundColor: colors.surface,
            titleSpacing: 20,
          ),
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: colors.surface,
            labelTextStyle: const WidgetStatePropertyAll(
              TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        home: _AppShell(
          language: _language,
          onLanguageChanged: _updateLanguage,
          completed: _completed,
          onCompleted: _complete,
          saveFailed: _saveFailed,
        ),
      ),
    );
  }
}

class _AppShell extends StatefulWidget {
  const _AppShell({
    required this.language,
    required this.onLanguageChanged,
    required this.completed,
    required this.onCompleted,
    required this.saveFailed,
  });

  final ValueNotifier<_Language> language;
  final ValueChanged<_Language> onLanguageChanged;
  final Map<Activity, DateTime> completed;
  final ValueChanged<Activity> onCompleted;
  final bool saveFailed;

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> {
  _Section _selected = _Section.home;

  void _select(_Section section) => setState(() => _selected = section);

  void _openActivity(Activity activity) {
    void complete() => widget.onCompleted(activity);
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => switch (activity) {
          Activity.video => VideoPlayerScreen(
            title: '20261012 165451',
            assetPath: 'assets/20261012_165451.mp4',
            onCompleted: complete,
          ),
          Activity.explore => ExplorationScreen(
            alreadyCompleted: widget.completed.containsKey(activity),
            onCompleted: complete,
          ),
          Activity.quiz => QuizScreen(onCompleted: complete),
          Activity.practice => PracticeScreen(onCompleted: complete),
        },
      ),
    );
  }

  void _openProfile() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ValueListenableBuilder(
          valueListenable: widget.language,
          builder: (context, language, _) => _ProfileScreen(
            language: language,
            onLanguageChanged: widget.onLanguageChanged,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = Copy(context);
    final colors = Theme.of(context).colorScheme;
    final labelHeight = MediaQuery.textScalerOf(context).scale(14);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _appName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actionsPadding: const EdgeInsets.only(right: 12),
        actions: [
          IconButton.filledTonal(
            tooltip: copy.profile,
            onPressed: _openProfile,
            icon: const Icon(Icons.person_outline),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: colors.outlineVariant),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: switch (_selected) {
          _Section.home => HomePage(
            completed: widget.completed,
            onOpenActivity: _openActivity,
            onOpenModules: () => _select(_Section.modules),
            onOpenProgress: () => _select(_Section.progress),
          ),
          _Section.modules => ModulesPage(
            completed: widget.completed,
            onOpenActivity: _openActivity,
          ),
          _Section.progress => ProgressPage(
            completed: widget.completed,
            saveFailed: widget.saveFailed,
          ),
        },
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border(top: BorderSide(color: colors.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          bottom: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: NavigationBar(
                height: 74 + (labelHeight > 14 ? 2 * (labelHeight - 14) : 0),
                selectedIndex: _selected.index,
                onDestinationSelected: (index) =>
                    _select(_Section.values[index]),
                destinations: [
                  for (final section in _Section.values)
                    NavigationDestination(
                      icon: Icon(section.icon),
                      selectedIcon: Icon(section.selectedIcon),
                      label: section.title(copy),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileScreen extends StatelessWidget {
  const _ProfileScreen({
    required this.language,
    required this.onLanguageChanged,
  });

  final _Language language;
  final ValueChanged<_Language> onLanguageChanged;

  @override
  Widget build(BuildContext context) {
    final copy = Copy(context);
    return Scaffold(
      appBar: AppBar(title: Text(copy.profile)),
      body: SafeArea(
        child: CoursePage(
          children: [
            Semantics(
              header: true,
              child: Text(
                copy.t('Language', 'Språk'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 8),
            Card.outlined(
              margin: EdgeInsets.zero,
              child: RadioGroup<_Language>(
                groupValue: language,
                onChanged: (value) {
                  if (value != null) onLanguageChanged(value);
                },
                child: Column(
                  children: [
                    RadioListTile<_Language>(
                      value: _Language.device,
                      title: Text(copy.t('Device language', 'Enhetens språk')),
                    ),
                    const RadioListTile<_Language>(
                      value: _Language.english,
                      title: Text('English'),
                    ),
                    const RadioListTile<_Language>(
                      value: _Language.bokmal,
                      title: Text('Norsk bokmål'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
