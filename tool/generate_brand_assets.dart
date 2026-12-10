import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Generates anti-aliased Λ U R Λ branded launcher icons & splash images
/// directly into Android mipmaps and iOS AppIcon/LaunchImage asset sets.
void main() {
  final androidIcons = <String, int>{
    'android/app/src/main/res/mipmap-mdpi/ic_launcher.png': 48,
    'android/app/src/main/res/mipmap-hdpi/ic_launcher.png': 72,
    'android/app/src/main/res/mipmap-xhdpi/ic_launcher.png': 96,
    'android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png': 144,
    'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png': 192,
  };

  final iosIcons = <String, int>{
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@1x.png': 20,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@2x.png': 40,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@3x.png': 60,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@1x.png': 29,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@2x.png': 58,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@3x.png': 87,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@1x.png': 40,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@2x.png': 80,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@3x.png': 120,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@2x.png': 120,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@3x.png': 180,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@1x.png': 76,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@2x.png': 152,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-83.5x83.5@2x.png': 167,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png': 1024,
  };

  final launchImages = <String, int>{
    'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage.png': 168,
    'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage@2x.png': 336,
    'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage@3x.png': 504,
  };

  // Render master 1024x1024 image once, then downsample cleanly for each size.
  final master = _renderAuraIcon(512);

  final storeAssets = <String, int>{
    'store_assets/play_store_icon_512.png': 512,
  };

  for (final entry
      in {...androidIcons, ...iosIcons, ...launchImages, ...storeAssets}.entries) {
    final size = entry.value;
    final Uint8List rgba = size == 512
        ? master
        : _resizeRgba(master, 512, 512, size, size);
    final png = _encodePng(rgba, size, size);
    final file = File(entry.key);
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(png);
    stdout.writeln('Wrote ${entry.key} (${size}x$size)');
  }

  // Generate 1024x500 Google Play Store feature graphic
  final featureRgba = _renderFeatureGraphic(1024, 500);
  final featurePng = _encodePng(featureRgba, 1024, 500);
  final featureFile = File('store_assets/feature_graphic_1024x500.png');
  featureFile.parent.createSync(recursive: true);
  featureFile.writeAsBytesSync(featurePng);
  stdout.writeln('Wrote store_assets/feature_graphic_1024x500.png (1024x500)');
}

Uint8List _renderFeatureGraphic(int width, int height) {
  final out = Uint8List(width * height * 4);
  const double radius = 0.25;
  final double aspect = width / height;

  for (int y = 0; y < height; y++) {
    final double ny = (y + 0.5) / height - 0.5;
    for (int x = 0; x < width; x++) {
      final double nx = ((x + 0.5) / width - 0.5) * aspect;
      final double dist = math.sqrt(nx * nx + ny * ny);

      // Cosmic deep backdrop with subtle bottom wave glow
      final double bgGlow = math.exp(-dist * 2.2);
      final double waveBand = math.exp(
        -math.pow((ny - 0.26 - 0.045 * math.sin(nx * 2.8)) / 0.09, 2),
      );
      double r = 0.018 + 0.12 * bgGlow + 0.08 * waveBand;
      double g = 0.012 + 0.08 * bgGlow + 0.05 * waveBand;
      double b = 0.042 + 0.24 * bgGlow + 0.18 * waveBand;

      // Central luminous Aura sphere + sine ribbon
      final double inside = _smoothstep(radius + 0.004, radius - 0.004, dist);
      r = _mix(r, 0.04, inside * 0.85);
      g = _mix(g, 0.03, inside * 0.85);
      b = _mix(b, 0.09, inside * 0.85);

      final double invDist = dist > 1e-4 ? 1.0 / dist : 0.0;
      final double dirDot =
          math.max(0.0, (nx * -0.45 + ny * -0.89) * invDist);
      final double ring = math.exp(-(dist - radius).abs() * 62.0);
      final double rim = ring * (0.25 + 0.95 * math.pow(dirDot, 1.5));

      final double waveY = math.sin(nx * 5.6) * 0.062 * math.cos(nx * 1.9);
      final double waveDist = (ny - waveY).abs();
      final double horizMask =
          _smoothstep(radius * 1.65, radius * 0.7, nx.abs());
      final double waveCore =
          math.exp(-math.pow(waveDist / 0.010, 1.45)) * horizMask;
      final double waveHalo = math.exp(-waveDist * 24.0) * horizMask;

      r += 0.72 * (rim * 0.85 + waveHalo * 0.65) + 0.96 * (rim * 0.45 + waveCore);
      g += 0.61 * (rim * 0.85 + waveHalo * 0.65) + 0.94 * (rim * 0.45 + waveCore);
      b += 1.00 * (rim * 0.85 + waveHalo * 0.65) + 1.00 * (rim * 0.45 + waveCore);

      final int idx = (y * width + x) * 4;
      out[idx] = (r.clamp(0.0, 1.0) * 255).round();
      out[idx + 1] = (g.clamp(0.0, 1.0) * 255).round();
      out[idx + 2] = (b.clamp(0.0, 1.0) * 255).round();
      out[idx + 3] = 255;
    }
  }
  return out;
}

