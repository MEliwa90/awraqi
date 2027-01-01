import 'dates.dart';

/// تاريخ مرشح اتقرا من صورة المستند.
class DateCandidate {
  const DateCandidate({
    required this.date,
    required this.raw,
    required this.score,
    this.likely = false,
  });

  final DateTime date;

  /// النص الأصلي اللي التاريخ اتقرا منه، زي ما هو (بأرقامه العربية لو كانت عربية).
  final String raw;

  final int score;

  /// أقرب تاريخ يكون هو تاريخ الانتهاء (تلميح بصري بس، مبيتحفظش لوحده).
  final bool likely;

  String get key => '${date.year}-${date.month}-${date.day}';
}

/// تحويل الأرقام العربية الهندية (٠١٢) والفارسية (۰۱۲) لأرقام عادية.
String normalizeDigits(String input) {
  final StringBuffer out = StringBuffer();
  for (final int r in input.runes) {
    if (r >= 0x0660 && r <= 0x0669) {
      out.writeCharCode(0x30 + (r - 0x0660));
    } else if (r >= 0x06F0 && r <= 0x06F9) {
      out.writeCharCode(0x30 + (r - 0x06F0));
    } else {
      out.writeCharCode(r);
    }
  }
  return out.toString();
}

const Map<String, int> _monthNames = <String, int>{
  'يناير': 1, 'فبراير': 2, 'مارس': 3, 'ابريل': 4, 'أبريل': 4,
  'مايو': 5, 'يونيو': 6, 'يوليو': 7, 'اغسطس': 8, 'أغسطس': 8,
  'سبتمبر': 9, 'اكتوبر': 10, 'أكتوبر': 10, 'نوفمبر': 11, 'ديسمبر': 12,
  'january': 1, 'february': 2, 'march': 3, 'april': 4, 'may': 5, 'june': 6,
  'july': 7, 'august': 8, 'september': 9, 'october': 10, 'november': 11, 'december': 12,
};

final RegExp _ymd = RegExp(r'(?<!\d)(\d{4})\s*[-/.]\s*(\d{1,2})\s*[-/.]\s*(\d{1,2})(?!\d)');
final RegExp _dmy = RegExp(r'(?<!\d)(\d{1,2})\s*[-/.]\s*(\d{1,2})\s*[-/.]\s*(\d{2,4})(?!\d)');
final RegExp _dMonthY = RegExp(r'(?<!\d)(\d{1,2})\s+([^\d\s]{3,12})\s+(\d{4})(?!\d)');
final RegExp _monthY = RegExp(r'([^\d\s]{3,12})\s+(\d{4})(?!\d)');
final RegExp _monthYearNum = RegExp(r'(?<![\d/])(\d{1,2})\s*/\s*(\d{4})(?![\d/])');

DateTime? _safe(int y, int m, int d) {
  if (m < 1 || m > 12 || d < 1 || d > 31) return null;
  if (y < 1950 || y > 2100) return null;
  final DateTime dt = DateTime(y, m, d);
  if (dt.year != y || dt.month != m || dt.day != d) return null;
  return dt;
}

int _fixYear(int y) {
  if (y >= 100) return y;
  return y < 70 ? 2000 + y : 1900 + y;
}

/// استخراج كل التواريخ اللي ممكن تكون في نص، مرتبة بالأقرب لاحتمال إنها تاريخ انتهاء.
List<DateCandidate> extractDateCandidates(String text) {
  final List<String> lines = text
      .split(RegExp(r'[\n\r]+'))
      .map((String l) => l.trim())
      .where((String l) => l.isNotEmpty)
      .toList();
  if (lines.isEmpty) return <DateCandidate>[];

  final Map<String, DateCandidate> best = <String, DateCandidate>{};

  void offer(DateTime? date, String raw, String context) {
    if (date == null) return;
    final int score = _score(date, raw, context);
    final DateCandidate c = DateCandidate(date: date, raw: raw, score: score);
    final DateCandidate? prev = best[c.key];
    if (prev == null || c.score > prev.score) best[c.key] = c;
  }

  for (int i = 0; i < lines.length; i++) {
    final String raw = lines[i];
    final String context = normalizeArabic('${i > 0 ? lines[i - 1] : ''} $raw');
    final String norm = normalizeDigits(raw);
    final String normArabic = normalizeArabic(norm);

    for (final RegExpMatch m in _ymd.allMatches(norm)) {
      offer(_safe(int.parse(m.group(1)!), int.parse(m.group(2)!), int.parse(m.group(3)!)), raw, context);
    }
    for (final RegExpMatch m in _dmy.allMatches(norm)) {
      int a = int.parse(m.group(1)!);
      int b = int.parse(m.group(2)!);
      final int y = _fixYear(int.parse(m.group(3)!));
      if (a > 12 && b <= 12) {
        offer(_safe(y, b, a), raw, context);
      } else if (b > 12 && a <= 12) {
        offer(_safe(y, a, b), raw, context);
      } else {
        // المصري المتعارف عليه: يوم/شهر/سنة
        offer(_safe(y, b, a), raw, context);
      }
    }
    for (final RegExpMatch m in _dMonthY.allMatches(normArabic)) {
      final int? month = _monthNames[m.group(2)!];
      if (month != null) {
        offer(_safe(int.parse(m.group(3)!), month, int.parse(m.group(1)!)), raw, context);
      }
    }
    for (final RegExpMatch m in _monthY.allMatches(normArabic)) {
      final int? month = _monthNames[m.group(1)!];
      if (month != null) {
        offer(_safe(int.parse(m.group(2)!), month, 1), raw, context);
      }
    }
    for (final RegExpMatch m in _monthYearNum.allMatches(norm)) {
      offer(_safe(int.parse(m.group(2)!), int.parse(m.group(1)!), 1), raw, context);
    }
  }

  final List<DateCandidate> list = best.values.toList()..sort((DateCandidate a, DateCandidate b) => b.score.compareTo(a.score));
  final List<DateCandidate> top = list.take(6).toList();
  if (top.isEmpty) return top;
  if (top.first.score >= 45) {
    top[0] = DateCandidate(date: top[0].date, raw: top[0].raw, score: top[0].score, likely: true);
  }
  return top;
}

int _score(DateTime date, String raw, String context) {
  int s = 0;
  final DateTime now = DateTime.now();
  final DateTime today = DateTime(now.year, now.month, now.day);

  if (date.isAfter(today)) {
    s += 40;
    if (date.difference(today).inDays <= 3650) s += 8;
  } else {
    s -= 12;
  }
  if (RegExp(r'\d{4}').hasMatch(raw)) s += 15;
  if (RegExp(r'\d{1,2}\s*[-/.]\s*\d{1,2}\s*[-/.]\s*\d{2,4}').hasMatch(raw)) s += 10;

  final String ctx = context;
  if (RegExp('انتهاء|ينتهي|تنتهي|بتنتهي|صلاحيه|صالح حتي|صالح حتى|exp|expiry|expires|valid').hasMatch(ctx)) s += 35;
  if (RegExp('ميلاد|dob|birth').hasMatch(ctx)) s -= 45;
  if (RegExp('اصدار|إصدار|issue|issued').hasMatch(ctx)) s -= 25;

  return s;
}
