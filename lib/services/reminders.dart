import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/document.dart';

/// تنبيه واحد فات من غير ما صاحبه يشوفه.
class MissedReminder {
  const MissedReminder(this.doc, this.stage, this.when);
  final Doc doc;
  final int stage;
  final DateTime when;
}

/// جسر التنبيهات: Flutter بيحسب المواعيد، وAndroid بيربطها بـ AlarmManager بالظبط.
class Reminders {
  static const MethodChannel _ch = MethodChannel('com.eliwa.awraqi/alarms');

  /// المواعيد: 90 يوم، 30 يوم، 7 أيام، يوم واحد، ويوم الانتهاء نفسه.
  static const List<int> stages = <int>[90, 30, 7, 1, 0];

  /// ساعة التنبيه — بيختارها المستخدم من الإعدادات، والافتراضي ٩ الصبح.
  static int hour = 9;

  static DateTime whenFor(Doc d, int stage) {
    final DateTime exp = DateTime(d.expiry.year, d.expiry.month, d.expiry.day, hour, 0);
    return exp.subtract(Duration(days: stage));
  }

  static String seenKey(Doc d, int stage) => '${d.id}:$stage';

  static List<Map<String, dynamic>> payload(List<Doc> docs) {
    final List<Map<String, dynamic>> out = <Map<String, dynamic>>[];
    final DateTime now = DateTime.now();
    for (final Doc d in docs) {
      for (int i = 0; i < stages.length; i++) {
        final DateTime when = whenFor(d, stages[i]);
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

  /// التنبيهات اللي موعدها عدّى خلال آخر ٤٥ يوم ومحدش شافها.
  /// مش بنبعت تنبيهات وقت الفتح — دي بس قايمة بتظهر في الرئيسية.
  static List<MissedReminder> missed(List<Doc> docs, Set<String> seen, {DateTime? now}) {
    final DateTime current = now ?? DateTime.now();
    // مستند واحد = سطر واحد بس: بناخد أقرب تنبيه فات ليه.
    final Map<String, MissedReminder> latest = <String, MissedReminder>{};
    for (final Doc d in docs) {
      for (final int stage in stages) {
        final DateTime when = whenFor(d, stage);
        if (when.isAfter(current)) continue;
        if (current.difference(when).inDays > 45) continue;
        if (seen.contains(seenKey(d, stage))) continue;
        final MissedReminder? prev = latest[d.id];
        if (prev == null || when.isAfter(prev.when)) {
          latest[d.id] = MissedReminder(d, stage, when);
        }
      }
    }
    final List<MissedReminder> out = latest.values.toList();
    out.sort((MissedReminder a, MissedReminder b) => b.when.compareTo(a.when));
    return out;
  }

  static String _title(Doc d, int stage) {
    switch (stage) {
      case 90:
        return 'فاضل ٣ شهور على انتهاء «${d.name}»';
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
