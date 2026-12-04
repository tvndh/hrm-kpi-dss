import 'dart:io';
import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  await integrationDriver(
    onScreenshot: (String screenshotName, List<int> screenshotBytes, [Map<String, dynamic>? args]) async {
      final file = File('../test_screenshots/$screenshotName.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(screenshotBytes);
      // ignore: avoid_print
      print('Saved screenshot: ${file.path}');
      return true;
    },
  );
}
