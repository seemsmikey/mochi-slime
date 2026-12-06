import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/app_state.dart';
import 'core/palette.dart';
import 'ui/chat_screen.dart';
import 'ui/feed_screen.dart';
import 'ui/home_screen.dart';
import 'ui/onboarding.dart';
import 'ui/settings_screen.dart';
import 'ui/snackbook_screen.dart';
import 'ui/widgets/nav_bar.dart';
import 'ui/widgets/slime_stage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Palette.bgTop,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  final app = AppState();
  await app.init();
  runApp(MochiApp(app: app));
}

class MochiApp extends StatelessWidget {
  final AppState app;

  const MochiApp({super.key, required this.app});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mochi the Slime',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      scrollBehavior: const MochiScrollBehavior(),
      home: _AppRoot(app: app),
    );
  }
}

/// Lets a desktop mouse drag lists and chats, just like a finger would.
class MochiScrollBehavior extends MaterialScrollBehavior {
  const MochiScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
  };
}

class _AppRoot extends StatelessWidget {
  final AppState app;

  const _AppRoot({required this.app});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final screen = app.ready && app.settings.onboarded
            ? HomeShell(key: const ValueKey('room'), app: app)
            : OnboardingScreen(key: const ValueKey('welcome'), app: app);
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 420),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: screen,
        );
      },
    );
  }
}

/// The four rooms of the app, kept alive so the slime keeps breathing between tabs.
class HomeShell extends StatefulWidget {
  final AppState app;

  const HomeShell({super.key, required this.app});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  final GlobalKey<SlimeStageState> _slimeKey = GlobalKey<SlimeStageState>();
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        widget.app.resumeAudio();
        break;
      case AppLifecycleState.inactive:
        break;
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        widget.app.pauseAudio();
        widget.app.saveNow();
        break;
    }
  }

  void _go(int index) {
    if (index == _index || index < 0 || index > 3) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return Scaffold(
      backgroundColor: Palette.bgTop,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Palette.bgTop, Palette.bgMid, Palette.bgBottom],
          ),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                children: [
                  Expanded(
                    child: IndexedStack(
                      index: _index,
                      children: [
                        HomeScreen(app: app, slimeKey: _slimeKey, onTab: _go),
                        ChatScreen(app: app, onTab: _go),
                        SnackbookScreen(
                          app: app,
                          onOpenFeed: () => openFeed(context, app),
                        ),
                        SettingsScreen(app: app),
                      ],
                    ),
                  ),
                  MochiNavBar(index: _index, onChanged: _go),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
