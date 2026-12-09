import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Result of a successful APK upload.
class UploadResult {
  final String directUrl;
  final String provider;
  final String expiryLabel;

  UploadResult({
    required this.directUrl,
    required this.provider,
    required this.expiryLabel,
  });
}

/// Uploads APK files to zero-auth temporary hosting providers with automatic fallback.
class UploadService {
  final http.Client _client;

  UploadService({http.Client? client}) : _client = client ?? http.Client();

  /// `tmpfiles.org` rejects files of 100 MB or more, so larger APKs skip it.
  static const _tmpFilesMaxMb = 95;

  /// Hard ceiling for the zero-auth hosts; `x0.at` and `0x0.st` cap at 512 MB.
  static const maxUploadMb = 500;

  /// Uploads [apkFile] to `tmpfiles.org` (if under 95 MB), falling back to
  /// `x0.at` and `0x0.st`. Files over [maxUploadMb] are rejected up front.
  ///
  /// When [uploadFileName] is provided, the remote host stores the file under
  /// that name so testers can distinguish builds by version and timestamp.
  Future<UploadResult> uploadApk(
    File apkFile, {
    String? uploadFileName,
  }) async {
    final sizeBytes = await apkFile.length();
    final sizeMb = sizeBytes / (1024 * 1024);

    if (sizeMb > maxUploadMb) {
      throw Exception(
        'APK is ${sizeMb.toStringAsFixed(0)} MB, over the $maxUploadMb MB '
        'upload limit. Use --tunnel or --local to share it instead.',
      );
    }

    if (sizeMb < _tmpFilesMaxMb) {
      try {
        return await _uploadToTmpFiles(apkFile, uploadFileName: uploadFileName);
      } catch (_) {
        // Fall through to backup providers.
      }
    }

    try {
      return await _uploadToX0At(apkFile, uploadFileName: uploadFileName);
    } catch (_) {
      // Fall through to final backup provider.
    }

    return _uploadTo0x0(apkFile, uploadFileName: uploadFileName);
  }

  Future<UploadResult> _uploadToTmpFiles(
    File file, {
    String? uploadFileName,
  }) async {
    final req = http.MultipartRequest(
      'POST',
      Uri.parse('https://tmpfiles.org/api/v1/upload'),
    )
      ..fields['expire'] = '86400'
      ..files.add(
        await http.MultipartFile.fromPath(
          'file',
          file.path,
          filename: uploadFileName,
        ),
      );

    final streamed =
        await _client.send(req).timeout(const Duration(minutes: 3));
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode != 200) {
      throw Exception('tmpfiles upload failed (${streamed.statusCode})');
    }

    final data = jsonDecode(body) as Map<String, dynamic>;
    final inner = data['data'] as Map<String, dynamic>?;
    final viewUrl = inner?['url'] as String?;
    if (viewUrl == null || viewUrl.isEmpty) {
      throw Exception('tmpfiles returned an unexpected response');
    }

    final directUrl = viewUrl.replaceFirst('tmpfiles.org/', 'tmpfiles.org/dl/');

    return UploadResult(
      directUrl: directUrl,
      provider: 'tmpfiles.org',
      expiryLabel: '24 hours',
    );
  }

  Future<UploadResult> _uploadToX0At(
    File file, {
    String? uploadFileName,
  }) async {
    final req = http.MultipartRequest(
      'POST',
      Uri.parse('https://x0.at'),
    )
      ..headers['User-Agent'] = 'dropapk-cli/1.0.4'
      ..files.add(
        await http.MultipartFile.fromPath(
          'file',
          file.path,
          filename: uploadFileName,
        ),
      );

    final streamed =
        await _client.send(req).timeout(const Duration(minutes: 5));
    final body = (await streamed.stream.bytesToString()).trim();
    if (streamed.statusCode != 200 || !body.startsWith('http')) {
      throw Exception('x0.at upload failed (${streamed.statusCode}).');
    }

    return UploadResult(
      directUrl: body,
      provider: 'x0.at',
      expiryLabel: 'up to 3 days',
    );
  }

  Future<UploadResult> _uploadTo0x0(
    File file, {
    String? uploadFileName,
  }) async {
    final req = http.MultipartRequest(
      'POST',
      Uri.parse('https://0x0.st'),
    )
      ..headers['User-Agent'] = 'dropapk-cli/1.0.4'
      ..fields['expires'] = '24'
      ..files.add(
        await http.MultipartFile.fromPath(
          'file',
          file.path,
          filename: uploadFileName,
        ),
      );

    final streamed =
        await _client.send(req).timeout(const Duration(minutes: 5));
    final body = (await streamed.stream.bytesToString()).trim();
    if (streamed.statusCode != 200 || !body.startsWith('http')) {
      throw Exception('All upload providers failed (${streamed.statusCode}).');
    }

    return UploadResult(
      directUrl: body,
      provider: '0x0.st',
      expiryLabel: '24 hours',
    );
  }
}
