import 'dart:convert';
import 'dart:typed_data';

import 'package:awraqi/services/vault_archive.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('zip round trip keeps bytes', () {
    final Uint8List img = Uint8List.fromList(List<int>.generate(4096, (int i) => i % 251));
    final Uint8List zipped = VaultArchive.pack(<String, List<int>>{
      'documents.json': utf8.encode('{"docs":[]}'),
      'docs/abc/img_1.jpg': img,
    });
    final Map<String, List<int>> out = VaultArchive.unpack(zipped);
    expect(out.keys.length, 2);
    expect(out['docs/abc/img_1.jpg']!.length, 4096);
    expect(out['docs/abc/img_1.jpg']![100], img[100]);
  });

  test('seal and open round trip', () async {
    final Uint8List plain = Uint8List.fromList(utf8.encode('أوراقي — مستندات العيلة'));
    final Stopwatch sw = Stopwatch()..start();
    final Uint8List sealed = await VaultArchive.seal(plain, 'كلمة-سر-قوية-123');
    final Uint8List opened = await VaultArchive.open(sealed, 'كلمة-سر-قوية-123');
    sw.stop();
    // ignore: avoid_print
    print('seal+open took ${sw.elapsedMilliseconds} ms');
    expect(utf8.decode(opened), 'أوراقي — مستندات العيلة');
    expect(sealed.length, greaterThan(plain.length));
    expect(String.fromCharCodes(sealed.sublist(0, 8)), 'AWRAQI01');
  });

  test('wrong password fails with an arabic message and changes nothing', () async {
    final Uint8List sealed = await VaultArchive.seal(Uint8List.fromList(<int>[1, 2, 3]), 'right-password');
    expect(
      () => VaultArchive.open(sealed, 'wrong-password'),
      throwsA(isA<BackupException>()),
    );
    try {
      await VaultArchive.open(sealed, 'wrong-password');
    } on BackupException catch (e) {
      expect(e.message, contains('كلمة السر غلط'));
    }
  });

  test('corrupt file is rejected', () async {
    expect(() => VaultArchive.open(Uint8List.fromList(<int>[1, 2, 3]), 'x'), throwsA(isA<BackupException>()));
    final Uint8List sealed = await VaultArchive.seal(Uint8List.fromList(<int>[1, 2, 3]), 'pass-1234');
    final Uint8List tampered = Uint8List.fromList(sealed);
    tampered[tampered.length - 20] ^= 0xFF;
    expect(() => VaultArchive.open(tampered, 'pass-1234'), throwsA(isA<BackupException>()));
  });

  test('header carries version, kdf and salt', () async {
    final Uint8List sealed = await VaultArchive.seal(Uint8List.fromList(<int>[0]), 'pass-1234');
    expect(sealed[8], 1); // format version
    expect(sealed[9], 1); // pbkdf2
    expect(sealed.length, greaterThan(8 + 1 + 1 + 4 + 16 + 12 + 16));
  });
}