Uint8List _renderAuraIcon(int size) {
  final out = Uint8List(size * size * 4);
  const double radius = 0.295;

  for (int y = 0; y < size; y++) {
    final double ny = (y + 0.5) / size - 0.5;
    for (int x = 0; x < size; x++) {
      final double nx = (x + 0.5) / size - 0.5;
      final double dist = math.sqrt(nx * nx + ny * ny);

      // Base cosmic obsidian gradient
      final double bgGlow = math.exp(-dist * 3.8);
      double r = 0.02 + 0.14 * bgGlow;
      double g = 0.015 + 0.09 * bgGlow;
      double b = 0.045 + 0.25 * bgGlow;

      // Subtle inner sphere darkening
      final double inside = _smoothstep(radius + 0.005, radius - 0.005, dist);
      final double innerFade = _smoothstep(radius, 0.04, dist);
      r = _mix(r, 0.035 + 0.06 * (1 - innerFade), inside * 0.85);
      g = _mix(g, 0.025 + 0.04 * (1 - innerFade), inside * 0.85);
      b = _mix(b, 0.075 + 0.12 * (1 - innerFade), inside * 0.85);

      // Top-left rim crescent highlight
      final double invDist = dist > 1e-4 ? 1.0 / dist : 0.0;
      final double dirDot =
          math.max(0.0, (nx * -0.45 + ny * -0.89) * invDist);
      final double ring = math.exp(-(dist - radius).abs() * 58.0);
      final double rim = ring * (0.25 + 0.95 * math.pow(dirDot, 1.5));
      final double rimBloom =
          math.exp(-(dist - radius).abs() * 14.0) * math.pow(dirDot, 1.3) * 0.35;

      // Glowing sine-wave ribbon bisecting the orb
      final double waveY =
          math.sin(nx * 6.8) * 0.072 * math.cos(nx * 2.1);
      final double waveDist = (ny - waveY).abs();
      final double horizMask =
          _smoothstep(radius * 1.38, radius * 0.65, nx.abs());
      final double waveCore =
          math.exp(-math.pow(waveDist / 0.012, 1.45)) * horizMask;
      final double waveHalo = math.exp(-waveDist * 22.0) * horizMask;

      // Add luminous lavender & pearlescent highlights
      r += 0.72 * (rim * 0.85 + rimBloom + waveHalo * 0.65) + 0.96 * (rim * 0.45 + waveCore);
      g += 0.61 * (rim * 0.85 + rimBloom + waveHalo * 0.65) + 0.94 * (rim * 0.45 + waveCore);
      b += 1.00 * (rim * 0.85 + rimBloom + waveHalo * 0.65) + 1.00 * (rim * 0.45 + waveCore);

      final int idx = (y * size + x) * 4;
      out[idx] = (r.clamp(0.0, 1.0) * 255).round();
      out[idx + 1] = (g.clamp(0.0, 1.0) * 255).round();
      out[idx + 2] = (b.clamp(0.0, 1.0) * 255).round();
      out[idx + 3] = 255;
    }
  }
  return out;
}

