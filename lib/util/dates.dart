import 'package:flutter/material.dart';

import '../theme.dart';

const List<String> kMonths = <String>[
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

String arabicDate(DateTime d) => '${d.day} ${kMonths[d.month - 1]} ${d.year}';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

int daysLeft(DateTime expiry) => dateOnly(expiry).difference(dateOnly(DateTime.now())).inDays;

/// جملة عربية سليمة لعدد الأيام المتبقية.
String daysLabel(int days) {
  if (days < 0) {
    final int a = -days;
    if (a == 1) return 'منتهي منذ يوم';
    if (a == 2) return 'منتهي منذ يومين';
    if (a <= 10) return 'منتهي منذ $a أيام';
    if (a < 60) return 'منتهي منذ $a يوم';
    final int m = (a / 30).round();
    if (m == 1) return 'منتهي منذ شهر';
    if (m == 2) return 'منتهي منذ شهرين';
    if (m <= 10) return 'منتهي منذ $m شهور';
    return 'منتهي منذ $m شهر';
  }
  if (days == 0) return 'بينتهي النهاردة';
  if (days == 1) return 'فاضل يوم';
  if (days == 2) return 'فاضل يومين';
  if (days <= 10) return 'فاضل $days أيام';
  if (days < 60) return 'فاضل $days يوم';
  final int months = (days / 30).round();
  if (months == 1) return 'فاضل شهر';
  if (months == 2) return 'فاضل شهرين';
  if (months <= 10) return 'فاضل $months شهور';
  return 'فاضل $months شهر';
}

Color statusColor(int days) {
  if (days <= 7) return C.red;
  if (days <= 30) return C.orange;
  return C.green;
}

Color statusBg(int days) {
  if (days <= 7) return C.redBg;
  if (days <= 30) return C.orangeBg;
  return C.greenBg;
}

String statusTitle(int days) {
  if (days < 0) return 'منتهي';
  if (days == 0) return 'بينتهي النهاردة';
  if (days <= 7) return 'قرب يخلص';
  if (days <= 30) return 'فاضل شهر';
  return 'تمام';
}

/// تطبيع الحروف العربية عشان البحث يلاقي "احمد" و"أحمد" و"فاطمه" و"فاطمة".
String normalizeArabic(String s) {
  String t = s;
  const Map<String, String> rep = <String, String>{
    'أ': 'ا', 'إ': 'ا', 'آ': 'ا', 'ٱ': 'ا',
    'ى': 'ي', 'ئ': 'ي', 'ؤ': 'و', 'ة': 'ه', 'ﻻ': 'لا',
  };
  rep.forEach((String k, String v) {
    t = t.replaceAll(k, v);
  });
  t = t.replaceAll(RegExp(r'[\u064B-\u0652\u0670\u0640]'), '');
  return t.trim().toLowerCase();
}

/// عدّ المستندات بالعربي المصري.
String countDocs(int n) {
  if (n <= 0) return 'مفيش مستندات';
  if (n == 1) return 'مستند واحد';
  if (n == 2) return 'مستندين';
  if (n <= 10) return '$n مستندات';
  return '$n مستند';
}

/// عدّ الصور بالعربي المصري.
String countImages(int n) {
  if (n <= 0) return 'مفيش صور';
  if (n == 1) return 'صورة واحدة';
  if (n == 2) return 'صورتين';
  if (n <= 10) return '$n صور';
  return '$n صورة';
}
