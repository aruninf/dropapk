import 'package:qr/qr.dart';

/// Renders QR codes as compact, high-contrast Unicode half-block strings
/// suitable for terminal output.
class QrRenderer {
  /// Generates a terminal-friendly QR code string for [data].
  ///
  /// Uses Unicode half-block characters (`▀`, `▄`, `█`, ` `) so two vertical
  /// modules fit into one terminal line, keeping the QR code square.
  String render(String data, {int quietZone = 2}) {
    final qrCode = QrCode.fromData(
      data: data,
      errorCorrectLevel: QrErrorCorrectLevel.M,
    );
    final qrImage = QrImage(qrCode);
    final size = qrImage.moduleCount;
    final total = size + quietZone * 2;
    final buffer = StringBuffer();

    bool isDark(int row, int col) {
      final r = row - quietZone;
      final c = col - quietZone;
      if (r < 0 || r >= size || c < 0 || c >= size) {
        return false;
      }
      return qrImage.isDark(r, c);
    }

    for (var row = 0; row < total; row += 2) {
      for (var col = 0; col < total; col++) {
        final top = isDark(row, col);
        final bottom = row + 1 < total ? isDark(row + 1, col) : false;

        if (top && bottom) {
          buffer.write('█');
        } else if (top && !bottom) {
          buffer.write('▀');
        } else if (!top && bottom) {
          buffer.write('▄');
        } else {
          buffer.write(' ');
        }
      }
      if (row + 2 < total) {
        buffer.writeln();
      }
    }

    return buffer.toString();
  }
}
