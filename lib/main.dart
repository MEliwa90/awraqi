import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/store.dart';
import 'models/document.dart';
import 'screens/document_detail_screen.dart';
import 'screens/home_screen.dart';
import 'screens/lock_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/biometrics.dart';
import 'services/reminders.dart';
import 'theme.dart';

final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  ));
  await Store.init();
  final dynamic h = Store.prefs['reminderHour'];
  if (h is int) Reminders.hour = h;
  await Biometrics.init();
  await Reminders.syncAll(Store.docs.value);
  runApp(const AwraqiApp());
}

class AwraqiApp extends StatefulWidget {
  const AwraqiApp({super.key});

  @override
  State<AwraqiApp> createState() => _AwraqiAppState();
}

class _AwraqiAppState extends State<AwraqiApp> with WidgetsBindingObserver {
  bool _locked = false;
  DateTime? _backgroundedAt;
  String? _pendingDoc;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _locked = Store.prefs['lockEnabled'] == true && Biometrics.available;
    Reminders.onOpened((MethodCall call) async {
      if (call.method == 'opened' && call.arguments is String) {
        _openDoc(call.arguments as String);
      }
      return null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final String? id = await Reminders.pendingDoc();
      if (id != null) _openDoc(id);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _backgroundedAt = DateTime.now();
      return;
    }
    if (state == AppLifecycleState.resumed) {
      final DateTime? leftAt = _backgroundedAt;
      _backgroundedAt = null;
      if (leftAt == null) return;
      final bool enabled = Store.prefs['lockEnabled'] == true && Biometrics.available;
      // القفل بيرجع لو التطبيق كان بعيد أكتر من 3 ثواني (مش لو نزل يفتح الكاميرا ورجع).
      if (enabled && DateTime.now().difference(leftAt).inSeconds >= 3) {
        setState(() => _locked = true);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _openDoc(String id) {
    if (_locked) {
      _pendingDoc = id;
      return;
    }
    final Doc? d = Store.byId(id);
    if (d == null) return;
    navKey.currentState?.push(MaterialPageRoute<void>(
      builder: (BuildContext context) => DocumentDetailScreen(docId: id),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final bool onboarded = Store.prefs['onboarded'] == true;
    return MaterialApp(
      title: 'أوراقي',
      debugShowCheckedModeBanner: false,
      navigatorKey: navKey,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: buildTheme(),
      builder: (BuildContext context, Widget? child) => Directionality(
        textDirection: TextDirection.rtl,
        child: Stack(
          children: <Widget>[
            child ?? const SizedBox.shrink(),
            if (_locked)
              LockScreen(
                onUnlocked: () {
                  setState(() => _locked = false);
                  final String? pending = _pendingDoc;
                  _pendingDoc = null;
                  if (pending != null) {
                    WidgetsBinding.instance.addPostFrameCallback((_) => _openDoc(pending));
                  }
                },
              ),
          ],
        ),
      ),
      home: onboarded ? const HomeScreen() : const OnboardingScreen(),
    );
  }
}
