import 'package:flutter/material.dart';

import '../data/store.dart';
import '../models/document.dart';
import '../services/biometrics.dart';
import '../services/reminders.dart';
import '../theme.dart';
import '../util/dates.dart';
import 'document_detail_screen.dart';
import 'document_form_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _search = TextEditingController();
  String _q = '';
  bool _batteryOk = false;

  @override
  void initState() {
    super.initState();
    _checkBattery();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeOfferLock());
  }

  /// عرض القفل مرة واحدة بس في أول تشغيل، ولو الموبايل مش فيه بصمة مبنضايقش.
  Future<void> _maybeOfferLock() async {
    if (Store.prefs['lockAsked'] == true) return;
    Store.prefs['lockAsked'] = true;
    await Store.savePrefs();
    if (!Biometrics.available || !mounted) return;
    final bool? on = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('تقدر تقفل أوراقي'),
        content: const Text(
          'لو حبيت، التطبيق يطلب بصمة إيدك (أو رقم الموبايل) كل مرة تفتحه، عشان محدش يشوف ورقك لو حد شال الموبايل. تقدر تقفلها أو تفتحها من الإعدادات في أي وقت.',
          style: T.body,
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('مش دلوقتي')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(130, 48)),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('شغّل القفل'),
          ),
        ],
      ),
    );
    if (on != true) return;
    final bool ok = await Biometrics.authenticate(reason: 'نأكد إن البصمة شغالة');
    if (!ok) return;
    Store.prefs['lockEnabled'] = true;
    await Store.savePrefs();
  }

  Future<void> _checkBattery() async {
    final bool ok = await Reminders.isIgnoringBattery();
    if (mounted) setState(() => _batteryOk = ok);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Doc> _filtered(List<Doc> all) {
    final String q = normalizeArabic(_q);
    final List<Doc> list = all.where((Doc d) {
      if (q.isEmpty) return true;
      return normalizeArabic(d.name).contains(q) ||
          normalizeArabic(d.owner).contains(q) ||
          normalizeArabic(d.category.label).contains(q);
    }).toList();
    list.sort((Doc a, Doc b) => a.expiry.compareTo(b.expiry));
    return list;
  }

  Future<void> _add() async {
    await Navigator.of(context).push(MaterialPageRoute<bool>(
      builder: (BuildContext context) => const DocumentFormScreen(),
    ));
    await _checkBattery();
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (BuildContext context) => const SettingsScreen(),
    ));
    await _checkBattery();
  }

  Future<void> _open(Doc d) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (BuildContext context) => DocumentDetailScreen(docId: d.id),
    ));
    await _checkBattery();
  }

  Future<void> _testAlarm() async {
    await Reminders.test();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('تمام. هتلاقي تنبيه من أوراقي بعد دقيقة — اقفل الشاشة واستنى.'),
      duration: Duration(seconds: 5),
    ));
  }

  Future<void> _allowBattery() async {
    await Reminders.requestBattery();
    await Future<void>.delayed(const Duration(seconds: 2));
    await _checkBattery();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.cream,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        backgroundColor: C.navy,
        foregroundColor: C.cream,
        elevation: 3,
        icon: const Icon(Icons.add, size: 26),
        label: const Text('أضف مستند', style: T.btn),
      ),
      body: SafeArea(
        bottom: false,
        child: ValueListenableBuilder<List<Doc>>(
          valueListenable: Store.docs,
          builder: (BuildContext context, List<Doc> all, Widget? _) {
            final List<Doc> list = _filtered(all);
            final List<MissedReminder> missed = _missed(all);
            return Column(
              children: <Widget>[
                _header(all.length),
                Expanded(
                  child: all.isEmpty
                      ? _empty()
                      : (list.isEmpty
                          ? _noResults()
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 18, 16, 200),
                              itemCount: list.length + 3 + (missed.isEmpty ? 0 : 1),
                              itemBuilder: (BuildContext context, int i) {
                                final int extra = missed.isEmpty ? 0 : 1;
                                if (extra == 1 && i == 0) return _missedCard(missed);
                                final int j = i - extra;
                                if (j == 0) return _sectionTitle(list.length);
                                if (j == list.length + 1) return _remindersCard();
                                if (j == list.length + 2) return _backupCard();
                                final Doc d = list[j - 1];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _DocTile(doc: d, onTap: () => _open(d)),
                                );
                              },
                            )),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _header(int total) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
      decoration: const BoxDecoration(
        color: C.navy,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: C.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.folder_shared_outlined, color: C.gold, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text('أوراقي', style: TextStyle(fontFamily: 'PlexArabic', fontSize: 26, fontWeight: FontWeight.w700, color: C.cream)),
                    const SizedBox(height: 2),
                    Text(
                      total == 0 ? 'ابدأ بأول ورقة' : '$total مستند محفوظ على موبايلك',
                      style: T.small.copyWith(color: C.cream.withValues(alpha: 0.72), fontSize: 14),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: C.cream.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.lock_outline, size: 15, color: C.cream.withValues(alpha: 0.8)),
                    const SizedBox(width: 5),
                    Text('بدون نت', style: T.small.copyWith(color: C.cream.withValues(alpha: 0.8), fontSize: 13)),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: _openSettings,
                icon: const Icon(Icons.settings_outlined, color: C.cream),
                tooltip: 'الإعدادات',
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _search,
            onChanged: (String v) => setState(() => _q = v),
            textInputAction: TextInputAction.search,
            style: T.body,
            decoration: InputDecoration(
              hintText: 'دوّر باسم المستند أو صاحبه أو نوعه',
              prefixIcon: const Icon(Icons.search, color: C.inkSoft),
              suffixIcon: _q.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, color: C.inkSoft),
                      onPressed: () {
                        _search.clear();
                        setState(() => _q = '');
                      },
                    ),
              fillColor: C.card,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
          ),
        ],
      ),
    );
  }

  Set<String> _seenSet() {
    final dynamic stored = Store.prefs['seenReminders'];
    return <String>{
      if (stored is List) ...stored.map((dynamic e) => e.toString()),
    };
  }

  List<MissedReminder> _missed(List<Doc> all) {
    final List<MissedReminder> m = Reminders.missed(all, _seenSet());
    return m.length > 3 ? m.sublist(0, 3) : m;
  }

  Future<void> _dismissMissed(List<MissedReminder> missed) async {
    final Set<String> seen = _seenSet();
    for (final MissedReminder m in missed) {
      seen.add(Reminders.seenKey(m.doc, m.stage));
    }
    Store.prefs['seenReminders'] = seen.toList();
    await Store.savePrefs();
    if (mounted) setState(() {});
  }

  Widget _missedCard(List<MissedReminder> missed) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      decoration: BoxDecoration(
        color: C.orangeBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: C.orange.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.notifications_paused_outlined, color: C.orange, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text('فاتك تنبيه', style: T.h3.copyWith(fontSize: 17, color: C.orange)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final MissedReminder m in missed)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: InkWell(
                onTap: () => _open(m.doc),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Padding(
                      padding: EdgeInsets.only(top: 7, left: 8),
                      child: Icon(Icons.circle, size: 6, color: C.orange),
                    ),
                    Expanded(
                      child: Text(
                        '«${m.doc.name}» — ${daysLabel(daysLeft(m.doc.expiry))}',
                        style: T.body.copyWith(fontSize: 15.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => _dismissMissed(missed),
              style: TextButton.styleFrom(foregroundColor: C.orange, padding: EdgeInsets.zero),
              child: const Text('خلاص، شفتها'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(int count) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, right: 4),
      child: Row(
        children: <Widget>[
          Text('الأقرب للانتهاء', style: T.h3),
          const SizedBox(width: 8),
          Text('($count)', style: T.small),
        ],
      ),
    );
  }

  Widget _empty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                color: C.card,
                shape: BoxShape.circle,
                border: Border.all(color: C.line),
              ),
              child: const Icon(Icons.folder_open_outlined, size: 54, color: C.gold),
            ),
            const SizedBox(height: 22),
            Text('لسه مفيش مستندات', style: T.h2, textAlign: TextAlign.center),
            const SizedBox(height: 10),
            Text(
              'صوّر أول ورقة مهمة — بطاقة، رخصة، عقد — وهنفكرك قبل ما تنتهي.',
              style: T.body.copyWith(color: C.inkSoft),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 26),
            SizedBox(
              width: 220,
              child: FilledButton.icon(
                onPressed: _add,
                icon: const Icon(Icons.add),
                label: const Text('أضف أول مستند'),
              ),
            ),
            const SizedBox(height: 14),
            TextButton.icon(
              onPressed: _testAlarm,
              icon: const Icon(Icons.notifications_none),
              label: const Text('جرّب التنبيه'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _noResults() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Icon(Icons.search_off, size: 48, color: C.inkSoft),
            const SizedBox(height: 14),
            Text('مفيش نتائج لـ «$_q»', style: T.h3, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text('جرّب اسم تاني، أو اسم صاحب الورقة، أو نوعها.', style: T.small, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _backupCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: C.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.lock_outline, color: C.navy, size: 24),
              const SizedBox(width: 8),
              Text('نسخة احتياطية مشفرة', style: T.h3),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'احفظ كل مستنداتك في ملف واحد بكلمة سر تختارها، عشان لو غيّرت الموبايل ترجّع كل حاجة.',
            style: T.small,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _openSettings,
              icon: const Icon(Icons.backup_outlined),
              label: const Text('افتح النسخ الاحتياطي'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _remindersCard() {
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: C.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.notifications_none, color: C.navy, size: 24),
              const SizedBox(width: 8),
              Text('التنبيهات', style: T.h3),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'هنفكرك قبل الانتهاء بشهر، بأسبوع، بيوم، ويوم الانتهاء نفسه — الساعة 9 الصبح.',
            style: T.small,
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _testAlarm,
              icon: const Icon(Icons.play_circle_outline),
              label: const Text('جرّب التنبيه'),
            ),
          ),
          const SizedBox(height: 6),
          if (_batteryOk)
            Row(
              children: <Widget>[
                const Icon(Icons.check_circle_outline, color: C.green, size: 20),
                const SizedBox(width: 6),
                Text('التطبيق مسموح له يشتغل في الخلفية.', style: T.small.copyWith(color: C.green)),
              ],
            )
          else
            TextButton.icon(
              onPressed: _allowBattery,
              icon: const Icon(Icons.battery_saver_outlined),
              label: const Text('اسمح للتطبيق يشتغل في الخلفية'),
            ),
        ],
      ),
    );
  }
}

class _DocTile extends StatelessWidget {
  final Doc doc;
  final VoidCallback onTap;
  const _DocTile({required this.doc, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final int days = daysLeft(doc.expiry);
    final Color col = statusColor(days);
    return Material(
      color: C.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: C.line),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 6,
                height: 92,
                decoration: BoxDecoration(
                  color: col,
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(18),
                    bottomRight: Radius.circular(18),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        doc.name,
                        style: T.h3,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: <Widget>[
                          Icon(doc.category.icon, size: 16, color: C.inkSoft),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              doc.owner.trim().isEmpty
                                  ? doc.category.label
                                  : '${doc.category.label} • ${doc.owner}',
                              style: T.small.copyWith(fontSize: 14.5),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: <Widget>[
                          const Icon(Icons.event_outlined, size: 16, color: C.inkSoft),
                          const SizedBox(width: 5),
                          Text(arabicDate(doc.expiry), style: T.small.copyWith(fontSize: 14.5)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: statusBg(days),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    daysLabel(days),
                    style: TextStyle(
                      fontFamily: 'PlexArabic',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: col,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
