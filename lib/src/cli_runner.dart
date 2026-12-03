import 'dart:async';
import 'dart:io';

import 'package:args/args.dart';
import 'package:dropapk/src/flutter_builder.dart';
import 'package:dropapk/src/local_server.dart';
import 'package:dropapk/src/qr_renderer.dart';
import 'package:dropapk/src/upload_service.dart';

/// Default GitHub Pages landing page URL for rendering the mobile install UI.
const defaultLandingPageUrl = 'https://aruninf.github.io/dropapk/';

/// Command-line runner for `dropapk`.
class DropApkCli {
  final FlutterBuilder _builder;
  final UploadService _uploader;
  final LocalServer _localServer;
  final QrRenderer _qrRenderer;
  final StringSink _out;
  final StringSink _err;

  DropApkCli({
    FlutterBuilder? builder,
    UploadService? uploader,
    LocalServer? localServer,
    QrRenderer? qrRenderer,
    StringSink? out,
    StringSink? err,
  })  : _builder = builder ?? FlutterBuilder(),
        _uploader = uploader ?? UploadService(),
        _localServer = localServer ?? LocalServer(),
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

      if (useLocal) {
        return await _serveLocally(buildResult, port: port);
      }

      _out.writeln('Uploading APK...');
      final upload = await _uploader.uploadApk(buildResult.apkFile);
      final rawInstallUrl = buildInstallPageUrl(
        baseUrl: pageBaseUrl,
        directApkUrl: upload.directUrl,
        buildResult: buildResult,
      );
      final installUrl = await _uploader.shortenUrl(rawInstallUrl);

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

  Future<int> _serveLocally(BuildResult buildResult,
      {required int port}) async {
    final localUrl = await _localServer.start(buildResult.apkFile, port: port);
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

  /// Builds the landing page URL with encoded build metadata query parameters.
  String buildInstallPageUrl({
    required String baseUrl,
    required String directApkUrl,
    required BuildResult buildResult,
  }) {
    final baseUri = Uri.parse(baseUrl);
    final commit = buildResult.metadata.commitMessage;
    final shortCommit = (commit != null && commit.length > 50)
        ? '${commit.substring(0, 47)}...'
        : commit;
    final params = <String, String>{
      'url': directApkUrl,
      'app': buildResult.metadata.appName,
      'ver': buildResult.metadata.version,
      'size': buildResult.formattedSize,
      if (shortCommit != null) 'commit': shortCommit,
    };
    return baseUri.replace(queryParameters: params).toString();
  }

  void _printUsage(ArgParser parser) {
    _out.writeln('Usage: dropapk [options]');
    _out.writeln();
    _out.writeln(parser.usage);
  }
}
