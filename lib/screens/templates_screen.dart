import 'package:flutter/material.dart';

import '../data/store.dart';
import '../data/templates.dart';
import '../theme.dart';
import 'document_form_screen.dart';
import 'home_screen.dart';

/// أوراق كل بيت: قايمة تحقق، كل واحدة تفتح إضافة مستند جاهز بالاسم والنوع.
class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key, this.firstRun = false});
  final bool firstRun;

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  late Set<String> _done;

  @override
  void initState() {
    super.initState();
    final dynamic stored = Store.prefs['templatesDone'];
    _done = <String>{
      if (stored is List) ...stored.map((dynamic e) => e.toString()),
    };
  }

  bool _isDone(StarterTemplate t) {
    if (_done.contains(t.id)) return true;
    for (final dynamic d in Store.docs.value) {
      if ((d as dynamic).name == t.name) return true;
    }
    return false;
  }

  Future<void> _markDone(StarterTemplate t) async {
    _done.add(t.id);
    Store.prefs['templatesDone'] = _done.toList();
    await Store.savePrefs();
    if (mounted) setState(() {});
  }

  Future<void> _add(StarterTemplate t) async {
    final bool? saved = await Navigator.of(context).push(MaterialPageRoute<bool>(
      builder: (BuildContext context) => DocumentFormScreen(
        prefillName: t.name,
        prefillCategory: t.categoryId,
        templateId: t.id,
      ),
    ));
    if (saved == true) await _markDone(t);
  }

  void _finish() {
    if (widget.firstRun) {
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (BuildContext context) => const HomeScreen(),
      ));
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.firstRun ? 'أوراق كل بيت' : 'أوراق كل بيت'),
        automaticallyImplyLeading: !widget.firstRun,
        leading: widget.firstRun
            ? null
            : IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).pop()),
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Expanded(
              child: ListView(
                // مساحة تحت آخر صف عشان ميتقطعش تحت زرار «يلا ندخل التطبيق» الثابت.
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
                children: <Widget>[
                  Text(
                    'دي أكتر ٨ ورقات بيحتاجها أي بيت. صوّر اللي عندك واحد ورا التاني، وسيب اللي مش عندك.',
                    style: T.body,
                  ),
                  const SizedBox(height: 16),
                  ...kStarterTemplates.map((StarterTemplate t) => _row(t)),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: C.cream,
                border: Border(top: BorderSide(color: C.line)),
              ),
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  FilledButton(onPressed: _finish, child: Text(widget.firstRun ? 'يلا ندخل التطبيق' : 'تمام')),
                  if (widget.firstRun) ...<Widget>[
                    const SizedBox(height: 6),
                    TextButton(onPressed: _finish, child: const Text('بعدين، هعمل ده وقت تاني')),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(StarterTemplate t) {
    final bool done = _isDone(t);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: done ? C.green.withValues(alpha: 0.4) : C.line),
      ),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: done ? C.greenBg : C.cream,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(done ? Icons.check : t.icon, color: done ? C.green : C.navy, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(t.name, style: T.h3.copyWith(fontSize: 17.5)),
          ),
          if (done)
            Text('متضاف', style: T.small.copyWith(color: C.green, fontWeight: FontWeight.w600))
          else
            OutlinedButton(
              onPressed: () => _add(t),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(88, 44),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                textStyle: const TextStyle(fontFamily: 'PlexArabic', fontSize: 16, fontWeight: FontWeight.w600),
              ),
              child: const Text('أضف'),
            ),
        ],
      ),
    );
  }
}
