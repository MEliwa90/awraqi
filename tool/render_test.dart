import 'dart:io';
import 'dart:typed_data';

import 'package:awraqi/data/store.dart';
import 'package:awraqi/screens/lock_screen.dart';
import 'package:awraqi/screens/settings_screen.dart';
import 'package:awraqi/screens/templates_screen.dart';
import 'package:awraqi/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _loadFonts() async {
  final FontLoader plex = FontLoader('PlexArabic');
  for (final String f in <String>[
    'IBMPlexSansArabic-Regular.ttf',
    'IBMPlexSansArabic-Medium.ttf',
    'IBMPlexSansArabic-SemiBold.ttf',
    'IBMPlexSansArabic-Bold.ttf',
  ]) {
    plex.addFont(rootBundle.load('assets/fonts/$f'));
  }
  await plex.load();

  final File icons = File('/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final Uint8List bytes = icons.readAsBytesSync();
    final FontLoader fl = FontLoader('MaterialIcons')
      ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
    await fl.load();
  }
}

Widget _wrap(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: buildTheme(),
      home: Directionality(textDirection: TextDirection.rtl, child: child),
    );

void main() {
  setUpAll(() async {
    await _loadFonts();
  });

  testWidgets('render lock', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    Store.prefs['lockEnabled'] = true;
    await tester.pumpWidget(_wrap(Stack(
      children: <Widget>[
        const SizedBox.expand(),
        LockScreen(autoPrompt: false, onUnlocked: () {}),
      ],
    )));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('renders/lock.png'));
  });

  testWidgets('render templates first run', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_wrap(const TemplatesScreen(firstRun: true)));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('renders/templates.png'));

    // آخر الصف: ننزل لتحت الخلاص ونصوّر تاني عشان نتأكد إن آخر ورقة بتظهر كاملة فوق الزرار.
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('renders/templates_bottom.png'));
  });

  testWidgets('render settings', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_wrap(const SettingsScreen()));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('renders/settings.png'));
  });
}
