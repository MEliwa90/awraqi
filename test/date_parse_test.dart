import 'package:awraqi/util/date_parse.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizes arabic-indic digits', () {
    expect(normalizeDigits('٠١/٠٥/٢٠٢٧'), '01/05/2027');
    expect(normalizeDigits('۱۲۳'), '123');
  });

  test('reads dd/mm/yyyy in arabic-indic digits', () {
    final List<DateCandidate> c = extractDateCandidates('تاريخ الانتهاء ٠١/٠٥/٢٠٢٧');
    expect(c, isNotEmpty);
    expect(c.first.date, DateTime(2027, 5, 1));
    expect(c.first.raw, contains('٠١/٠٥/٢٠٢٧'));
  });

  test('reads day + arabic month name + year', () {
    final List<DateCandidate> c = extractDateCandidates('ينتهي في ١ مايو ٢٠٢٧');
    expect(c, isNotEmpty);
    expect(c.first.date, DateTime(2027, 5, 1));
  });

  test('reads ISO yyyy-mm-dd', () {
    final List<DateCandidate> c = extractDateCandidates('EXP 2027-12-31');
    expect(c, isNotEmpty);
    expect(c.first.date, DateTime(2027, 12, 31));
  });

  test('two digit year', () {
    final List<DateCandidate> c = extractDateCandidates('01/05/27');
    expect(c.first.date, DateTime(2027, 5, 1));
  });

  test('rejects impossible dates', () {
    expect(extractDateCandidates('31/02/2027'), isEmpty);
    expect(extractDateCandidates('45/13/2027'), isEmpty);
  });

  test('multiple dates on one card, expiry keyword wins', () {
    const String text = 'تاريخ الميلاد ١٠/٠٢/١٩٩٠\nتاريخ الإصدار ١٠/٠٢/٢٠٢٢\nتاريخ الانتهاء ١٠/٠٢/٢٠٢٩';
    final List<DateCandidate> c = extractDateCandidates(text);
    expect(c.length, 3);
    expect(c.first.date, DateTime(2029, 2, 10));
    expect(c.first.likely, isTrue);
    expect(c.any((DateCandidate x) => x.date.year == 1990), isTrue);
  });

  test('birth date is pushed down even when it is the only future-looking one', () {
    const String text = 'تاريخ الميلاد 10/02/2028';
    final List<DateCandidate> c = extractDateCandidates(text);
    expect(c, isNotEmpty);
    expect(c.first.likely, isFalse);
  });

  test('month and year only', () {
    final List<DateCandidate> c = extractDateCandidates('صالح حتى 05/2029');
    expect(c, isNotEmpty);
    expect(c.first.date, DateTime(2029, 5, 1));
  });

  test('no dates in text', () {
    expect(extractDateCandidates('بطاقة الرقم القومي جمهورية مصر العربية'), isEmpty);
  });
}
