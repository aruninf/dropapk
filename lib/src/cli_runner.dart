import 'dart:async';
import 'dart:io';

import 'package:args/args.dart';
import 'package:dropapk/src/flutter_builder.dart';
import 'package:dropapk/src/local_server.dart';
import 'package:dropapk/src/qr_renderer.dart';
import 'package:dropapk/src/tunnel_service.dart';
import 'package:dropapk/src/upload_service.dart';

/// Default GitHub Pages landing page URL for rendering the mobile install UI.
const defaultLandingPageUrl = 'https://aruninf.github.io/dropapk/';

/// Command-line runner for `dropapk`.
class DropApkCli {
  final FlutterBuilder _builder;
  final UploadService _uploader;
  final LocalServer _localServer;
  final TunnelService _tunnelService;
  final QrRenderer _qrRenderer;
  final StringSink _out;
  final StringSink _err;

  DropApkCli({
    FlutterBuilder? builder,
    UploadService? uploader,
    LocalServer? localServer,
    TunnelService? tunnelService,
    QrRenderer? qrRenderer,
    StringSink? out,
    StringSink? err,
  })  : _builder = builder ?? FlutterBuilder(),
        _uploader = uploader ?? UploadService(),
        _localServer = localServer ?? LocalServer(),
        _tunnelService = tunnelService ?? TunnelService(),
        _qrRenderer = qrRenderer ?? QrRenderer(),
        _out = out ?? stdout,
        _err = err ?? stderr;

  ArgParser _buildParser() {
    return ArgParser()
      ..addFlag(
        'release',
        negatable: false,
        help: 'Build a release APK (default).',
      )
      ..addFlag(
        'profile',
        negatable: false,
        help: 'Build a profile APK.',
      )
      ..addFlag(
        'debug',
        negatable: false,
        help: 'Build a debug APK.',
      )
      ..addFlag(
        'local',
        negatable: false,
        help: 'Serve APK over local Wi-Fi instead of uploading.',
      )
      ..addFlag(
        'tunnel',
        negatable: false,
        help:
            'Stream APK over an instant public HTTPS tunnel (no upload wait).',
      )
      ..addFlag(
        'no-build',
        negatable: false,
        help: 'Skip flutter build apk and use the existing APK.',
      )
      ..addOption(
        'port',
        defaultsTo: '8080',
        help: 'Port for the --local HTTP server.',
      )
      ..addOption(
        'page-url',
        defaultsTo: defaultLandingPageUrl,
        help: 'Base URL for the install landing page.',
      )
      ..addFlag(
        'help',
        abbr: 'h',
        negatable: false,
        help: 'Print this usage information.',
      );
  }

  /// Executes the CLI with [arguments] and returns an exit code.
  Future<int> run(List<String> arguments) async {
    final parser = _buildParser();
    final ArgResults args;
    try {
      args = parser.parse(arguments);
    } on FormatException catch (e) {
      _err.writeln('Error: ${e.message}');
      _err.writeln();
      _printUsage(parser);
      return 64;
    }

    if (args.flag('help')) {
      _printUsage(parser);
      return 0;
    }

    final mode = _resolveBuildMode(args);
    final skipBuild = args.flag('no-build');
    final useLocal = args.flag('local');
    final useTunnel = args.flag('tunnel');
    if (useLocal && useTunnel) {
      _err.writeln('Error: Use either --local or --tunnel, not both.');
      return 64;
    }
    final pageBaseUrl = args.option('page-url') ?? defaultLandingPageUrl;
    final port = int.tryParse(args.option('port') ?? '8080');
    if (port == null || port < 1 || port > 65535) {
      _err.writeln('Error: Invalid --port value.');
      return 64;
    }

    try {
      _out.writeln(
        skipBuild
            ? 'Locating ${mode.flag} APK...'
            : 'Building ${mode.flag} APK...',
      );
      final buildResult = await _builder.buildApk(
        mode: mode,
        skipBuild: skipBuild,
      );

      _out.writeln(
        'Ready: ${buildResult.metadata.appName} '
        'v${buildResult.metadata.version} (${buildResult.formattedSize})',
      );

      final now = DateTime.now();
      final downloadName = buildApkDownloadName(buildResult, now);

      if (useLocal) {
        return await _serveLocally(
          buildResult,
          port: port,
          fileName: downloadName,
        );
      }

      if (useTunnel) {
        return await _serveWithTunnel(
          buildResult,
          port: port,
          fileName: downloadName,
          pageBaseUrl: pageBaseUrl,
          timestamp: now,
        );
      }

      // Free zero-auth hosts cap APKs at 95 MB; stream bigger builds instead.
      final sizeMb = await buildResult.apkFile.length() / (1024 * 1024);
      if (sizeMb >= UploadService.cloudMaxMb) {
        _out.writeln(
          'APK is ${sizeMb.toStringAsFixed(0)} MB — cloud upload hosts cap at '
          '${UploadService.cloudMaxMb} MB. Streaming it over a public tunnel '
          'instead; keep this terminal open.',
        );
        return await _serveWithTunnel(
          buildResult,
          port: port,
          fileName: downloadName,
          pageBaseUrl: pageBaseUrl,
          timestamp: now,
        );
      }

      _out.writeln('Uploading APK as $downloadName...');
      final upload = await _uploader.uploadApk(
        buildResult.apkFile,
        uploadFileName: downloadName,
      );
      final installUrl = buildInstallPageUrl(
        baseUrl: pageBaseUrl,
        directApkUrl: upload.directUrl,
        buildResult: buildResult,
        timestamp: now,
      );

      _out.writeln();
      _out.writeln(_qrRenderer.render(installUrl));
      _out.writeln();
      _out.writeln('Install link: $installUrl');
      _out.writeln('Direct APK:   ${upload.directUrl}');
      _out.writeln(
        'Hosted by ${upload.provider} (expires in ${upload.expiryLabel})',
      );
      return 0;
    } catch (e) {
      _err.writeln('Error: $e');
      return 1;
    }
  }

