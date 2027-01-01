import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/store.dart';
import 'models/document.dart';
import 'screens/document_detail_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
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
  await Reminders.syncAll(Store.docs.value);
  runApp(const AwraqiApp());
}

class AwraqiApp extends StatefulWidget {
  const AwraqiApp({super.key});

  @override
  State<AwraqiApp> createState() => _AwraqiAppState();
}

class _AwraqiAppState extends State<AwraqiApp> {
  @override
  void initState() {
    super.initState();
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

  void _openDoc(String id) {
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
        child: child ?? const SizedBox.shrink(),
      ),
      home: onboarded ? const HomeScreen() : const OnboardingScreen(),
    );
  }
}
