import 'dart:async';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api.dart';
import 'config.dart';
import 'dynamic_ui.dart';
import 'models.dart';
import 'fake_stats.dart';
import 'notifications.dart';
import 'rewards/reward_api.dart';
import 'rep/rep_api.dart';
import 'premium/premium_api.dart';
import 'premium/premium_screens.dart';
import 'lang.dart';
import 'saved.dart';
import 'shell_state.dart';
import 'screens/reels_screen.dart';
import 'splash.dart';
import 'theme_pref.dart';
import 'update_checker.dart';
import 'screens/category_screen.dart';
import 'screens/epaper_screen.dart';
import 'screens/home_screen.dart';
import 'screens/english_home.dart';
import 'cards/cards_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/search_screen.dart';
import 'screens/videos_screen.dart';
import 'util.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // ১) আগের ক্যাশ করা ডিজাইন সাথে সাথে (ইন্টারনেট না থাকলেও চলে)
  await ConfigStore.loadCached();
  // ২) একদম প্রথমবার (ক্যাশ নেই) হলে সর্বোচ্চ ৩ সেকেন্ড সার্ভারের ডিজাইনের জন্য অপেক্ষা
  if (!ConfigStore.hasCache) {
    await ConfigStore.refresh(timeout: const Duration(seconds: 3));
  }
  await FakeStats.load();
  await RewardApi.init();
  await RepApi.init();
  await SavedStore.load();
  await ThemePref.load();
  await Lang.load();
  unawaited(RewardApi.loadConfig());
  // ব্যবহারকারী বা প্রতিনিধি লগইন করলেই নতুন সংস্করণ থাকলে আপডেটের বার্তা
  void onLogin() {
    if (RewardApi.loggedIn.value || RepApi.loggedIn.value) UpdateChecker.checkAndShow(ignoreSnooze: true);
  }

  RewardApi.loggedIn.addListener(onLogin);
  RepApi.loggedIn.addListener(onLogin);
  runApp(const NewsApp());
  // নোটিফিকেশন: অনুমতি চাওয়া + ব্যাকগ্রাউন্ডে নতুন নিউজ/ভিডিও দেখা (অ্যাপ বন্ধ থাকলেও)
  Notifier.loadHistory();
  Notifier.start().then((_) {
    Notifier.checkNew();
    RepApi.pollAndShow();
      PremiumApi.pollAndShow();
  });
}

ThemeData _buildTheme(AppSettings s, Brightness b) {
  final t = s.theme;
  final dark = b == Brightness.dark;
  final bg = dark ? t.darkBg : t.lightBg;
  final fg = dark ? t.darkText : t.lightText;
  final card = dark ? t.darkCard : t.lightCard;
  // গাঢ় নীল ব্র্যান্ড রং ডার্ক মোডের কালো ব্যাকগ্রাউন্ডে মিশে যায়, তাই ডার্ক মোডে একটু হালকা করা হয়
  var prim = t.primary;
  if (dark) {
    final hsl = HSLColor.fromColor(prim);
    if (hsl.lightness < 0.55) prim = hsl.withLightness(0.62).toColor();
  }
  final scheme = ColorScheme.fromSeed(seedColor: prim, brightness: b).copyWith(
    primary: prim,
    secondary: t.secondary,
    surface: bg,
    onSurface: fg,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: b, fontFamily: 'Kalpurush');
  return base.copyWith(
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
    scaffoldBackgroundColor: bg,
    cardColor: card,
    canvasColor: bg,
    textTheme: base.textTheme.apply(bodyColor: fg, displayColor: fg),
    appBarTheme: AppBarTheme(
      backgroundColor: s.header.bg ?? bg,
      foregroundColor: s.header.fg ?? fg,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      scrolledUnderElevation: 0,
      elevation: 3,
      shadowColor: Colors.black.withAlpha(dark ? 120 : 70),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 6,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: card,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    listTileTheme: ListTileThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: prim, linearMinHeight: 6),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
    chipTheme: ChipThemeData(shape: const StadiumBorder(), side: BorderSide(color: fg.withAlpha(30))),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14), textStyle: const TextStyle(fontWeight: FontWeight.w700)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13), textStyle: const TextStyle(fontWeight: FontWeight.w700)),
    ),
    dividerTheme: DividerThemeData(color: fg.withAlpha(30), space: 1),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: s.nav.bg ?? bg,
      surfaceTintColor: Colors.transparent,
      indicatorColor: (s.nav.active ?? prim).withAlpha(40),
    ),
  );
}

ThemeMode _mode(String m) => m == 'dark' ? ThemeMode.dark : (m == 'light' ? ThemeMode.light : ThemeMode.system);

class NewsApp extends StatefulWidget {
  const NewsApp({super.key});

  @override
  State<NewsApp> createState() => _NewsAppState();
}

