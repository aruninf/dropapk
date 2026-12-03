import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Active public HTTPS tunnel forwarding traffic to a local HTTP server.
class TunnelSession {
  final String publicUrl;
  final Future<void> Function() stop;

  TunnelSession({
    required this.publicUrl,
    required this.stop,
  });
}

/// Opens a zero-config public HTTPS tunnel (via `cloudflared` if installed,
/// otherwise built-in `ssh` to `localhost.run`) so APKs stream directly
/// without an upfront cloud upload.
class TunnelService {
  static final _tunnelUrlPattern = RegExp(
    r'https://(?!admin\.)[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)*\.(?:trycloudflare\.com|lhr\.life)',
  );

  /// Extracts a public tunnel URL from a line of `cloudflared` or
  /// `localhost.run` output, or returns `null` if none is present.
  static String? extractTunnelUrl(String line) {
    return _tunnelUrlPattern.firstMatch(line)?.group(0);
  }

  /// Starts a tunnel forwarding to `localhost:[localPort]`.
  Future<TunnelSession> start(
    int localPort, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    if (await _hasCommand('cloudflared')) {
      return _startProcessTunnel(
        executable: 'cloudflared',
        arguments: ['tunnel', '--url', 'http://localhost:$localPort'],
        timeout: timeout,
      );
    }

    return _startProcessTunnel(
      executable: 'ssh',
      arguments: [
        '-o',
        'StrictHostKeyChecking=no',
        '-o',
        'BatchMode=yes',
        '-o',
        'ServerAliveInterval=30',
        '-R',
        '80:localhost:$localPort',
        'nokey@localhost.run',
      ],
      timeout: timeout,
    );
  }

  Future<bool> _hasCommand(String command) async {
    try {
      final result = await Process.run(
        command,
        ['--version'],
        runInShell: Platform.isWindows,
      );
      return result.exitCode == 0;
    } catch (_) {
      return false;
    }
  }

  Future<TunnelSession> _startProcessTunnel({
    required String executable,
    required List<String> arguments,
    required Duration timeout,
  }) async {
    final process = await Process.start(
      executable,
      arguments,
      runInShell: Platform.isWindows,
    );

    final completer = Completer<String>();
    final recentLines = <String>[];

    void handleLine(String line) {
      if (recentLines.length > 20) recentLines.removeAt(0);
      recentLines.add(line);
      final url = extractTunnelUrl(line);
      if (url != null && !completer.isCompleted) {
        completer.complete(url);
      }
    }

    final stdoutSub = process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(handleLine);
    final stderrSub = process.stderr
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(handleLine);

    unawaited(
      process.exitCode.then((code) {
        if (!completer.isCompleted) {
          completer.completeError(
            ProcessException(
              executable,
              arguments,
              'Tunnel exited early (code $code): ${recentLines.join(' | ')}',
              code,
            ),
          );
        }
      }),
    );

    Future<void> stop() async {
      await stdoutSub.cancel();
      await stderrSub.cancel();
      process.kill();
    }

    try {
      final publicUrl = await completer.future.timeout(timeout);
      return TunnelSession(publicUrl: publicUrl, stop: stop);
    } catch (e) {
      await stop();
      rethrow;
    }
  }
}
