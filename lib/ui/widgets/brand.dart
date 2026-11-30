import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// fish_rice 的品牌标记：一条胖鱼趴在饭碗上。
class FishRiceMark extends StatelessWidget {
  final double size;
  final bool withBackground;

  const FishRiceMark({
    super.key,
    this.size = 52,
    this.withBackground = true,
  });

  @override
  Widget build(BuildContext context) {
    final mark = FishRiceArt(size: size);
    if (!withBackground) return SizedBox.square(dimension: size, child: mark);
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.07),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B4A6E), Color(0xFF081E2F)],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B2A40).withValues(alpha: 0.35),
            blurRadius: size * 0.28,
            offset: Offset(0, size * 0.12),
          ),
        ],
      ),
      child: mark,
    );
  }
}

/// 不带背景的鱼 + 饭碗插画，可用于图标和装饰。
class FishRiceArt extends StatelessWidget {
  final double size;

  const FishRiceArt({super.key, this.size = 200});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _FishRicePainter(),
    );
  }
}

class _FishRicePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..isAntiAlias = true;

    // 饭碗主体
    final bowl = Path()
      ..moveTo(w * 0.17, h * 0.63)
      ..quadraticBezierTo(w * 0.19, h * 0.86, w * 0.5, h * 0.89)
      ..quadraticBezierTo(w * 0.81, h * 0.86, w * 0.83, h * 0.63)
      ..close();
    paint.shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFFFF9EA), Color(0xFFE6D5B3)],
    ).createShader(Rect.fromLTWH(w * 0.17, h * 0.6, w * 0.66, h * 0.3));
    canvas.drawPath(bowl, paint);
    paint
      ..shader = null
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.014
      ..color = const Color(0xFF0B2A40).withValues(alpha: 0.22);
    canvas.drawPath(bowl, paint);
    paint.style = PaintingStyle.fill;

    // 碗口内圈
    paint.color = const Color(0xFFD9C7A3);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.63),
        width: w * 0.62,
        height: h * 0.13,
      ),
      paint,
    );

    // 米饭堆
    final rice = Path()
      ..moveTo(w * 0.235, h * 0.625)
      ..quadraticBezierTo(w * 0.28, h * 0.46, w * 0.39, h * 0.51)
      ..quadraticBezierTo(w * 0.46, h * 0.40, w * 0.54, h * 0.49)
      ..quadraticBezierTo(w * 0.64, h * 0.42, w * 0.71, h * 0.51)
      ..quadraticBezierTo(w * 0.765, h * 0.48, w * 0.765, h * 0.625)
      ..close();
    paint.shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFFFFFFF), Color(0xFFF4E9D1)],
    ).createShader(Rect.fromLTWH(w * 0.23, h * 0.4, w * 0.54, h * 0.23));
    canvas.drawPath(rice, paint);
    paint.shader = null;

    // 米粒高光
    paint.color = const Color(0xFFFFFFFF).withValues(alpha: 0.85);
    for (final grain in const [
      [0.35, 0.53],
      [0.45, 0.50],
      [0.58, 0.52],
      [0.66, 0.55],
      [0.51, 0.57],
      [0.40, 0.58],
    ]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * grain[0], h * grain[1]),
          width: w * 0.055,
          height: h * 0.028,
        ),
        paint,
      );
    }

    // 鱼尾
    final tail = Path()
      ..moveTo(w * 0.30, h * 0.375)
      ..lineTo(w * 0.17, h * 0.29)
      ..quadraticBezierTo(w * 0.215, h * 0.375, w * 0.17, h * 0.455)
      ..close();
    paint.shader = const LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [Color(0xFFFFC27A), Color(0xFFFF8A3D)],
    ).createShader(Rect.fromLTWH(w * 0.16, h * 0.28, w * 0.16, h * 0.19));
    canvas.drawPath(tail, paint);

    // 鱼身
    final bodyRect = Rect.fromCenter(
      center: Offset(w * 0.505, h * 0.375),
      width: w * 0.43,
      height: h * 0.215,
    );
    paint.shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFFC078), Color(0xFFFF7A2F)],
    ).createShader(bodyRect);
    canvas.drawOval(bodyRect, paint);
    paint.shader = null;

    // 肚皮
    paint.color = const Color(0xFFFFF0DA);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.525, h * 0.408),
        width: w * 0.29,
        height: h * 0.095,
      ),
      paint,
    );

    // 背鳍
    final fin = Path()
      ..moveTo(w * 0.48, h * 0.272)
      ..quadraticBezierTo(w * 0.545, h * 0.225, w * 0.585, h * 0.285)
      ..quadraticBezierTo(w * 0.525, h * 0.30, w * 0.48, h * 0.272)
      ..close();
    paint.color = const Color(0xFFFF9A4D);
    canvas.drawPath(fin, paint);

    // 眼睛
    canvas.drawCircle(
      Offset(w * 0.60, h * 0.352),
      w * 0.043,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(w * 0.607, h * 0.355),
      w * 0.022,
      Paint()..color = const Color(0xFF12283A),
    );
    canvas.drawCircle(
      Offset(w * 0.613, h * 0.347),
      w * 0.008,
      Paint()..color = Colors.white,
    );

    // 微笑
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.012
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF7A3A10).withValues(alpha: 0.75);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.685, h * 0.405),
        width: w * 0.075,
        height: h * 0.05,
      ),
      math.pi * 0.15,
      math.pi * 0.6,
      false,
      paint,
    );
    paint.style = PaintingStyle.fill;

    // 气泡
    paint.color = Colors.white.withValues(alpha: 0.55);
    canvas.drawCircle(Offset(w * 0.79, h * 0.27), w * 0.018, paint);
    canvas.drawCircle(Offset(w * 0.845, h * 0.225), w * 0.012, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
