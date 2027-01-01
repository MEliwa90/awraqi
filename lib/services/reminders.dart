import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/document.dart';

/// جسر التنبيهات: Flutter بيحسب المواعيد، وAndroid بيربطها بـ AlarmManager بالظبط.
class Reminders {
  static const MethodChannel _ch = MethodChannel('com.eliwa.awraqi/alarms');

  /// المواعيد: 30 يوم، 7 أيام، يوم واحد، ويوم الانتهاء نفسه — الساعة 9 الصبح.
  static List<Map<String, dynamic>> payload(List<Doc> docs) {
    final List<Map<String, dynamic>> out = <Map<String, dynamic>>[];
    final DateTime now = DateTime.now();
    const List<int> stages = <int>[30, 7, 1, 0];
    for (final Doc d in docs) {
      final DateTime exp = DateTime(d.expiry.year, d.expiry.month, d.expiry.day, 9, 0);
      for (int i = 0; i < stages.length; i++) {
        final DateTime when = exp.subtract(Duration(days: stages[i]));
        if (!when.isAfter(now)) continue;
        out.add(<String, dynamic>{
          'id': d.nid * 10 + i,
          'time': when.millisecondsSinceEpoch,
          'title': _title(d, stages[i]),
          'body': _body(d),
          'docId': d.id,
        });
      }
    }
    return out;
  }

  static String _title(Doc d, int stage) {
    switch (stage) {
      case 30:
        return 'فاضل شهر على انتهاء «${d.name}»';
      case 7:
        return 'فاضل أسبوع على انتهاء «${d.name}»';
      case 1:
        return 'فاضل يوم واحد على انتهاء «${d.name}»';
      default:
        return '«${d.name}» بينتهي النهاردة';
    }
  }

  static String _body(Doc d) {
    final String owner = d.owner.trim().isEmpty ? '' : ' • بتاعة ${d.owner.trim()}';
    return '${d.category.label}$owner — اضغط تفتح المستند';
  }

  static Future<int> syncAll(List<Doc> docs) async {
    try {
      final int? n = await _ch.invokeMethod<int>('sync', <String, dynamic>{'json': jsonEncode(payload(docs))});
      return n ?? 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> test() async {
    try {
      await _ch.invokeMethod('test', <String, dynamic>{'seconds': 60});
    } catch (_) {}
  }

  static Future<bool> isIgnoringBattery() async {
    try {
      return await _ch.invokeMethod<bool>('isIgnoringBattery') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> requestBattery() async {
    try {
      await _ch.invokeMethod('requestBattery');
    } catch (_) {}
  }

  static Future<void> requestNotifications() async {
    try {
      await _ch.invokeMethod('requestNotifications');
    } catch (_) {}
  }

  static Future<String?> pendingDoc() async {
    try {
      return await _ch.invokeMethod<String>('pendingDoc');
    } catch (_) {
      return null;
    }
  }

  static void onOpened(Future<dynamic> Function(MethodCall) handler) {
    _ch.setMethodCallHandler(handler);
  }
}
