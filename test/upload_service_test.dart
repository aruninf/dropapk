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

    test('falls back to x0.at when tmpfiles.org fails', () async {
      var callCount = 0;
      final client = MockClient((request) async {
        callCount++;
        if (request.url.host == 'tmpfiles.org') {
          return http.Response('Service unavailable', 503);
        }
        expect(request.url.toString(), 'https://x0.at');
        return http.Response('https://x0.at/abcd.apk\n', 200);
      });

      final service = UploadService(client: client);
      final result = await service.uploadApk(apkFile);

      expect(callCount, 2);
      expect(result.directUrl, 'https://x0.at/abcd.apk');
      expect(result.provider, 'x0.at');
    });

    test('falls back to 0x0.st when tmpfiles.org and x0.at fail', () async {
      var callCount = 0;
      final client = MockClient((request) async {
        callCount++;
        if (request.url.host == 'tmpfiles.org' || request.url.host == 'x0.at') {
          return http.Response('Service unavailable', 503);
        }
        expect(request.url.toString(), 'https://0x0.st');
        return http.Response('https://0x0.st/abcd.apk\n', 200);
      });

      final service = UploadService(client: client);
      final result = await service.uploadApk(apkFile);

      expect(callCount, 3);
      expect(result.directUrl, 'https://0x0.st/abcd.apk');
      expect(result.provider, '0x0.st');
    });

    test('rejects APKs over 500 MB without calling any provider', () async {
      var called = false;
      final client = MockClient((_) async {
        called = true;
        return http.Response('https://x0.at/abcd.apk\n', 200);
      });
      // Sparse file: 501 MB of size, no real disk usage.
      final raf = await apkFile.open(mode: FileMode.write);
      await raf.truncate(501 * 1024 * 1024);
      await raf.close();

      final service = UploadService(client: client);

      await expectLater(service.uploadApk(apkFile), throwsException);
      expect(called, isFalse);
    });

    test('throws when all providers fail', () async {
      final client = MockClient((_) async => http.Response('Error', 500));
      final service = UploadService(client: client);

      expect(() => service.uploadApk(apkFile), throwsException);
    });
  });
}
