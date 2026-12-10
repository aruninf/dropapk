import 'dart:convert';
import 'dart:io';

import 'package:dropapk/dropapk.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  late Directory tempDir;
  late File apkFile;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('dropapk_test_');
    apkFile = File('${tempDir.path}/app-release.apk');
    await apkFile.writeAsBytes(List<int>.filled(1024, 0));
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('UploadService', () {
    test('uploads to tmpfiles.org and converts view URL to direct /dl/ URL',
        () async {
      final client = MockClient((request) async {
        expect(request.url.toString(), 'https://tmpfiles.org/api/v1/upload');
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {'url': 'https://tmpfiles.org/12345/app-release.apk'},
          }),
          200,
        );
      });

      final service = UploadService(client: client);
      final result = await service.uploadApk(apkFile);

      expect(
        result.directUrl,
        'https://tmpfiles.org/dl/12345/app-release.apk',
      );
      expect(result.provider, 'tmpfiles.org');
      expect(result.expiryLabel, '24 hours');
    });

    test('rejects APKs at or above 95 MB without calling any provider',
        () async {
      var called = false;
      final client = MockClient((_) async {
        called = true;
        return http.Response('{}', 200);
      });
      // Sparse file: 96 MB of size, no real disk usage.
      final raf = await apkFile.open(mode: FileMode.write);
      await raf.truncate(96 * 1024 * 1024);
      await raf.close();

      final service = UploadService(client: client);

      await expectLater(service.uploadApk(apkFile), throwsException);
      expect(called, isFalse);
    });

    test('throws when tmpfiles.org fails', () async {
      final client = MockClient((_) async => http.Response('Error', 500));
      final service = UploadService(client: client);

      expect(() => service.uploadApk(apkFile), throwsException);
    });
  });
}
