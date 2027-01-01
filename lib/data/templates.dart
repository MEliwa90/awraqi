import 'package:flutter/material.dart';

/// أوراق كل بيت: القايمة اللي بتظهر في أول تشغيل (وممكن ترجعلها من الإعدادات).
class StarterTemplate {
  const StarterTemplate(this.id, this.name, this.categoryId, this.icon);
  final String id;
  final String name;
  final String categoryId;
  final IconData icon;
}

const List<StarterTemplate> kStarterTemplates = <StarterTemplate>[
  StarterTemplate('national_id', 'بطاقة الرقم القومي', 'id', Icons.badge_outlined),
  StarterTemplate('driving_license', 'رخصة القيادة', 'car', Icons.directions_car_outlined),
  StarterTemplate('car_license', 'رخصة العربية', 'car', Icons.directions_car_filled_outlined),
  StarterTemplate('car_insurance', 'تأمين العربية', 'insurance', Icons.shield_outlined),
  StarterTemplate('passport', 'جواز السفر', 'id', Icons.flight_takeoff_outlined),
  StarterTemplate('rent_contract', 'عقد الشقة', 'contracts', Icons.description_outlined),
  StarterTemplate('birth_certificate', 'شهادة ميلاد', 'certificates', Icons.child_care_outlined),
  StarterTemplate('health_insurance', 'تأمين صحي', 'medical', Icons.local_hospital_outlined),
];
