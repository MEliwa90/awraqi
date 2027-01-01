import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/store.dart';
import '../models/document.dart';
import '../services/ocr_service.dart';
import '../services/reminders.dart';
import '../theme.dart';
import '../util/date_parse.dart';
import '../util/dates.dart';
import '../widgets/ocr_candidates_card.dart';

class DocumentFormScreen extends StatefulWidget {
  final Doc? doc;

  /// للاختبارات البصرية بس: تواريخ جاهزة بدل تشغيل OCR.
  @visibleForTesting
  final List<DateCandidate>? debugCandidates;

  /// بتيجي من «أوراق كل بيت»: اسم ونوع جاهزين.
  final String? prefillName;
  final String? prefillCategory;
  final String? templateId;

  const DocumentFormScreen({
    super.key,
    this.doc,
    this.debugCandidates,
    this.prefillName,
    this.prefillCategory,
    this.templateId,
  });

  @override
  State<DocumentFormScreen> createState() => _DocumentFormScreenState();
}

class _DocumentFormScreenState extends State<DocumentFormScreen> {
  late final String _id;
  late final TextEditingController _name;
  late final TextEditingController _owner;
  late String _cat;
  DateTime? _expiry;
  late List<String> _images;
  bool _saved = false;
  bool _working = false;
  bool _scanning = false;
  bool _ocrRan = false;
  List<DateCandidate> _candidates = <DateCandidate>[];

  bool get _isEdit => widget.doc != null;

  @override
  void initState() {
    super.initState();
    final Doc? d = widget.doc;
    _id = d?.id ?? Store.newId();
    _name = TextEditingController(text: d?.name ?? widget.prefillName ?? '');
    _owner = TextEditingController(text: d?.owner ?? '');
    _cat = d?.categoryId ?? widget.prefillCategory ?? kCategories.first.id;
    _expiry = d?.expiry;
    _images = List<String>.from(d?.images ?? <String>[]);
    if (widget.debugCandidates != null) {
      _candidates = widget.debugCandidates!;
      _ocrRan = true;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _owner.dispose();
    super.dispose();
  }

  void _snack(String s) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }

