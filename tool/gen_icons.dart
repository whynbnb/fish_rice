// 重新生成全平台应用图标。
//
// 用法：dart run tool/gen_icons.dart
//
// 流程：
// 1. 从 assets/icon/app_icon_source.png 裁出插画主体；
// 2. 生成各平台主图（方图、Android 自适应前景、macOS 圆角图、Linux 图）；
// 3. 调用 flutter_launcher_icons 生成 Android / iOS / macOS / Windows / Web 图标；
// 4. 用更小安全区的版本覆盖 Web maskable 图标。
//
// 修改尺寸或安全区时，只改本文件里的比例常量。
import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

const String _sourcePath = 'assets/icon/app_icon_source.png';
const String _iconDir = 'assets/icon';

/// 画布尺寸。所有主图都先按这个尺寸生成，再交给 flutter_launcher_icons 缩放。
const int _masterSize = 1024;

/// 插画背景色，和源图保持一致，避免裁切后出现色差。
final img.Color _background = img.ColorRgba8(254, 255, 255, 255);

/// 方图安全区：插画占画布宽度的比例。
const double _squareArtFraction = 0.80;

/// Android 自适应图标：插画必须落在中间 66dp 安全圆形内，
/// 实测源图宽高比约 1.22，0.56 能保证计算器右下角不被圆形遮罩裁掉。
const double _adaptiveArtFraction = 0.56;

/// macOS 圆角底板与插画比例。
const double _macosTileFraction = 0.82;
const double _macosTileRadiusFraction = 0.225;
const double _macosArtFraction = 0.66;

/// Web maskable 图标：内容需落在中间 80% 的安全圆内。
const double _maskableArtFraction = 0.62;

void main() {
  final source = _decode(_sourcePath);
  final art = _cropArtwork(source);
  stdout.writeln(
    'source ${source.width}x${source.height}, artwork ${art.width}x${art.height}',
  );

  _write('$_iconDir/app_icon.png', _squareIcon(art, _masterSize));
  _write(
    '$_iconDir/app_icon_foreground.png',
    _squareIcon(art, _masterSize, fraction: _adaptiveArtFraction),
  );
  _write('$_iconDir/app_icon_macos.png', _macosIcon(art, _masterSize));
  _write('$_iconDir/app_icon_linux.png', _squareIcon(art, 256));

  _runLauncherIcons();

  // flutter_launcher_icons 的 maskable 图标只是简单缩放，没有留安全区，
  // 这里覆盖成内容更小的版本，避免被圆形遮罩裁掉。
  _write(
    'web/icons/Icon-maskable-192.png',
    _squareIcon(art, 192, fraction: _maskableArtFraction),
  );
  _write(
    'web/icons/Icon-maskable-512.png',
    _squareIcon(art, 512, fraction: _maskableArtFraction),
  );

  // flutter_launcher_icons 默认只生成 48x48 的 ICO，这里补成多尺寸，
  // 让 Windows 在高 DPI 和任务栏小图标下都清晰。
  _writeWindowsIco(art);

  stdout.writeln('icons generated');
}

void _writeWindowsIco(img.Image art) {
  const sizes = [256, 128, 64, 48, 32, 16];
  final ico = _squareIcon(art, sizes.first);
  for (final size in sizes.skip(1)) {
    ico.addFrame(_squareIcon(art, size));
  }
  File('windows/runner/resources/app_icon.ico')
    ..createSync(recursive: true)
    ..writeAsBytesSync(img.encodeIco(ico));
  stdout.writeln('  windows/runner/resources/app_icon.ico ${sizes.join('/')}');
}

img.Image _decode(String path) {
  final bytes = File(path).readAsBytesSync();
  final image = img.decodePng(bytes);
  if (image == null) {
    throw StateError('无法读取 $path');
  }
  return image;
}

void _write(String path, img.Image image) {
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(img.encodePng(image));
  stdout.writeln('  $path ${image.width}x${image.height}');
}

void _runLauncherIcons() {
  stdout.writeln('running flutter_launcher_icons...');
  final result = Process.runSync(Platform.resolvedExecutable, [
    'run',
    'flutter_launcher_icons',
  ], workingDirectory: Directory.current.path);
  stdout.write(result.stdout);
  stderr.write(result.stderr);
  if (result.exitCode != 0) {
    throw StateError('flutter_launcher_icons 失败：${result.exitCode}');
  }
}

/// 裁掉源图四周的纯色背景，只保留插画主体（含投影和装饰线）。
img.Image _cropArtwork(img.Image source) {
  final bg = source.getPixel(0, 0);
  var minX = source.width;
  var minY = source.height;
  var maxX = -1;
  var maxY = -1;
  for (var y = 0; y < source.height; y++) {
    for (var x = 0; x < source.width; x++) {
      final p = source.getPixel(x, y);
      final distance =
          (p.r - bg.r).abs() + (p.g - bg.g).abs() + (p.b - bg.b).abs();
      if (distance <= 30) continue;
      if (x < minX) minX = x;
      if (y < minY) minY = y;
      if (x > maxX) maxX = x;
      if (y > maxY) maxY = y;
    }
  }
  if (maxX < 0) return source;
  return img.copyCrop(
    source,
    x: minX,
    y: minY,
    width: maxX - minX + 1,
    height: maxY - minY + 1,
  );
}