double _mix(double a, double b, double t) => a + (b - a) * t;

double _smoothstep(double edge0, double edge1, double x) {
  final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
  return t * t * (3.0 - 2.0 * t);
}

Uint8List _resizeRgba(Uint8List src, int sw, int sh, int dw, int dh) {
  final dst = Uint8List(dw * dh * 4);
  for (int y = 0; y < dh; y++) {
    final double sy = (y + 0.5) * sh / dh - 0.5;
    final int y0 = sy.floor().clamp(0, sh - 1);
    final int y1 = (y0 + 1).clamp(0, sh - 1);
    final double fy = (sy - y0).clamp(0.0, 1.0);
    for (int x = 0; x < dw; x++) {
      final double sx = (x + 0.5) * sw / dw - 0.5;
      final int x0 = sx.floor().clamp(0, sw - 1);
      final int x1 = (x0 + 1).clamp(0, sw - 1);
      final double fx = (sx - x0).clamp(0.0, 1.0);

      for (int c = 0; c < 4; c++) {
        final double v00 = src[(y0 * sw + x0) * 4 + c].toDouble();
        final double v10 = src[(y0 * sw + x1) * 4 + c].toDouble();
        final double v01 = src[(y1 * sw + x0) * 4 + c].toDouble();
        final double v11 = src[(y1 * sw + x1) * 4 + c].toDouble();
        final double v0 = v00 + (v10 - v00) * fx;
        final double v1 = v01 + (v11 - v01) * fx;
        dst[(y * dw + x) * 4 + c] = (v0 + (v1 - v0) * fy).round().clamp(0, 255);
      }
    }
  }
  return dst;
}

Uint8List _encodePng(Uint8List rgba, int width, int height) {
  final raw = BytesBuilder(copy: false);
  final rowBytes = width * 4;
  for (int y = 0; y < height; y++) {
    raw.addByte(0); // filter type None
    raw.add(Uint8List.sublistView(rgba, y * rowBytes, (y + 1) * rowBytes));
  }
  final compressed = zlib.encode(raw.toBytes());

  final png = BytesBuilder();
  png.add(const [137, 80, 78, 71, 13, 10, 26, 10]); // PNG signature

  final ihdr = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 8) // bit depth
    ..setUint8(9, 6) // RGBA
    ..setUint8(10, 0)
    ..setUint8(11, 0)
    ..setUint8(12, 0);
  _writeChunk(png, 'IHDR', ihdr.buffer.asUint8List());
  _writeChunk(png, 'IDAT', compressed);
  _writeChunk(png, 'IEND', const []);
  return png.toBytes();
}

void _writeChunk(BytesBuilder out, String type, List<int> data) {
  final lenBytes = ByteData(4)..setUint32(0, data.length);
  out.add(lenBytes.buffer.asUint8List());
  final typeBytes = type.codeUnits;
  out.add(typeBytes);
  out.add(data);
  final crc = _crc32([...typeBytes, ...data]);
  final crcBytes = ByteData(4)..setUint32(0, crc);
  out.add(crcBytes.buffer.asUint8List());
}

int _crc32(List<int> bytes) {
  int crc = 0xFFFFFFFF;
  for (final b in bytes) {
    crc ^= b;
    for (int i = 0; i < 8; i++) {
      final mask = -(crc & 1);
      crc = (crc >> 1) ^ (0xEDB88320 & mask);
    }
  }
  return (~crc) & 0xFFFFFFFF;
}
