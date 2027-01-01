import 'package:awraqi/models/document.dart';
import 'package:awraqi/util/dates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('categories are complete', () {
    expect(kCategories.length, 8);
  });

  test('days label speaks Egyptian Arabic', () {
    expect(daysLabel(0), 'بينتهي النهاردة');
    expect(daysLabel(1), 'فاضل يوم');
    expect(daysLabel(7), 'فاضل 7 أيام');
    expect(daysLabel(-1), 'منتهي منذ يوم');
  });

  test('doc json round trip', () {
    final Doc d = Doc(
      id: 'x1',
      nid: 3,
      name: 'رخصة القيادة',
      categoryId: 'car',
      owner: 'أنا',
      expiry: DateTime(2027, 5, 12),
      images: <String>['a.jpg'],
    );
    final Doc back = Doc.fromJson(d.toJson());
    expect(back.name, 'رخصة القيادة');
    expect(back.nid, 3);
    expect(back.category.label, 'سيارة');
    expect(back.images.length, 1);
    expect(back.expiry, DateTime(2027, 5, 12));
  });
}