  Future<void> _pick(ImageSource source) async {
    if (_working) return;
    setState(() => _working = true);
    try {
      final XFile? x = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 82,
      );
      if (x == null) {
        if (mounted) setState(() => _working = false);
        return;
      }
      final Directory dir = Store.dirFor(_id);
      if (!await dir.exists()) await dir.create(recursive: true);
      final String fileName = 'img_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(x.path).copy('${dir.path}/$fileName');
      if (mounted) {
        setState(() {
          _images.add(fileName);
          _working = false;
        });
      }
      if (_expiry == null && _candidates.isEmpty) {
        unawaited(_scanForDate('${dir.path}/$fileName'));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _working = false);
        _snack('مش عارف أفتح الكاميرا. جرّب تختار من المعرض.');
      }
    }
  }

  Future<void> _scanForDate(String path) async {
    if (mounted) setState(() => _scanning = true);
    final List<DateCandidate> found = await OcrService.datesFromImage(path);
    if (!mounted) return;
    setState(() {
      _scanning = false;
      _ocrRan = true;
      _candidates = found;
    });
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _expiry ?? DateTime(now.year + 1, now.month, now.day),
      firstDate: DateTime(1990),
      lastDate: DateTime(2100),
      locale: const Locale('ar'),
      helpText: 'تاريخ انتهاء المستند',
      cancelText: 'إلغاء',
      confirmText: 'تمام',
    );
    if (picked != null && mounted) setState(() => _expiry = picked);
  }

  Future<void> _cancel() async {
    if (!_isEdit && !_saved) {
      try {
        final Directory dir = Store.dirFor(_id);
        if (await dir.exists()) await dir.delete(recursive: true);
      } catch (_) {}
    }
    if (mounted) Navigator.of(context).pop(false);
  }

  Future<void> _save() async {
    // إضافة سريعة: لو الاسم فاضي بنستخدم اسم النوع، فمش لازم يكتب حاجة.
    final String typed = _name.text.trim();
    final String name = typed.isEmpty ? categoryById(_cat).label : typed;
    if (_expiry == null) {
      _snack('اختار تاريخ الانتهاء.');
      return;
    }
    final Doc d = widget.doc ??
        Doc(
          id: _id,
          nid: Store.nextNid(),
          name: name,
          categoryId: _cat,
          owner: _owner.text.trim(),
          templateId: widget.templateId ?? '',
          expiry: _expiry!,
          images: <String>[],
        );
    d.name = name;
    d.categoryId = _cat;
    d.owner = _owner.text.trim();
    d.expiry = _expiry!;
    d.images = List<String>.from(_images);
    await Store.upsert(d);
    if (widget.templateId != null) {
      final dynamic stored = Store.prefs['templatesDone'];
      final Set<String> done = <String>{
        if (stored is List) ...stored.map((dynamic e) => e.toString()),
      }..add(widget.templateId!);
      Store.prefs['templatesDone'] = done.toList();
      await Store.savePrefs();
    }
    await Reminders.syncAll(Store.docs.value);
    _saved = true;
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'تعديل المستند' : 'مستند جديد'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _cancel,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
          children: <Widget>[
            _label('صور المستند'),
            const SizedBox(height: 10),
            _photos(),
            if (_scanning || _candidates.isNotEmpty || _ocrRan) ...<Widget>[
              const SizedBox(height: 14),
              _ocrBlock(),
            ],
            const SizedBox(height: 24),
            _label('اسم المستند'),
            const SizedBox(height: 8),
            TextField(
              controller: _name,
              style: T.body,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(hintText: 'مثال: رخصة القيادة، بطاقة الرقم القومي، عقد الشقة'),
            ),
            const SizedBox(height: 24),
            _label('النوع'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kCategories.map((DocCategory c) {
                final bool sel = _cat == c.id;
                return ChoiceChip(
                  label: Text(
                    c.label,
                    style: TextStyle(
                      fontFamily: 'PlexArabic',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: sel ? C.cream : C.ink,
                    ),
                  ),
                  selected: sel,
                  onSelected: (_) => setState(() => _cat = c.id),
                  showCheckmark: false,
                  backgroundColor: C.card,
                  selectedColor: C.navy,
                  side: BorderSide(color: sel ? C.navy : C.line),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            _label('صاحب المستند (اختياري)'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: <String>['أنا', 'زوجتي', 'ابني', 'ابنتي'].map((String s) {
                final bool sel = _owner.text.trim() == s;
                return ChoiceChip(
                  label: Text(
                    s,
                    style: TextStyle(
                      fontFamily: 'PlexArabic',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: sel ? C.cream : C.ink,
                    ),
                  ),
                  selected: sel,
                  onSelected: (_) => setState(() => _owner.text = s),
                  showCheckmark: false,
                  backgroundColor: C.card,
                  selectedColor: C.navy,
                  side: BorderSide(color: sel ? C.navy : C.line),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _owner,
              style: T.body,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(hintText: 'أو اكتب الاسم: مثال ماما، محمد، جدو'),
            ),
            const SizedBox(height: 24),
            _label('تاريخ الانتهاء'),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
                decoration: BoxDecoration(
                  color: C.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _expiry == null ? C.line : C.gold, width: _expiry == null ? 1 : 1.6),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(Icons.event_outlined, color: C.navy),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _expiry == null ? 'اختار التاريخ من التقويم' : arabicDate(_expiry!),
                        style: _expiry == null ? T.body.copyWith(color: C.inkSoft) : T.body.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (_expiry != null)
                      Text(daysLabel(daysLeft(_expiry!)), style: T.small.copyWith(color: statusColor(daysLeft(_expiry!)))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'هنحسب التنبيهات من التاريخ ده: قبل الانتهاء بشهر، بأسبوع، بيوم، ويوم الانتهاء نفسه.',
              style: T.small,
            ),
            const SizedBox(height: 30),
            FilledButton(
              onPressed: _save,
              child: Text(_isEdit ? 'احفظ التعديلات' : 'احفظ المستند'),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _photos() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (_images.isNotEmpty)
          SizedBox(
            height: 120,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _images.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (BuildContext context, int i) {
                return Stack(
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(
                        File(Store.imagePath(_id, _images[i])),
                        width: 120,
                        height: 120,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 120,
                          height: 120,
                          color: C.card,
                          child: const Icon(Icons.broken_image_outlined, color: C.inkSoft),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      left: 4,
                      child: GestureDetector(
                        onTap: () => setState(() => _images.removeAt(i)),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(color: C.navy, shape: BoxShape.circle),
                          child: const Icon(Icons.close, size: 16, color: C.cream),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        if (_images.isNotEmpty) const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _working ? null : () => _pick(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('صوّر'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _working ? null : () => _pick(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('من المعرض'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _images.isEmpty
              ? 'صوّر وش المستند، ولو ليه ضهر (زي البطاقة) صوّره كمان.'
              : '${_images.length} صورة. تقدر تضيف صورة تانية لو المستند ليه ضهر.',
          style: T.small,
        ),
      ],
    );
  }

  Widget _label(String s) => Text(s, style: T.label);

  Widget _ocrBlock() {
    if (_scanning) {
      return Row(
        children: <Widget>[
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: C.gold),
          ),
          const SizedBox(width: 10),
          Text('بندوّر على تاريخ في الصورة…', style: T.small),
        ],
      );
    }
    if (_candidates.isEmpty) {
      return Row(
        children: <Widget>[
          const Icon(Icons.info_outline, size: 18, color: C.inkSoft),
          const SizedBox(width: 8),
          Expanded(
            child: Text('مقدرناش نقرا تاريخ من الصورة — اكتب تاريخ الانتهاء تحت بنفسك.', style: T.small),
          ),
        ],
      );
    }
    return OcrCandidatesCard(
      candidates: _candidates,
      selected: _expiry,
      onPick: (DateTime d) => setState(() => _expiry = d),
    );
  }
}
