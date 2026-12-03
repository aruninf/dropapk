import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

/// Build mode for `flutter build apk`.
enum ApkBuildMode {
  release('release', 'app-release.apk'),
  profile('profile', 'app-profile.apk'),
  debug('debug', 'app-debug.apk');

  const ApkBuildMode(this.flag, this.fileName);

  final String flag;
  final String fileName;
}

/// Metadata extracted from `pubspec.yaml` and `git`.
class ProjectMetadata {
  final String appName;
  final String version;
  final String? commitMessage;

  ProjectMetadata({
    required this.appName,
    required this.version,
    this.commitMessage,
  });
}

/// Result of locating or building an APK.
class BuildResult {
  final File apkFile;
  final int sizeBytes;
  final ProjectMetadata metadata;

  BuildResult({
    required this.apkFile,
    required this.sizeBytes,
    required this.metadata,
  });

  String get formattedSize {
    final mb = sizeBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}

/// Validates a Flutter project, reads metadata, and builds or locates the APK.
class FlutterBuilder {
  final String projectDir;

  FlutterBuilder({String? projectDir})
      : projectDir = projectDir ?? Directory.current.path;

  /// Reads `pubspec.yaml` and optional git commit subject from [projectDir].
  Future<ProjectMetadata> readMetadata() async {
    final pubspecFile = File(p.join(projectDir, 'pubspec.yaml'));
    if (!pubspecFile.existsSync()) {
      throw StateError(
        'No pubspec.yaml found in $projectDir. Run dropapk from a Flutter project root.',
      );
    }

    final yamlContent = loadYaml(await pubspecFile.readAsString());
    if (yamlContent is! YamlMap) {
      throw StateError('Invalid pubspec.yaml format.');
    }

    final rawName = yamlContent['name']?.toString() ?? 'flutter_app';
    final rawVersion =
        yamlContent['version']?.toString().split('+').first ?? '1.0.0';
    final commit = await _readLatestCommit();

    return ProjectMetadata(
      appName: rawName,
      version: rawVersion,
      commitMessage: commit,
    );
  }

  /// Builds (unless [skipBuild] is true) and returns the APK [BuildResult].
  Future<BuildResult> buildApk({
    required ApkBuildMode mode,
    bool skipBuild = false,
  }) async {
    final metadata = await readMetadata();

    if (!skipBuild) {
      final process = await Process.start(
        'flutter',
        ['build', 'apk', '--${mode.flag}'],
        workingDirectory: projectDir,
        mode: ProcessStartMode.inheritStdio,
        runInShell: Platform.isWindows,
      );

      final exitCode = await process.exitCode;
      if (exitCode != 0) {
        throw ProcessException(
          'flutter',
          ['build', 'apk', '--${mode.flag}'],
          'flutter build apk exited with code $exitCode',
          exitCode,
        );
      }
    }

    final apkPath = p.join(
      projectDir,
      'build',
      'app',
      'outputs',
      'flutter-apk',
      mode.fileName,
    );
    final apkFile = File(apkPath);
    if (!apkFile.existsSync()) {
      throw FileSystemException(
        'Expected APK not found. Run without --no-build or check build outputs.',
        apkPath,
      );
    }

    final sizeBytes = await apkFile.length();
    return BuildResult(
      apkFile: apkFile,
      sizeBytes: sizeBytes,
      metadata: metadata,
    );
  }

  Future<String?> _readLatestCommit() async {
    try {
      final result = await Process.run(
        'git',
        ['log', '-1', '--pretty=%s'],
        workingDirectory: projectDir,
        runInShell: Platform.isWindows,
      );
      if (result.exitCode == 0) {
        final msg = (result.stdout as String).trim();
        return msg.isEmpty ? null : msg;
      }
    } catch (_) {
      // Git is optional; ignore if unavailable.
    }
    return null;
  }
}
