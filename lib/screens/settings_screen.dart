import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../services/backup_service.dart';
import '../services/biometrics.dart';
import '../services/reminders.dart';
import '../services/vault_archive.dart';
import '../theme.dart';
import '../util/dates.dart';
import 'templates_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _busy;
  bool _lockOn = false;
  int _hour = 9;

  @override
  void initState() {
    super.initState();
    _lockOn = Store.prefs['lockEnabled'] == true;
    final dynamic h = Store.prefs['reminderHour'];
    _hour = h is int ? h : Reminders.hour;
  }

  static String hourLabel(int h) {
    final String period = h < 12 ? 'الصبح' : (h < 17 ? 'بعد الضهر' : 'بالليل');
    final int h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    const List<String> ar = <String>['١٢', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩', '١٠', '١١'];
    return '${ar[h12 % 12]} $period';
  }

  Future<void> _pickHour() async {
    final int? picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: C.cream,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (BuildContext ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
                child: Text('تنبهك الساعة كام؟', style: T.h2.copyWith(fontSize: 20)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                child: Text('التغيير بيسري على كل المستندات.', style: T.small),
              ),
              SizedBox(
                height: 260,
                child: ListView.builder(
                  itemCount: 17,
                  itemBuilder: (BuildContext c, int i) {
                    final int h = 6 + i;
                    final bool sel = h == _hour;
                    return ListTile(
                      title: Text(hourLabel(h), style: T.body.copyWith(fontWeight: sel ? FontWeight.w700 : FontWeight.w400)),
                      trailing: sel ? const Icon(Icons.check, color: C.green) : null,
                      onTap: () => Navigator.of(ctx).pop(h),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked == null) return;
    Store.prefs['reminderHour'] = picked;
    Reminders.hour = picked;
    await Store.savePrefs();
    await Reminders.syncAll(Store.docs.value);
    if (mounted) setState(() => _hour = picked);
  }

  Future<void> _toggleLock(bool value) async {
    if (!value) {
      Store.prefs['lockEnabled'] = false;
      Store.prefs['lockAsked'] = true;
      await Store.savePrefs();
      if (mounted) setState(() => _lockOn = false);
      return;
    }
    if (!Biometrics.available) {
      _snack('الموبايل ده مش فيه بصمة مسجّلة أو قفل شاشة، فالقفل مش متاح.');
      return;
    }
    final bool ok = await Biometrics.authenticate(reason: 'نأكد إن البصمة شغالة');
    if (!ok) {
      if (mounted) _snack('البصمة مافتتحتش، القفل ماشتغلش.');
      return;
    }
    Store.prefs['lockEnabled'] = true;
    Store.prefs['lockAsked'] = true;
    await Store.savePrefs();
    if (mounted) setState(() => _lockOn = true);
  }

  void _snack(String s) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s), duration: const Duration(seconds: 5)));
  }

  Future<void> _error(String title, String message) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: <Widget>[
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(120, 48)),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('تمام'),
          ),
        ],
      ),
    );
  }

  Future<String?> _askPassword({required bool confirm}) {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) => PasswordDialog(confirm: confirm),
    );
  }

  Future<void> _export() async {
    final String? pw = await _askPassword(confirm: true);
    if (pw == null || !mounted) return;
    setState(() => _busy = 'بنجهّز النسخة ونشفّرها…');
    try {
      final Uint8List bytes = await BackupService.exportBytes(pw);
      if (!mounted) return;
      setState(() => _busy = null);
      final String stamp = DateTime.now().toIso8601String().substring(0, 10);
      final String name = 'awraqi-backup-$stamp.awraqi';
      final FileSaveLocation? loc = await getSaveLocation(suggestedName: name);
      if (loc == null) {
        if (mounted) _snack('اتلغى حفظ النسخة.');
        return;
      }
      final XFile out = XFile.fromData(bytes, mimeType: 'application/octet-stream', name: name);
      await out.saveTo(loc.path);
      if (!mounted) return;
      _snack('النسخة اتحفظت ($name). افتكر كلمة السر — مفيش طريقة نرجّعها.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = null);
      await _error('مش قادرين نعمل النسخة', 'حصلت مشكلة وانت بتجهيز الملف. جرّب تاني.');
    }
  }

  Future<void> _import() async {
    XFile? file;
    try {
      file = await openFile(acceptedTypeGroups: const <XTypeGroup>[XTypeGroup(label: 'كل الملفات')]);
    } catch (_) {
      if (mounted) _snack('مش قادر أفتح مدير الملفات.');
      return;
    }
    if (file == null || !mounted) return;
    final Uint8List bytes = await file.readAsBytes();
    if (!mounted) return;
    final String? pw = await _askPassword(confirm: false);
    if (pw == null || !mounted) return;

    setState(() => _busy = 'بنفتح النسخة…');
    BackupPreview preview;
    try {
      preview = await BackupService.read(bytes, pw);
    } on BackupException catch (e) {
      if (!mounted) return;
      setState(() => _busy = null);
      await _error('مش قادرين نفتح النسخة', e.message);
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = null);
      await _error('مش قادرين نفتح النسخة', 'الملف مش مقروء. مفيش حاجة اتغيّرت في بياناتك.');
      return;
    }
    if (!mounted) return;
    setState(() => _busy = null);

    final bool? replace = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) => RestoreDialog(preview: preview, currentCount: Store.docs.value.length),
    );
    if (replace == null || !mounted) return;

    setState(() => _busy = 'بنستعيد البيانات…');
    try {
      await BackupService.apply(preview, replace: replace);
      if (!mounted) return;
      setState(() => _busy = null);
      _snack(replace ? 'تم استبدال بياناتك بالنسخة.' : 'تم دمج المستندات الجديدة مع الموجودة.');
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = null);
      await _error('حصلت مشكلة', 'الاستعادة وقفت في النص. افتح التطبيق تاني وشوف بياناتك.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإعدادات'),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).pop()),
      ),
      body: Stack(
        children: <Widget>[
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
              children: <Widget>[
                Text('الأمان', style: T.h2),
                const SizedBox(height: 10),
                Material(
                  color: C.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(color: C.line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SwitchListTile(
                    value: _lockOn,
                    onChanged: (bool v) => _toggleLock(v),
                    activeThumbColor: C.gold,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    title: Text('قفل ببصمة', style: T.label),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        Biometrics.available
                            ? 'لما تفتح التطبيق هيطلب بصمة إيدك، أو رقم/نمط الموبايل.'
                            : 'الموبايل ده مش فيه بصمة مسجّلة، فالقفل مش متاح عليه.',
                        style: T.small.copyWith(fontSize: 14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Material(
                  color: C.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(color: C.line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    leading: const Icon(Icons.checklist_rtl, color: C.navy),
                    title: Text('أوراق كل بيت', style: T.label),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('قايمة الـ8 ورقات الأساسية، تضيف منها اللي عندك', style: T.small.copyWith(fontSize: 14)),
                    ),
                    trailing: const Icon(Icons.chevron_left, color: C.inkSoft),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (BuildContext context) => const TemplatesScreen(),
                    )),
                  ),
                ),
                const SizedBox(height: 12),
                Material(
                  color: C.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(color: C.line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    leading: const Icon(Icons.alarm, color: C.navy),
                    title: Text('ساعة التنبيه', style: T.label),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('بنفكرك الساعة ${hourLabel(_hour)} — لكل المستندات', style: T.small.copyWith(fontSize: 14)),
                    ),
                    trailing: const Icon(Icons.chevron_left, color: C.inkSoft),
                    onTap: _pickHour,
                  ),
                ),
                const SizedBox(height: 26),
                Text('النسخة الاحتياطية', style: T.h2),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: C.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: C.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'بتعمل ملف واحد فيه كل مستنداتك وصورك، مشفّر بكلمة سر انت اللي بتختارها. الملف ده ينفع تحفظه على الكمبيوتر أو تحمله على أي مكان، ومحدش يقدر يفتحه غيرك.',
                        style: T.body,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'كلمة السر مش بتتخزن في التطبيق ولا في أي مكان — لو نسيتها، الملف مش هيتفتح. اكتبها في مكان آمن.',
                        style: T.small.copyWith(color: C.inkSoft),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _busy == null ? _export : null,
                        icon: const Icon(Icons.lock_outline),
                        label: const Text('اعمل نسخة مشفرة'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _busy == null ? _import : null,
                        icon: const Icon(Icons.restore),
                        label: const Text('استرجع من نسخة'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                Text('الخصوصية', style: T.h2),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: C.navy,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _privacyLine('مفيش إنترنت خالص في التطبيق — مش قادر يبعت ولا يجيب أي حاجة.'),
                      _privacyLine('مفيش حساب ولا تسجيل ولا إعلانات ولا تتبع.'),
                      _privacyLine('الصور والبيانات جوه مساحة التطبيق الخاصة، مش في معرض الصور.'),
                      _privacyLine('النسخ الاحتياطي بتاع جوجل متوقف، فالصور مش بتترفع لحسابك.'),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                Text('عن التطبيق', style: T.h2),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: C.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: C.line),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(Icons.info_outline, color: C.inkSoft),
                      const SizedBox(width: 10),
                      Text('أوراقي — الإصدار 0.2.0', style: T.body),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_busy != null)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.35),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(18)),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const CircularProgressIndicator(color: C.navy),
                        const SizedBox(height: 16),
                        Text(_busy!, style: T.body),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _privacyLine(String s) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.only(top: 7, left: 8),
              child: Icon(Icons.circle, size: 6, color: C.gold),
            ),
            Expanded(child: Text(s, style: T.small.copyWith(color: C.cream.withValues(alpha: 0.88), fontSize: 15))),
          ],
        ),
      );
}

