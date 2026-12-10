import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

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

/// Uploads APK files to `tmpfiles.org` (< 95 MB) or `bashup.dev` (95 MB–1000 MB)
/// and reports a clear error when the APK exceeds cloud host limits.
class UploadService {
  final http.Client _client;

  UploadService({http.Client? client}) : _client = client ?? http.Client();

  /// `tmpfiles.org` answers 413 for anything over 100 MB.
  static const tmpFilesMaxMb = 95;

  /// `bashup.dev` caps uploads at 1 GB (1024 MB); anything larger streams over
  /// the public tunnel instead of uploading.
  static const cloudMaxMb = 1000;

  /// Uploads [apkFile] to `tmpfiles.org` (under 95 MB) or `bashup.dev`
  /// (95 MB to 1000 MB).
  ///
  /// When [uploadFileName] is provided, the remote host stores the file under
  /// that name so testers can distinguish builds by version and timestamp.
  Future<UploadResult> uploadApk(
    File apkFile, {
    String? uploadFileName,
  }) async {
    final fileSize = await apkFile.length();
    final sizeMb = fileSize / (1024 * 1024);
    if (sizeMb >= cloudMaxMb) {
      throw Exception(
        'APK is ${sizeMb.toStringAsFixed(0)} MB, over the $cloudMaxMb MB cloud '
        'upload limit. Use --tunnel or --local to share it instead.',
      );
    }

    if (sizeMb >= tmpFilesMaxMb) {
      return _uploadToBashup(
        apkFile,
        fileSize: fileSize,
        uploadFileName: uploadFileName,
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

  Future<UploadResult> _uploadToBashup(
    File file, {
    required int fileSize,
    String? uploadFileName,
  }) async {
    final fileName = uploadFileName ?? p.basename(file.path);
    final uri = Uri.parse(
      'https://www.bashup.dev/${Uri.encodeComponent(fileName)}',
    );

    final req = http.StreamedRequest('PUT', uri)..contentLength = fileSize;

    // Pipe file bytes while send() consumes the stream so large APKs do not
    // buffer in memory.
    final results = await Future.wait<Object?>([
      _client.send(req).timeout(const Duration(minutes: 30)),
      () async {
        await req.sink.addStream(file.openRead());
        await req.sink.close();
      }(),
    ]);
    final streamed = results[0] as http.StreamedResponse;
    final body = (await streamed.stream.bytesToString()).trim();
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw Exception('bashup.dev upload failed (${streamed.statusCode})');
    }

    final parsedUrl = Uri.tryParse(body);
    if (parsedUrl == null ||
        !parsedUrl.hasScheme ||
        (parsedUrl.scheme != 'https' && parsedUrl.scheme != 'http')) {
      throw Exception('bashup.dev returned an unexpected response: $body');
    }

    return UploadResult(
      directUrl: body,
      provider: 'bashup.dev',
      expiryLabel: '24 hours',
    );
  }
}
