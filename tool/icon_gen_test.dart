import 'dart:io';
import 'dart:ui' as ui;

import 'package:fish_rice/ui/widgets/brand.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _background = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF1C5878), Color(0xFF0B2A3E), Color(0xFF061523)],
  stops: [0, 0.55, 1],
);

const _glow = RadialGradient(
  center: Alignment.topLeft,
  radius: 1.15,
  colors: [Color(0x2C7FB3FF), Color(0x002C7FB3)],
  stops: [0, 0.62],
);

Future<void> capture(
  WidgetTester tester,
  Widget art,
  String path, {
  double size = 1024,
}) async {
  tester.view.physicalSize = Size(size, size);
  tester.view.devicePixelRatio = 1;
  final key = GlobalKey();
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(
          key: key,
          child: SizedBox(
            width: size,
            height: size,
            child: art,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final bytes = await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    return image.toByteData(format: ui.ImageByteFormat.png);
  });
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  expect(File(path).lengthSync(), greaterThan(2000));
}

void main() {
  testWidgets('generate fish_rice icons', (tester) async {
    Directory('assets/icon').createSync(recursive: true);

    await capture(
      tester,
      Container(
        decoration: const BoxDecoration(gradient: _background),
        child: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: _glow),
              ),
            ),
            const Center(child: FishRiceArt(size: 800)),
          ],
        ),
      ),
      'assets/icon/app_icon.png',
    );

    await capture(
      tester,
      const Center(
        child: FishRiceArt(size: 640),
      ),
      'assets/icon/app_icon_foreground.png',
    );

    await capture(
      tester,
      Center(
        child: Container(
          width: 860,
          height: 860,
          padding: const EdgeInsets.all(64),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(200),
            gradient: _background,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF071724).withValues(alpha: 0.45),
                blurRadius: 42,
                offset: const Offset(0, 18),
              ),
            ],
          ),
          child: const Center(child: FishRiceArt(size: 732)),
        ),
      ),
      'assets/icon/app_icon_macos.png',
    );
  });
}