class PasswordDialog extends StatefulWidget {
  const PasswordDialog({required this.confirm});
  final bool confirm;

  @override
  State<PasswordDialog> createState() => PasswordDialogState();
}

class PasswordDialogState extends State<PasswordDialog> {
  final TextEditingController _a = TextEditingController();
  final TextEditingController _b = TextEditingController();
  String? _error;
  bool _hide = true;

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  void _submit() {
    final String a = _a.text;
    if (a.length < 8) {
      setState(() => _error = 'كلمة السر لازم 8 حروف أو أرقام على الأقل.');
      return;
    }
    if (widget.confirm && a != _b.text) {
      setState(() => _error = 'كلمتين السر مش زي بعض.');
      return;
    }
    Navigator.of(context).pop(a);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.confirm ? 'كلمة سر النسخة' : 'كلمة سر النسخة'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            widget.confirm
                ? 'اختار كلمة سر للنسخة. مش هتتخزن في التطبيق، ومفيش طريقة نرجّعها لو نسيتها.'
                : 'اكتب كلمة السر اللي عملت بيها النسخة.',
            style: T.small,
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _a,
            obscureText: _hide,
            autofocus: true,
            style: T.body,
            decoration: InputDecoration(
              hintText: 'كلمة السر',
              suffixIcon: IconButton(
                icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _hide = !_hide),
              ),
            ),
          ),
          if (widget.confirm) ...<Widget>[
            const SizedBox(height: 10),
            TextField(
              controller: _b,
              obscureText: _hide,
              style: T.body,
              decoration: const InputDecoration(hintText: 'اكتبها تاني'),
            ),
          ],
          if (_error != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(_error!, style: T.small.copyWith(color: C.red)),
          ],
        ],
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('إلغاء')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(110, 48)),
          onPressed: _submit,
          child: Text(widget.confirm ? 'اعمل النسخة' : 'افتح النسخة'),
        ),
      ],
    );
  }
}

