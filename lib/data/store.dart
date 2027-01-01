import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/document.dart';

/// كل حاجة محفوظة جوه مساحة التطبيق الخاصة (مش في معرض الصور، ومفيش سيرفر).
class Store {
  static final ValueNotifier<List<Doc>> docs = ValueNotifier<List<Doc>>(<Doc>[]);
  static final Map<String, dynamic> prefs = <String, dynamic>{};
  static late Directory root;
  static File? _file;

  static Future<void> init() async {
    final Directory base = await getApplicationDocumentsDirectory();
    root = Directory('${base.path}/awraqi');
    if (!await root.exists()) {
      await root.create(recursive: true);
    }
    _file = File('${root.path}/documents.json');
    if (await _file!.exists()) {
      try {
        final dynamic raw = jsonDecode(await _file!.readAsString());
        if (raw is List) {
          docs.value = raw
              .whereType<Map<String, dynamic>>()
              .map(Doc.fromJson)
              .where((Doc d) => d.id.isNotEmpty)
              .toList();
        }
      } catch (_) {
        docs.value = <Doc>[];
      }
    }
    final File pf = File('${root.path}/prefs.json');
    if (await pf.exists()) {
      try {
        final dynamic raw = jsonDecode(await pf.readAsString());
        if (raw is Map<String, dynamic>) prefs.addAll(raw);
      } catch (_) {}
    }
  }

  static Future<void> savePrefs() async {
    try {
      final File pf = File('${root.path}/prefs.json');
      await pf.writeAsString(jsonEncode(prefs), flush: true);
    } catch (_) {}
  }

  static Future<void> persist() async {
    final List<Map<String, dynamic>> list = docs.value.map((Doc d) => d.toJson()).toList();
    final File tmp = File('${root.path}/documents.tmp');
    await tmp.writeAsString(jsonEncode(list), flush: true);
    await tmp.rename('${root.path}/documents.json');
  }

  static Doc? byId(String id) {
    for (final Doc d in docs.value) {
      if (d.id == id) return d;
    }
    return null;
  }

  static int nextNid() {
    int m = 0;
    for (final Doc d in docs.value) {
      if (d.nid > m) m = d.nid;
    }
    return m + 1;
  }

  static String newId() => '${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(99999)}';

  static Directory dirFor(String id) => Directory('${root.path}/docs/$id');

  static String imagePath(String docId, String fileName) => '${dirFor(docId).path}/$fileName';

  static Future<void> upsert(Doc d) async {
    final List<Doc> list = List<Doc>.from(docs.value);
    final int i = list.indexWhere((Doc x) => x.id == d.id);
    if (i >= 0) {
      list[i] = d;
    } else {
      list.add(d);
    }
    docs.value = list;
    await persist();
  }

  static Future<void> remove(String id) async {
    docs.value = docs.value.where((Doc d) => d.id != id).toList();
    await persist();
    try {
      final Directory dir = dirFor(id);
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {}
  }
}