/// 不透明方图，插画居中并按安全区缩放。
img.Image _squareIcon(
  img.Image art,
  int size, {
  double fraction = _squareArtFraction,
}) {
  final out = img.Image(width: size, height: size, numChannels: 4);
  img.fill(out, color: _background);
  final resized = _resizeToWidth(art, size * fraction);
  img.compositeImage(
    out,
    resized,
    dstX: (size - resized.width) ~/ 2,
    dstY: (size - resized.height) ~/ 2,
    blend: img.BlendMode.alpha,
  );
  return out;
}

/// macOS 风格：透明画布 + 白色圆角底板 + 投影，插画裁进底板内。
img.Image _macosIcon(img.Image art, int size) {
  final out = img.Image(width: size, height: size, numChannels: 4);
  img.fill(out, color: img.ColorRgba8(0, 0, 0, 0));

  final tile = size * _macosTileFraction;
  final left = (size - tile) / 2;
  final top = (size - tile) / 2;
  final right = left + tile;
  final bottom = top + tile;
  final radius = tile * _macosTileRadiusFraction;

  _drawShadow(out, size, left, top, right, bottom, radius);
  _drawTile(out, size, left, top, right, bottom, radius);

  final resized = _resizeToWidth(art, size * _macosArtFraction);
  final layer = img.Image(width: size, height: size, numChannels: 4);
  img.fill(layer, color: img.ColorRgba8(0, 0, 0, 0));
  img.compositeImage(
    layer,
    resized,
    dstX: (size - resized.width) ~/ 2,
    dstY: (size - resized.height) ~/ 2,
    blend: img.BlendMode.alpha,
  );
  _clipToRoundedRect(layer, size, left, top, right, bottom, radius);
  img.compositeImage(out, layer, blend: img.BlendMode.alpha);
  return out;
}

void _drawShadow(
  img.Image out,
  int size,
  double left,
  double top,
  double right,
  double bottom,
  double radius,
) {
  final shadow = img.Image(width: size, height: size, numChannels: 4);
  img.fill(shadow, color: img.ColorRgba8(0, 0, 0, 0));
  final offset = size * 0.018;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final coverage = _roundedCoverage(
        x + 0.5,
        y + 0.5,
        left,
        top + offset,
        right,
        bottom + offset,
        radius,
      );
      if (coverage > 0) {
        shadow.setPixelRgba(x, y, 20, 35, 60, (coverage * 110).round());
      }
    }
  }
  img.gaussianBlur(shadow, radius: (size * 0.018).round());
  img.compositeImage(out, shadow, blend: img.BlendMode.alpha);
}

void _drawTile(
  img.Image out,
  int size,
  double left,
  double top,
  double right,
  double bottom,
  double radius,
) {
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final coverage = _roundedCoverage(
        x + 0.5,
        y + 0.5,
        left,
        top,
        right,
        bottom,
        radius,
      );
      if (coverage <= 0) continue;
      out.setPixelRgba(
        x,
        y,
        _background.r.toInt(),
        _background.g.toInt(),
        _background.b.toInt(),
        (coverage * 255).round(),
      );
    }
  }
}

void _clipToRoundedRect(
  img.Image image,
  int size,
  double left,
  double top,
  double right,
  double bottom,
  double radius,
) {
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final coverage = _roundedCoverage(
        x + 0.5,
        y + 0.5,
        left,
        top,
        right,
        bottom,
        radius,
      );
      if (coverage >= 1) continue;
      final p = image.getPixel(x, y);
      if (coverage <= 0) {
        image.setPixelRgba(x, y, 0, 0, 0, 0);
      } else {
        image.setPixelRgba(
          x,
          y,
          p.r.toInt(),
          p.g.toInt(),
          p.b.toInt(),
          (p.a * coverage).round(),
        );
      }
    }
  }
}

img.Image _resizeToWidth(img.Image art, double targetWidth) {
  final scale = targetWidth / art.width;
  return img.copyResize(
    art,
    width: targetWidth.round(),
    height: (art.height * scale).round(),
    interpolation: img.Interpolation.linear,
  );
}

/// 圆角矩形的像素覆盖率，带 1px 抗锯齿。
double _roundedCoverage(
  double px,
  double py,
  double left,
  double top,
  double right,
  double bottom,
  double radius,
) {
  final cx = px.clamp(left + radius, right - radius);
  final cy = py.clamp(top + radius, bottom - radius);
  final dx = px - cx;
  final dy = py - cy;
  final distance = math.sqrt(dx * dx + dy * dy) - radius;
  return (0.5 - distance).clamp(0.0, 1.0);
}
