import 'dart:io';

import 'package:path/path.dart' as p;

/// Lightweight local Wi-Fi HTTP server for serving an APK directly over LAN.
class LocalServer {
  HttpServer? _server;

  /// Port currently bound by the local HTTP server, if running.
  int? get port => _server?.port;

  /// Starts serving [apkFile] on [port] and returns the full download URL.
  Future<String> start(
    File apkFile, {
    int port = 8080,
    String? fileName,
  }) async {
    final ip = await _detectLocalIp();
    final downloadName = fileName ?? p.basename(apkFile.path);
    final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    _server = server;

    server.listen((request) async {
      if (request.uri.path == '/$downloadName' || request.uri.path == '/') {
        final length = await apkFile.length();
        request.response.headers
          ..contentType = ContentType(
            'application',
            'vnd.android.package-archive',
          )
          ..contentLength = length
          ..set('Content-Disposition', 'attachment; filename="$downloadName"');
        await request.response.addStream(apkFile.openRead());
        await request.response.close();
      } else {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
      }
    });

    return 'http://$ip:${server.port}/$downloadName';
  }

  /// Stops the running HTTP server if active.
  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }

  Future<String> _detectLocalIp() async {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLinkLocal: false,
    );

    for (final interface in interfaces) {
      for (final addr in interface.addresses) {
        if (!addr.isLoopback) {
          return addr.address;
        }
      }
    }

    return '127.0.0.1';
  }
}