class _NewsAppState extends State<NewsApp> with WidgetsBindingObserver {
  Timer? _timer;
  Timer? _notifTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // অ্যাপ খোলা থাকলে প্রতি ৩ মিনিটে নতুন নিউজ/ভিডিও দেখে
    _notifTimer = Timer.periodic(const Duration(minutes: 3), (_) {
      Notifier.loadHistory(); // দিন বদলালে নোটিফিকেশনের সংখ্যা ০ থেকে শুরু
      Notifier.checkNew();
      RepApi.pollAndShow();
      PremiumApi.pollAndShow();
    });
    // ক্যাশ দিয়ে চালু হলে পেছনে নতুন version আছে কিনা দেখা
    if (ConfigStore.hasCache) ConfigStore.refresh();
    _timer = Timer.periodic(const Duration(minutes: AppConfig.configRefreshMinutes), (_) => ConfigStore.refreshIfStale());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _notifTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      UpdateChecker.checkAndShow();
      ConfigStore.refreshIfStale();
      Notifier.loadHistory();
      Notifier.checkNew();
      RepApi.pollAndShow();
      PremiumApi.pollAndShow();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppSettings>(
      valueListenable: ConfigStore.notifier,
      builder: (context, s, _) => ValueListenableBuilder<String?>(
        valueListenable: ThemePref.mode,
        builder: (context, userMode, _) => MaterialApp(
        title: s.appName,
        debugShowCheckedModeBanner: false,
        navigatorKey: appNavKey,
        theme: _buildTheme(s, Brightness.light),
        darkTheme: _buildTheme(s, Brightness.dark),
        themeMode: _mode(userMode ?? s.theme.mode),
        builder: (context, child) {
          // Font Size: ফোনের নিজস্ব সেটিংয়ের ওপর অ্যাডমিনের গুণক বসে
          final mq = MediaQuery.of(context);
          final sys = mq.textScaler.scale(10) / 10;
          return MediaQuery(
            data: mq.copyWith(textScaler: TextScaler.linear(sys * s.theme.fontScale)),
            child: ScrollConfiguration(
              behavior: const MaterialScrollBehavior().copyWith(physics: const BouncingScrollPhysics()),
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
        navigatorObservers: [appRouteObserver],
        home: const SplashGate(child: Shell()),
        ),
      ),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  // বর্তমান পেজের চাবি (pageKeyOf দেখুন); নিচের বার ও ওপরের ট্যাব একই চাবি ভাগ করে
  String _cur = 'home';
  // পেজগুলো প্রথমবার ট্যাপ করলেই লোড হয় (অকারণে সার্ভারে রিকোয়েস্ট যায় না)
  final Map<String, Widget> _pages = {};
  DateTime? _lastBack;

  @override
  void initState() {
    super.initState();
    TabNav.onSelect = _select;
    ConfigStore.notifier.addListener(_onConfig);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) maybeShowPopup(context);
      Notifier.handleLaunch(); // নোটিফিকেশনে ট্যাপ করে অ্যাপ খুললে সেই নিউজ/ভিডিও খোলে
      // র‍্যান্ডমভাবে মাঝেমধ্যে "প্রিমিয়াম প্রতিনিধি হোন" বার্তা (অন্য পপআপ ও আপডেটের পরে)
      Future.delayed(const Duration(seconds: 5), () {
        if (mounted) PremiumPromo.maybeShow(context);
      });
      // স্প্ল্যাশ ও পপআপের পর একটু থেমে: নতুন সংস্করণ থাকলে আপডেটের বার্তা
      Future.delayed(const Duration(milliseconds: 1800), () => UpdateChecker.checkAndShow());
    });
  }

  @override
  void dispose() {
    if (TabNav.onSelect == _select) TabNav.onSelect = null;
    ConfigStore.notifier.removeListener(_onConfig);
    super.dispose();
  }

  void _onConfig() {
    if (!mounted) return;
    setState(() {});
    maybeShowPopup(context);
  }

  List<NavItem> _items(AppSettings s) {
    final list = s.nav.items.where((i) => i.on).toList();
    return list.isEmpty ? NavConf.defaults().items : list;
  }

  /// পেজের চাবি => ট্যাবের নাম (শিরোনামের জন্য)
  Map<String, String> _labels(AppSettings s) {
    final m = <String, String>{};
    for (final i in _items(s)) {
      final k = pageKeyOf(i.type, i.target);
      if (k != null) m.putIfAbsent(k, () => i.label);
    }
    for (final t in s.topTabs.visible(s)) {
      final k = pageKeyOf(t.type, t.target);
      if (k != null) m.putIfAbsent(k, () => t.label);
    }
    return m;
  }

  Widget _buildPage(String key, AppSettings s) {
    final label = _labels(s)[key] ?? '';
    switch (key) {
      case 'videos':
        return const VideosScreen(inShell: true);
      case 'search':
        return const SearchScreen(inShell: true);
      case 'notifications':
        return const NotificationsScreen(inShell: true);
      case 'story':
        return const ReelsScreen(inShell: true);
      case 'photocard':
        return const PhotoCardsScreen(inShell: true);
      case 'epaper':
        return const EpaperScreen(inShell: true);
      case 'latest':
        return CategoryScreen(category: Category(id: 0, name: label.isEmpty ? 'সর্বশেষ' : label, slug: ''), inShell: true);
      default:
        if (key.startsWith('category:')) {
          final id = int.tryParse(key.substring(9)) ?? 0;
          if (id == 0) return ComingSoonScreen(inShell: true, title: label);
          return CategoryScreen(category: Category(id: id, name: label, slug: ''), inShell: true);
        }
        return const HomeSwitch();
    }
  }

  void _onBack() {
    if (_cur != 'home') {
      _select('home', '');
      return;
    }
    // ইংরেজি মোডে হোমে: আগে ইংরেজি সাইটের ভেতরে পেছনে যায়
    final eb = EnglishHome.tryBack;
    if (Lang.en.value && eb != null) {
      eb().then((handled) {
        if (!handled && mounted) _exitHint();
      });
      return;
    }
    _exitHint();
  }

  void _exitHint() {
    final now = DateTime.now();
    if (_lastBack != null && now.difference(_lastBack!) < const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(Lang.t('বের হতে আবার ব্যাক চাপুন')), duration: const Duration(seconds: 2)));
  }

