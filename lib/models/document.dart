import 'package:flutter/material.dart';

class DocCategory {
  final String id;
  final String label;
  final IconData icon;
  const DocCategory(this.id, this.label, this.icon);
}

/// التصنيفات الثابتة في النسخة الأولى.
const List<DocCategory> kCategories = <DocCategory>[
  DocCategory('id', 'بطاقات وهوية', Icons.badge_outlined),
  DocCategory('contracts', 'عقود', Icons.description_outlined),
  DocCategory('car', 'سيارة', Icons.directions_car_outlined),
  DocCategory('insurance', 'تأمين', Icons.shield_outlined),
  DocCategory('certificates', 'شهادات', Icons.school_outlined),
  DocCategory('warranty', 'ضمانات', Icons.verified_outlined),
  DocCategory('medical', 'طبية', Icons.local_hospital_outlined),
  DocCategory('other', 'أخرى', Icons.folder_outlined),
];

DocCategory categoryById(String id) {
  for (final DocCategory c in kCategories) {
    if (c.id == id) return c;
  }
  return kCategories.last;
}

/// مستند واحد: صورة أو أكتر + تاريخ انتهاء.
class Doc {
  final String id;
  final int nid;
  String name;
  String categoryId;
  String owner;
  /// معرّف الورقة الجاهزة اللي المستند اتضاف منها (لو موجود)، بيستخدم في «روح فين وخد معاك إيه».
  String templateId;
  DateTime expiry;
  List<String> images;
  DateTime createdAt;

  Doc({
    required this.id,
    required this.nid,
    required this.name,
    required this.categoryId,
    required this.owner,
    this.templateId = '',
    required this.expiry,
    List<String>? images,
    DateTime? createdAt,
  })  : images = images ?? <String>[],
        createdAt = createdAt ?? DateTime.now();

  DocCategory get category => categoryById(categoryId);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'nid': nid,
        'name': name,
        'category': categoryId,
        'owner': owner,
        'templateId': templateId,
        'expiry': expiry.toIso8601String(),
        'images': images,
        'createdAt': createdAt.toIso8601String(),
      };

  static Doc fromJson(Map<String, dynamic> m) => Doc(
        id: (m['id'] ?? '') as String,
        nid: ((m['nid'] ?? 0) as num).toInt(),
        name: (m['name'] ?? '') as String,
        categoryId: (m['category'] ?? 'other') as String,
        owner: (m['owner'] ?? '') as String,
        templateId: (m['templateId'] ?? '') as String,
        expiry: DateTime.tryParse((m['expiry'] ?? '') as String) ?? DateTime.now(),
        images: ((m['images'] ?? const <dynamic>[]) as List<dynamic>).map((dynamic e) => e as String).toList(),
        createdAt: DateTime.tryParse((m['createdAt'] ?? '') as String) ?? DateTime.now(),
      );
}
