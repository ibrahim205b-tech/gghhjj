import 'dart:typed_data';

/// Image modes, because not every thermal printer supports the same commands.
enum EscPosMode {
  /// `GS v 0` raster bit image — supported by most modern printers.
  raster('صورة نقطية GS v 0 (الأكثر توافقاً)'),

  /// `ESC *` 24-dot column mode — for older printers that ignore GS v 0.
  column('أعمدة ESC * (للطابعات القديمة)');

  final String label;
  const EscPosMode(this.label);
}

/// Pure ESC/POS byte encoding (no plugin dependencies, unit-tested).
class EscPos {
  static const init = [0x1B, 0x40];
  static const cut = [0x1D, 0x56, 0x42, 0x00];
  static List<int> feed(int lines) => [0x1B, 0x64, lines.clamp(0, 255)];

  static bool _black(Uint8List rgba, int width, int x, int y) {
    final i = (y * width + x) * 4;
    if (rgba[i + 3] < 128) return false; // transparent = paper
    final lum = (rgba[i] * 299 + rgba[i + 1] * 587 + rgba[i + 2] * 114) ~/ 1000;
    return lum < 140;
  }

  static List<int> image(Uint8List rgba, int width, int height, EscPosMode mode) =>
      mode == EscPosMode.raster ? raster(rgba, width, height) : column24(rgba, width, height);

  /// GS v 0 — sent in bands of at most 255 rows (some printers' buffer limit).
  static List<int> raster(Uint8List rgba, int width, int height) {
    final bpr = (width + 7) ~/ 8;
    final out = BytesBuilder();
    for (var top = 0; top < height; top += 255) {
      final h = (height - top) < 255 ? height - top : 255;
      out.add([0x1D, 0x76, 0x30, 0x00, bpr & 0xFF, bpr >> 8, h & 0xFF, h >> 8]);
      final row = Uint8List(bpr);
      for (var y = top; y < top + h; y++) {
        row.fillRange(0, bpr, 0);
        for (var x = 0; x < width; x++) {
          if (_black(rgba, width, x, y)) row[x >> 3] |= 0x80 >> (x & 7);
        }
        out.add(row);
      }
    }
    return out.toBytes();
  }

  /// ESC * m=33 (24-dot double density), one stripe per 24 rows.
  static List<int> column24(Uint8List rgba, int width, int height) {
    final out = BytesBuilder();
    out.add([0x1B, 0x33, 24]); // line spacing 24 dots
    for (var top = 0; top < height; top += 24) {
      out.add([0x1B, 0x2A, 33, width & 0xFF, width >> 8]);
      for (var x = 0; x < width; x++) {
        for (var k = 0; k < 3; k++) {
          var b = 0;
          for (var bit = 0; bit < 8; bit++) {
            final y = top + k * 8 + bit;
            if (y < height && _black(rgba, width, x, y)) b |= 0x80 >> bit;
          }
          out.addByte(b);
        }
      }
      out.addByte(0x0A);
    }
    out.add([0x1B, 0x32]); // default line spacing
    return out.toBytes();
  }
}
