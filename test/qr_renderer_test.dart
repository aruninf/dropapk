import 'package:dropapk/dropapk.dart';
import 'package:test/test.dart';

void main() {
  group('QrRenderer', () {
    test('renders non-empty multiline Unicode half-block matrix', () {
      final renderer = QrRenderer();
      final output = renderer.render('https://example.com/app.apk');

      expect(output, isNotEmpty);
      final lines = output.split('\n');
      expect(lines.length, greaterThan(10));

      final expectedWidth = lines.first.runes.length;
      for (final line in lines) {
        expect(line.runes.length, expectedWidth);
      }
      expect(output, anyOf(contains('█'), contains('▀'), contains('▄')));
    });

    test('respects quietZone parameter', () {
      final renderer = QrRenderer();
      final smallQuiet = renderer.render('https://example.com', quietZone: 1);
      final largeQuiet = renderer.render('https://example.com', quietZone: 4);

      final smallWidth = smallQuiet.split('\n').first.runes.length;
      final largeWidth = largeQuiet.split('\n').first.runes.length;
      expect(largeWidth - smallWidth, 6);
    });
  });
}
