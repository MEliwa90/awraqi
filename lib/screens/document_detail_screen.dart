import 'dart:io';

import 'package:flutter/material.dart';

import '../data/renewal_guide.dart';
import '../data/store.dart';
import '../models/document.dart';
import '../theme.dart';
import '../services/reminders.dart';
import '../services/share_service.dart';
import '../util/dates.dart';
import 'document_form_screen.dart';
import 'renewal_guide_screen.dart';

class DocumentDetailScreen extends StatefulWidget {
  final String docId;
  const DocumentDetailScreen({super.key, required this.docId});

  @override
  State<DocumentDetailScreen> createState() => _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends State<DocumentDetailScreen> {
  final PageController _pc = PageController();
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _markRemindersSeen();
  }

  /// فتح الورقة معناه إنه شاف تنبيهاتها اللي فاتت.
  Future<void> _markRemindersSeen() async {
    final Doc? d = Store.byId(widget.docId);
    if (d == null) return;
    final dynamic stored = Store.prefs['seenReminders'];
    final Set<String> seen = <String>{
      if (stored is List) ...stored.map((dynamic e) => e.toString()),
    };
    int before = seen.length;
    for (final int stage in Reminders.stages) {
      if (!Reminders.whenFor(d, stage).isAfter(DateTime.now())) {
        seen.add(Reminders.seenKey(d, stage));
      }
    }
    if (seen.length != before) {
      Store.prefs['seenReminders'] = seen.toList();
      await Store.savePrefs();
    }
  }

  Future<void> _share(Doc d) async {
    final bool ok = await ShareService.shareDoc(d);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('مفيش صور في الورقة دي تشاركها.'),
      ));
    }
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  Future<void> _edit(Doc d) async {
    await Navigator.of(context).push(MaterialPageRoute<bool>(
      builder: (BuildContext context) => DocumentFormScreen(doc: d),
    ));
  }

  Future<void> _delete(Doc d) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('تحذف المستند؟'),
        content: Text('«${d.name}» وصوره هيتشالوا خالص، ومش هينفع ترجعهم تاني.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('لا، سيبه'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: C.red),
            child: const Text('احذفه'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await Store.remove(d.id);
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Doc>>(
      valueListenable: Store.docs,
      builder: (BuildContext context, List<Doc> all, Widget? _) {
        Doc? doc;
        for (final Doc d in all) {
          if (d.id == widget.docId) doc = d;
        }
        if (doc == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('المستند')),
            body: const Center(child: Text('المستند ده اتحذف.', style: T.body)),
          );
        }
        final Doc d = doc;
        final int days = daysLeft(d.expiry);
        final Color col = statusColor(days);
        return Scaffold(
          appBar: AppBar(
            title: Text(d.name, overflow: TextOverflow.ellipsis),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
              children: <Widget>[
                _photos(d),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: statusBg(days),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        days < 0 ? Icons.error_outline : (days <= 7 ? Icons.warning_amber_rounded : Icons.event_available_outlined),
                        color: col,
                        size: 30,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              daysLabel(days),
                              style: TextStyle(
                                fontFamily: 'PlexArabic',
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: col,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text('تاريخ الانتهاء: ${arabicDate(d.expiry)}', style: T.small.copyWith(color: C.ink)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: C.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: C.line),
                  ),
                  child: Column(
                    children: <Widget>[
                      _row(Icons.category_outlined, 'النوع', d.category.label),
                      const Divider(height: 1, color: C.line),
                      _row(Icons.person_outline, 'صاحب المستند', d.owner.trim().isEmpty ? 'مش محدد' : d.owner.trim()),
                      const Divider(height: 1, color: C.line),
                      _row(Icons.event_outlined, 'تاريخ الانتهاء', arabicDate(d.expiry)),
                      const Divider(height: 1, color: C.line),
                      _row(Icons.photo_outlined, 'الصور', d.images.isEmpty ? 'مفيش صور' : '${d.images.length} صورة'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: C.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: C.line),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(Icons.notifications_active_outlined, color: C.gold, size: 22),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'هنفكرك قبل الانتهاء بشهر، بأسبوع، بيوم، ويوم الانتهاء — الساعة 9 الصبح.',
                          style: T.small,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (_guide(d) != null)
                  _guideCard(d)
                else
                  _noGuideNote(),
                if (d.images.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () => _share(d),
                    icon: const Icon(Icons.ios_share_outlined),
                    label: const Text('شارك الورقة'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      side: const BorderSide(color: C.navy),
                      foregroundColor: C.navy,
                    ),
                  ),
                ],
                const SizedBox(height: 26),
                FilledButton.icon(
                  onPressed: () => _edit(d),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('تعديل المستند'),
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () => _delete(d),
                  icon: const Icon(Icons.delete_outline, color: C.red),
                  label: const Text('احذف المستند', style: TextStyle(color: C.red, fontFamily: 'PlexArabic', fontSize: 17, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  RenewalGuide? _guide(Doc d) {
    return guideForTemplate(d.templateId.isEmpty ? null : d.templateId) ?? guideForCategory(d.categoryId);
  }

  Widget _noGuideNote() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: C.cream,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: C.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.map_outlined, size: 20, color: C.inkSoft),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'لسه مفيش دليل «روح فين وخد معاك إيه» للنوع ده. الدليل موجود للورقات الحكومية الأساسية: البطاقة، الرخص، الجواز، الشهادات، والتأمين.',
              style: T.small,
            ),
          ),
        ],
      ),
    );
  }

  Widget _guideCard(Doc d) {
    return Material(
      color: C.navy,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          final RenewalGuide? g = _guide(d);
          if (g == null) return;
          Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (BuildContext context) => RenewalGuideScreen(guide: g),
          ));
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              const Icon(Icons.map_outlined, color: C.gold, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'روح فين وخد معاك إيه',
                      style: TextStyle(
                        fontFamily: 'PlexArabic',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: C.cream,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'مكان التجديد، الأوراق، والرسوم التقريبية',
                      style: TextStyle(
                        fontFamily: 'PlexArabic',
                        fontSize: 13.5,
                        color: C.cream.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_back, color: C.cream, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 20, color: C.inkSoft),
          ),
          const SizedBox(width: 10),
          Text(label, style: T.small),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              value,
              style: T.body.copyWith(fontWeight: FontWeight.w600),
              textAlign: TextAlign.left,
            ),
          ),
        ],
      ),
    );
  }

  Widget _photos(Doc d) {
    if (d.images.isEmpty) {
      return Container(
        height: 190,
        decoration: BoxDecoration(
          color: C.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: C.line),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              const Icon(Icons.image_not_supported_outlined, size: 42, color: C.inkSoft),
              const SizedBox(height: 10),
              Text('مفيش صورة للمستند ده', style: T.small),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => _edit(d),
                child: const Text('ضيف صورة'),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      children: <Widget>[
        SizedBox(
          height: 300,
          child: PageView.builder(
            controller: _pc,
            itemCount: d.images.length,
            onPageChanged: (int i) => setState(() => _page = i),
            itemBuilder: (BuildContext context, int i) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    color: C.card,
                    child: Image.file(
                      File(Store.imagePath(d.id, d.images[i])),
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(Icons.broken_image_outlined, size: 42, color: C.inkSoft),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (d.images.length > 1) ...<Widget>[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List<Widget>.generate(d.images.length, (int i) {
              final bool on = i == _page;
              return Container(
                width: on ? 20 : 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: on ? C.navy : C.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}
