import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../data/store.dart';
import '../models/document.dart';
import 'reminders.dart';
import 'vault_archive.dart';

/// النسخة اللي اتقرت من ملف، قبل ما نلمس أي بيانات.
class BackupPreview {
  BackupPreview({required this.docs, required this.images, required this.createdAt});
  final List<Doc> docs;
  final Map<String, Map<String, List<int>>> images;
  final DateTime createdAt;

  int get imageCount => images.values.fold<int>(0, (int sum, Map<String, List<int>> m) => sum + m.length);
}

class BackupService {
  /// بيعمل ملف النسخة الاحتياطية كامل (بيانات + صور) مشفر.
  static Future<Uint8List> exportBytes(String password) async {
    final Map<String, List<int>> files = <String, List<int>>{};
    final String manifest = jsonEncode(<String, dynamic>{
      'app': 'awraqi',
      'version': 1,
      'createdAt': DateTime.now().toIso8601String(),
      'docs': Store.docs.value.map((Doc d) => d.toJson()).toList(),
    });
    files['documents.json'] = utf8.encode(manifest);

    for (final Doc d in Store.docs.value) {
      for (final String img in d.images) {
        final File f = File(Store.imagePath(d.id, img));
        if (await f.exists()) {
          files['docs/${d.id}/$img'] = await f.readAsBytes();
        }
      }
    }

    final Uint8List zipBytes = VaultArchive.pack(files);
    return VaultArchive.seal(zipBytes, password);
  }

  /// بيفتح الملف ويفك تشفيره ويقرا محتواه، من غير ما يغيّر أي حاجة في البيانات.
  static Future<BackupPreview> read(Uint8List fileBytes, String password) async {
    final Uint8List zipBytes = await VaultArchive.open(fileBytes, password);
    Map<String, List<int>> files;
    try {
      files = VaultArchive.unpack(zipBytes);
    } catch (_) {
      throw BackupException('الملف مفتوح بكلمة السر، بس محتواه تالف. مفيش حاجة اتغيّرت.');
    }
    final List<int>? manifestBytes = files['documents.json'];
    if (manifestBytes == null) {
      throw BackupException('الملف مش فيه بيانات مستندات. مفيش حاجة اتغيّرت.');
    }
    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(manifestBytes));
    } catch (_) {
      throw BackupException('بيانات النسخة تالفة. مفيش حاجة اتغيّرت.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw BackupException('بيانات النسخة تالفة. مفيش حاجة اتغيّرت.');
    }
    final List<Doc> docs = <Doc>[];
    final dynamic rawDocs = decoded['docs'];
    if (rawDocs is List) {
      for (final dynamic item in rawDocs) {
        if (item is Map<String, dynamic>) {
          final Doc d = Doc.fromJson(item);
          if (d.id.isNotEmpty) docs.add(d);
        }
      }
    }
    final Map<String, Map<String, List<int>>> images = <String, Map<String, List<int>>>{};
    files.forEach((String name, List<int> bytes) {
      if (!name.startsWith('docs/')) return;
      final List<String> parts = name.split('/');
      if (parts.length < 3) return;
      images.putIfAbsent(parts[1], () => <String, List<int>>{})[parts[2]] = bytes;
    });
    DateTime created = DateTime.now();
    final dynamic c = decoded['createdAt'];
    if (c is String) created = DateTime.tryParse(c) ?? created;

    return BackupPreview(docs: docs, images: images, createdAt: created);
  }

  /// بيكتب النسخة على الجهاز. لازم المستخدم يكون وافق قبل النداء ده.
  static Future<void> apply(BackupPreview p, {required bool replace}) async {
    if (replace) {
      for (final Doc d in Store.docs.value) {
        try {
          final Directory dir = Store.dirFor(d.id);
          if (await dir.exists()) await dir.delete(recursive: true);
        } catch (_) {}
      }
      Store.docs.value = List<Doc>.from(p.docs);
    } else {
      final Set<String> existing = Store.docs.value.map((Doc d) => d.id).toSet();
      final List<Doc> merged = List<Doc>.from(Store.docs.value);
      int nid = Store.nextNid();
      for (final Doc d in p.docs) {
        if (existing.contains(d.id)) continue;
        // ترقيم جديد عشان تنبيهات المستندات المستوردة متتصادمش مع الموجود.
        final Doc copy = Doc(
          id: d.id,
          nid: nid++,
          name: d.name,
          categoryId: d.categoryId,
          owner: d.owner,
          expiry: d.expiry,
          images: List<String>.from(d.images),
          createdAt: d.createdAt,
        );
        merged.add(copy);
      }
      Store.docs.value = merged;
    }

    for (final MapEntry<String, Map<String, List<int>>> entry in p.images.entries) {
      final Directory dir = Store.dirFor(entry.key);
      if (!await dir.exists()) await dir.create(recursive: true);
      for (final MapEntry<String, List<int>> f in entry.value.entries) {
        await File('${dir.path}/${f.key}').writeAsBytes(f.value, flush: true);
      }
    }

    await Store.persist();
    await Reminders.syncAll(Store.docs.value);
  }
}
