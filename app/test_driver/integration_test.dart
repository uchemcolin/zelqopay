import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final outDir = Platform.environment['DEMO_SCREENSHOT_DIR'] ?? 'demo-screenshots';
  await Directory(outDir).create(recursive: true);

  await integrationDriver(
    onScreenshot: (name, bytes, [args]) async {
      final file = File('$outDir/$name.png');
      await file.writeAsBytes(bytes, flush: true);
      return true;
    },
  );
}
