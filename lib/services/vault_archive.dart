import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cryptography/cryptography.dart';

/// خطأ في النسخة الاحتياطية، برسالة عربية جاهزة للعرض.
class BackupException implements Exception {
  BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// تغليف النسخة الاحتياطية: zip للبيانات، وبعدين تشفير AES-GCM بمفتاح من PBKDF2.
///
/// شكل الملف:
///   8 بايت  "AWRAQI01"
///   1 بايت  نسخة الصيغة
///   1 بايت  نوع اشتقاق المفتاح (1 = PBKDF2-HMAC-SHA256)
///   4 بايت  عدد التكرارات (big endian)
///   16 بايت salt
///   12 بايت IV
///   باقي الملف: ciphertext + 16 بايت GCM tag
class VaultArchive {
  static final List<int> _magic = utf8.encode('AWRAQI01');
  static const int formatVersion = 1;
  static const int kdfIterations = 150000;
  static const int _saltLen = 16;
  static const int _ivLen = 12;
  static const int _macLen = 16;
  static const int _headerLen = 8 + 1 + 1 + 4 + _saltLen + _ivLen;

  static Uint8List _random(int n) {
    final Random r = Random.secure();
    final Uint8List b = Uint8List(n);
    for (int i = 0; i < n; i++) {
      b[i] = r.nextInt(256);
    }
    return b;
  }

  static Uint8List pack(Map<String, List<int>> files) {
    final Archive archive = Archive();
    files.forEach((String name, List<int> bytes) {
      archive.addFile(ArchiveFile.bytes(name, bytes));
    });
    final List<int>? encoded = ZipEncoder().encode(archive);
    if (encoded == null) throw BackupException('مش قادر أجهّز الملف.');
    return Uint8List.fromList(encoded);
  }

  static Map<String, List<int>> unpack(Uint8List zipBytes) {
    final Archive archive = ZipDecoder().decodeBytes(zipBytes, verify: true);
    final Map<String, List<int>> out = <String, List<int>>{};
    for (final ArchiveFile f in archive.files) {
      if (!f.isFile) continue;
      final Uint8List? data = f.readBytes();
      if (data != null) out[f.name] = data;
    }
    return out;
  }

  static Future<SecretKey> _deriveKey(String password, List<int> salt, int iterations) {
    final Pbkdf2 pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    return pbkdf2.deriveKeyFromPassword(password: password, nonce: salt);
  }

  static Future<Uint8List> seal(Uint8List plain, String password) async {
    final Uint8List salt = _random(_saltLen);
    final Uint8List iv = _random(_ivLen);
    final SecretKey key = await _deriveKey(password, salt, kdfIterations);
    final SecretBox box = await AesGcm.with256bits().encrypt(plain, secretKey: key, nonce: iv);

    final BytesBuilder header = BytesBuilder();
    header.add(_magic);
    header.addByte(formatVersion);
    header.addByte(1);
    final Uint8List iter = Uint8List(4);
    iter.buffer.asByteData().setUint32(0, kdfIterations, Endian.big);
    header.add(iter);
    header.add(salt);
    header.add(iv);

    final BytesBuilder out = BytesBuilder();
    out.add(header.toBytes());
    out.add(box.cipherText);
    out.add(box.mac.bytes);
    return out.toBytes();
  }

  static Future<Uint8List> open(Uint8List sealed, String password) async {
    if (sealed.length < _headerLen + _macLen) {
      throw BackupException('الملف ده مش نسخة احتياطية صالحة من أوراقي.');
    }
    for (int i = 0; i < _magic.length; i++) {
      if (sealed[i] != _magic[i]) {
        throw BackupException('الملف ده مش نسخة احتياطية من أوراقي.');
      }
    }
    final int version = sealed[8];
    if (version > formatVersion) {
      throw BackupException('النسخة دي اتعملت بإصدار أحدث من أوراقي. حدّث التطبيق الأول.');
    }
    final int kdf = sealed[9];
    if (kdf != 1) throw BackupException('نوع التشفير في الملف ده مش معروف.');
    final int iterations = ByteData.sublistView(sealed, 10, 14).getUint32(0, Endian.big);
    if (iterations < 10000 || iterations > 2000000) {
      throw BackupException('الملف تالف (عدد تكرارات غير صالح).');
    }
    final Uint8List salt = Uint8List.sublistView(sealed, 14, 14 + _saltLen);
    final Uint8List iv = Uint8List.sublistView(sealed, 14 + _saltLen, _headerLen);
    final Uint8List cipherText = Uint8List.sublistView(sealed, _headerLen, sealed.length - _macLen);
    final Uint8List mac = Uint8List.sublistView(sealed, sealed.length - _macLen);

    final SecretKey key = await _deriveKey(password, salt, iterations);
    try {
      final List<int> clear = await AesGcm.with256bits().decrypt(
        SecretBox(cipherText, nonce: iv, mac: Mac(mac)),
        secretKey: key,
      );
      return Uint8List.fromList(clear);
    } on SecretBoxAuthenticationError {
      throw BackupException('كلمة السر غلط، أو الملف اتغيّر أو تلف. مفيش حاجة اتغيّرت في بياناتك.');
    } catch (_) {
      throw BackupException('كلمة السر غلط، أو الملف اتغيّر أو تلف. مفيش حاجة اتغيّرت في بياناتك.');
    }
  }
}
