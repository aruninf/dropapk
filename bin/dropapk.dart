import 'dart:io';

import 'package:dropapk/src/cli_runner.dart';

Future<void> main(List<String> arguments) async {
  final exitCodeValue = await DropApkCli().run(arguments);
  exit(exitCodeValue);
}
