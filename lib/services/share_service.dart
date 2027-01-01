import 'package:flutter/services.dart';

import '../data/store.dart';
import '../models/document.dart';

/// مشاركة ورقة واحدة بس: صورها بتطلع من مخزن التطبيق برابط مؤقت للقراءة،
/// من غير نسخ في معرض الموبايل ولا فتح باقي الخزنة.
class ShareService {
  static const MethodChannel _ch = MethodChannel('com.eliwa.awraqi/share');

  static Future<bool> shareDoc(Doc d) async {
    if (d.images.isEmpty) return false;
    final List<String> paths = d.images
        .map((String f) => '${Store.dirFor(d.id).path}/$f')
        .toList();
    final String owner = d.owner.trim().isEmpty ? '' : ' — بتاعة ${d.owner.trim()}';
    final String text = '«${d.name}»${owner}\nمن أوراقي';
    try {
      final bool? ok = await _ch.invokeMethod<bool>('shareFiles', <String, dynamic>{
        'paths': paths,
        'text': text,
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}
