import 'dart:io';
import 'dart:typed_data';

import 'package:awraqi/data/renewal_guide.dart';
import 'package:awraqi/data/store.dart';
import 'package:awraqi/models/document.dart';
import 'package:awraqi/screens/document_detail_screen.dart';
import 'package:awraqi/screens/home_screen.dart';
import 'package:awraqi/screens/renewal_guide_screen.dart';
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

  testWidgets('render guide driving license', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_wrap(RenewalGuideScreen(guide: guideForTemplate('driving_license')!)));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('renders/guide_top.png'));

    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('renders/guide_bottom.png'));
  });

  testWidgets('render detail with guide card', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    final Doc d = Doc(
      id: 'd1',
      nid: 1,
      name: 'رخصة القيادة',
      categoryId: 'car',
      owner: 'أنا',
      templateId: 'driving_license',
      expiry: DateTime(2027, 3, 20),
    );
    Store.docs.value = <Doc>[d];
    await tester.pumpWidget(_wrap(const DocumentDetailScreen(docId: 'd1')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('renders/detail_guide.png'));
  });

  testWidgets('render detail without guide', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    final Doc d = Doc(
      id: 'd2',
      nid: 2,
      name: 'ضمان التلاجة',
      categoryId: 'warranty',
      owner: 'أنا',
      expiry: DateTime(2028, 6, 1),
    );
    Store.docs.value = <Doc>[d];
    await tester.pumpWidget(_wrap(const DocumentDetailScreen(docId: 'd2')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('renders/detail_noguide.png'));
  });

  testWidgets('render home with missed reminder', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    final Directory root = Directory('/tmp/awraqi_render')..createSync(recursive: true);
    Store.root = root;
    final DateTime today = DateTime.now();
    Store.docs.value = <Doc>[
      Doc(id: 'm1', nid: 1, name: 'رخصة العربية', categoryId: 'car', owner: 'أنا',
          expiry: today.add(const Duration(days: 25))),
      Doc(id: 'm2', nid: 2, name: 'بطاقة الرقم القومي', categoryId: 'id', owner: 'زوجتي',
          expiry: today.add(const Duration(days: 3))),
      Doc(id: 'm3', nid: 3, name: 'جواز السفر', categoryId: 'id', owner: 'ابني',
          expiry: today.add(const Duration(days: 200))),
    ];
    Store.prefs['seenReminders'] = <String>[];
    await tester.pumpWidget(_wrap(const HomeScreen()));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('renders/home_missed.png'));
  });

  testWidgets('render settings hour', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_wrap(const SettingsScreen()));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -120));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('renders/settings_hour.png'));
  });
}