class RestoreDialog extends StatefulWidget {
  const RestoreDialog({required this.preview, required this.currentCount});
  final BackupPreview preview;
  final int currentCount;

  @override
  State<RestoreDialog> createState() => RestoreDialogState();
}

class RestoreDialogState extends State<RestoreDialog> {
  bool _replace = true;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('النسخة اتفتحت'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'النسخة فيها ${countDocs(widget.preview.docs.length)} و${countImages(widget.preview.imageCount)}، اتعملت في ${arabicDate(widget.preview.createdAt)}.',
              style: T.body,
            ),
            const SizedBox(height: 16),
            Text('عايز تعمل إيه؟', style: T.label),
            const SizedBox(height: 6),
            RadioListTile<bool>(
              value: true,
              groupValue: _replace,
              onChanged: (bool? v) => setState(() => _replace = true),
              contentPadding: EdgeInsets.zero,
              title: Text('استبدال كل البيانات', style: T.label),
              subtitle: Text('هيتمسح اللي في التطبيق دلوقتي (${countDocs(widget.currentCount)}) ويتحط مكانه اللي في النسخة.', style: T.small),
            ),
            RadioListTile<bool>(
              value: false,
              groupValue: _replace,
              onChanged: (bool? v) => setState(() => _replace = false),
              contentPadding: EdgeInsets.zero,
              title: Text('دمج مع الموجود', style: T.label),
              subtitle: Text('المستندات اللي في النسخة هتتضاف، واللي موجود عندك هيفضل زي ما هو.', style: T.small),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('إلغاء')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(130, 48)),
          onPressed: () => Navigator.of(context).pop(_replace),
          child: Text(_replace ? 'استبدل الكل' : 'ادمج'),
        ),
      ],
    );
  }
}
