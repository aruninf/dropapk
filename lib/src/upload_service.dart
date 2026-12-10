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

/// Uploads APK files to `tmpfiles.org` and reports a clear error when the APK
/// is too large for free hosts.
class UploadService {
  final http.Client _client;

  UploadService({http.Client? client}) : _client = client ?? http.Client();

  /// `tmpfiles.org` answers 413 for anything over 100 MB and the usual fallback
  /// hosts (`x0.at`, `0x0.st`, `pomf.lain.la`) are dead or reject APKs, so
  /// bigger builds stream over the public tunnel instead of uploading.
  static const cloudMaxMb = 95;

  /// Uploads [apkFile] to `tmpfiles.org`.
  ///
  /// When [uploadFileName] is provided, the remote host stores the file under
  /// that name so testers can distinguish builds by version and timestamp.
  Future<UploadResult> uploadApk(
    File apkFile, {
    String? uploadFileName,
  }) async {
    final sizeMb = await apkFile.length() / (1024 * 1024);
    if (sizeMb >= cloudMaxMb) {
      throw Exception(
        'APK is ${sizeMb.toStringAsFixed(0)} MB, over the $cloudMaxMb MB cloud '
        'upload limit. Use --tunnel or --local to share it instead.',
      );
    }

    return _uploadToTmpFiles(apkFile, uploadFileName: uploadFileName);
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
}
