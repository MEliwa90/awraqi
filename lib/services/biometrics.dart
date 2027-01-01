import 'package:local_auth/local_auth.dart';

/// قفل التطبيق ببصمة الإصبع، ولو مش متاحة بيستخدم رقم/نمط الموبايل.
class Biometrics {
  static final LocalAuthentication _auth = LocalAuthentication();

  /// هل الموبايل فيه بصمة مسجّلة أو قفل شاشة ينفع نستخدمه؟
  static bool available = false;

  static Future<void> init() async {
    try {
      final bool biometrics = await _auth.canCheckBiometrics;
      final bool device = await _auth.isDeviceSupported();
      available = biometrics || device;
    } catch (_) {
      available = false;
    }
  }

  static bool get lockEnabled => false; // يستخدمه الاختبار بس

  /// بيرجع true لو المستخدم اتأكد. بيرجع false لو لغى أو فشل.
  static Future<bool> authenticate({String reason = 'افتح أوراقي'}) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }
}