  /// নিচের বার বা ওপরের ট্যাব — যেখানেই ট্যাপ হোক
  void _select(String type, String target) {
    final s = AppSettings.current;
    final ext = externalUrlOf(s, type, target);
    if (ext != null) {
      TabNav.current.value = TabNav.linkKey(type, target); // ই-কমার্স ইত্যাদির আইকনই হাইলাইট থাকে
      openLink(ext);
      return;
    }
    final key = pageKeyOf(type, target);
    if (key == null || !mounted) return;
    final again = key == _cur; // একই ট্যাবে আবার ট্যাপ => শুরুতে ফিরে যাবে
    setState(() {
      _pages.putIfAbsent(key, () => _buildPage(key, s));
      _cur = key;
    });
    TabNav.shellCur = key;
    TabNav.current.value = key;
    if (again) WidgetsBinding.instance.addPostFrameCallback((_) => TabNav.pingReselect(key));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppSettings.current;

    if (s.update.minBuild > AppConfig.build) return const UpdateScreen();
    if (s.maintenance.on) {
      return MaintenanceScreen(onRetry: () => ConfigStore.refresh());
    }

    final bottom = _items(s);
    final tops = s.topTabs.visible(s);

    // সব পেজের চাবি (ডুপ্লিকেট বাদ): নিচের বারের হোম আর ওপরের হোম একই পেজ
    final keys = <String>[];
    for (final i in bottom) {
      final k = pageKeyOf(i.type, i.target);
      if (k != null && !keys.contains(k)) keys.add(k);
    }
    for (final t in tops) {
      final k = pageKeyOf(t.type, t.target);
      if (k != null && !keys.contains(k)) keys.add(k);
    }
    if (keys.isEmpty) keys.add('home');
    if (!keys.contains(_cur)) _cur = keys.first;
    TabNav.shellCur = _cur;
    _pages.removeWhere((k, _) => !keys.contains(k));
    _pages.putIfAbsent(_cur, () => _buildPage(_cur, s));
    if (TabNav.current.value != _cur && TabNav.openLinks == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => TabNav.current.value = _cur);
    }

    const showBar = false; // নিচের হোম/ভিডিও/সার্চ বার সরানো হয়েছে (ওপরের ট্যাব বারই মূল নেভিগেশন)
    final active = s.nav.active;
    // বর্তমান পেজ নিচের বারে না থাকলে (শুধু ওপরের ট্যাবে আছে) নিচে কিছু হাইলাইট হবে না
    final bi = bottom.indexWhere((i) => pageKeyOf(i.type, i.target) == _cur);
    final sel = bi < 0 ? 0 : bi;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
      body: IndexedStack(
        index: keys.indexOf(_cur),
        children: [for (final k in keys) _pages[k] ?? const SizedBox.shrink()],
      ),
      bottomNavigationBar: !showBar
          ? null
          : NavigationBar(
              selectedIndex: sel,
              indicatorColor: bi < 0 ? Colors.transparent : null,
              onDestinationSelected: (i) => _select(bottom[i].type, bottom[i].target),
              destinations: [
                for (var n = 0; n < bottom.length; n++)
                  NavigationDestination(
                    icon: Icon(iconFor(bottom[n].icon)),
                    selectedIcon: Icon(iconFor(bottom[n].icon), color: bi < 0 ? null : active),
                    label: bottom[n].label,
                  ),
              ],
            ),
    ),
    );
  }
}