  ApkBuildMode _resolveBuildMode(ArgResults args) {
    if (args.flag('profile')) return ApkBuildMode.profile;
    if (args.flag('debug')) return ApkBuildMode.debug;
    return ApkBuildMode.release;
  }

  Future<int> _serveLocally(
    BuildResult buildResult, {
    required int port,
    required String fileName,
  }) async {
    final localUrl = await _localServer.start(
      buildResult.apkFile,
      port: port,
      fileName: fileName,
    );
    _out.writeln();
    _out.writeln(_qrRenderer.render(localUrl));
    _out.writeln();
    _out.writeln('Local Wi-Fi URL: $localUrl');
    _out.writeln('Press Ctrl+C to stop serving.');

    final completer = Completer<void>();
    late final StreamSubscription<ProcessSignal> sigIntSub;
    sigIntSub = ProcessSignal.sigint.watch().listen((_) async {
      await sigIntSub.cancel();
      await _localServer.stop();
      if (!completer.isCompleted) completer.complete();
    });

    await completer.future;
    return 0;
  }

  Future<int> _serveWithTunnel(
    BuildResult buildResult, {
    required int port,
    required String fileName,
    required String pageBaseUrl,
    required DateTime timestamp,
  }) async {
    _out.writeln('Starting instant HTTPS tunnel...');
    await _localServer.start(
      buildResult.apkFile,
      port: port,
      fileName: fileName,
    );
    final boundPort = _localServer.port ?? port;

    late final TunnelSession tunnel;
    try {
      tunnel = await _tunnelService.start(boundPort);
    } catch (e) {
      await _localServer.stop();
      rethrow;
    }

    final directUrl = '${tunnel.publicUrl}/$fileName';
    final installUrl = buildInstallPageUrl(
      baseUrl: pageBaseUrl,
      directApkUrl: directUrl,
      buildResult: buildResult,
      timestamp: timestamp,
    );

    _out.writeln();
    _out.writeln(_qrRenderer.render(installUrl));
    _out.writeln();
    _out.writeln('Install link: $installUrl');
    _out.writeln('Direct APK:   $directUrl');
    _out.writeln(
      'Streaming directly from this machine (no upload). Press Ctrl+C to stop.',
    );

    final completer = Completer<void>();
    late final StreamSubscription<ProcessSignal> sigIntSub;
    sigIntSub = ProcessSignal.sigint.watch().listen((_) async {
      await sigIntSub.cancel();
      await tunnel.stop();
      await _localServer.stop();
      if (!completer.isCompleted) completer.complete();
    });

    await completer.future;
    return 0;
  }

  /// Builds a versioned, timestamped APK filename so testers can identify the
  /// latest build in their Downloads folder.
  String buildApkDownloadName(BuildResult buildResult, DateTime timestamp) {
    final safeApp = buildResult.metadata.appName
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final safeVer = buildResult.metadata.version
        .replaceAll(RegExp(r'[^a-zA-Z0-9._-]+'), '_');
    String two(int n) => n.toString().padLeft(2, '0');
    final stamp =
        '${timestamp.year}${two(timestamp.month)}${two(timestamp.day)}-'
        '${two(timestamp.hour)}${two(timestamp.minute)}';
    final prefix = safeApp.isEmpty ? 'app' : safeApp;
    return '${prefix}_v${safeVer}_$stamp.apk';
  }

  /// Builds a compact landing page URL with encoded build metadata parameters.
  String buildInstallPageUrl({
    required String baseUrl,
    required String directApkUrl,
    required BuildResult buildResult,
    DateTime? timestamp,
  }) {
    final baseUri = Uri.parse(baseUrl);
    final compactUrl = directApkUrl.startsWith('https://')
        ? directApkUrl.substring('https://'.length)
        : directApkUrl;
    final params = <String, String>{
      'u': compactUrl,
      'a': buildResult.metadata.appName,
      'v': buildResult.metadata.version,
      's': buildResult.formattedSize.replaceAll(' ', ''),
      if (timestamp != null)
        't': (timestamp.millisecondsSinceEpoch ~/ 1000).toString(),
    };
    return baseUri.replace(queryParameters: params).toString();
  }

  void _printUsage(ArgParser parser) {
    _out.writeln('Usage: dropapk [options]');
    _out.writeln();
    _out.writeln(parser.usage);
  }
}
