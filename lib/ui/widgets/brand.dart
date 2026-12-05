import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// fish_rice 的品牌标记：一条圆滚滚的鲸鱼趴在米饭碗上。
class FishRiceMark extends StatelessWidget {
  final double size;
  final bool withBackground;

  const FishRiceMark({super.key, this.size = 52, this.withBackground = true});

  @override
  Widget build(BuildContext context) {
    final mark = FishRiceArt(size: size);
    if (!withBackground) return SizedBox.square(dimension: size, child: mark);
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.07),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1C5878), Color(0xFF0B2A3E), Color(0xFF061523)],
          stops: [0, 0.55, 1],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.12),
          width: math.max(1, size * 0.012),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B2A40).withValues(alpha: 0.32),
            blurRadius: size * 0.26,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      child: mark,
    );
  }
}

/// 不带背景的鲸鱼 + 米饭插画，可用于图标和装饰。
class FishRiceArt extends StatelessWidget {
  final double size;

  const FishRiceArt({super.key, this.size = 200});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _FishRicePainter());
  }
}

class _FishRicePainter extends CustomPainter {
  // 鲸鱼：DeepSeek 蓝，圆润饱满
  static const _whaleTop = Color(0xFF7CB6FF);
  static const _whaleMid = Color(0xFF4D8BFF);
  static const _whaleLow = Color(0xFF2B5FE0);
  static const _belly = Color(0xFFEAF4FF);
  static const _fin = Color(0xFF3D72E8);
  static const _blush = Color(0xFFFF9AA8);

  // 米饭与碗
  static const _riceTop = Color(0xFFFFFFFF);
  static const _riceLow = Color(0xFFF7F2E9);
  static const _bowlTop = Color(0xFFFFFFFF);
  static const _bowlLow = Color(0xFFDCE6F2);
  static const _bowlBand = Color(0xFF4D8BFF);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.save();
    _paintHalo(canvas, w, h);
    _paintRice(canvas, w, h);
    _paintBowl(canvas, w, h);
    _paintWhale(canvas, w, h);
    _paintSpout(canvas, w, h);
    canvas.restore();
  }

  void _paintHalo(Canvas canvas, double w, double h) {
    final rect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.66),
      width: w * 0.86,
      height: h * 0.42,
    );
    canvas.drawOval(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF2D6483).withValues(alpha: 0.55),
            const Color(0xFF2D6483).withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
  }

  /// 蓬松的米饭，圆圆的像 emoji 里的饭团。
  void _paintRice(Canvas canvas, double w, double h) {
    final rice = Path()
      ..moveTo(w * 0.215, h * 0.720)
      ..cubicTo(
        w * 0.206,
        h * 0.612,
        w * 0.292,
        h * 0.548,
        w * 0.374,
        h * 0.568,
      )
      ..cubicTo(
        w * 0.416,
        h * 0.510,
        w * 0.544,
        h * 0.504,
        w * 0.588,
        h * 0.566,
      )
      ..cubicTo(
        w * 0.690,
        h * 0.544,
        w * 0.786,
        h * 0.606,
        w * 0.785,
        h * 0.720,
      )
      ..close();

    canvas.drawPath(
      rice,
      Paint()
        ..isAntiAlias = true
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_riceTop, Color(0xFFFFFFFF), _riceLow],
          stops: [0, 0.48, 1],
        ).createShader(Rect.fromLTRB(w * 0.2, h * 0.5, w * 0.8, h * 0.72)),
    );

    // 淡淡的米粒凹痕，保持 emoji 的干净感
    canvas.save();
    canvas.clipPath(rice);
    final shade = Paint()
      ..color = const Color(0xFFE9E1D3).withValues(alpha: 0.45);
    for (final g in const [
      [0.33, 0.628, -0.2],
      [0.45, 0.592, 0.1],
      [0.57, 0.604, -0.1],
      [0.68, 0.640, 0.2],
      [0.39, 0.670, 0.15],
      [0.52, 0.664, -0.15],
      [0.63, 0.682, 0.1],
    ]) {
      final center = Offset(w * g[0], h * g[1]);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(g[2]);
      canvas.translate(-center.dx, -center.dy);
      canvas.drawOval(
        Rect.fromCenter(center: center, width: w * 0.040, height: h * 0.015),
        shade,
      );
      canvas.restore();
    }
    canvas.restore();
  }

  /// 白瓷碗，带一圈蓝色花纹。
  void _paintBowl(Canvas canvas, double w, double h) {
    final bowl = Path()
      ..moveTo(w * 0.150, h * 0.720)
      ..quadraticBezierTo(w * 0.5, h * 0.676, w * 0.850, h * 0.720)
      ..cubicTo(w * 0.834, h * 0.836, w * 0.708, h * 0.936, w * 0.5, h * 0.936)
      ..cubicTo(
        w * 0.292,
        h * 0.936,
        w * 0.166,
        h * 0.836,
        w * 0.150,
        h * 0.720,
      )
      ..close();

    canvas.drawPath(
      bowl,
      Paint()
        ..isAntiAlias = true
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_bowlTop, Color(0xFFF3F7FC), _bowlLow],
          stops: [0, 0.42, 1],
        ).createShader(Rect.fromLTRB(w * 0.14, h * 0.68, w * 0.86, h * 0.94)),
    );

    // 蓝色花纹带
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.172, h * 0.784)
        ..quadraticBezierTo(w * 0.5, h * 0.756, w * 0.828, h * 0.784),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.020
        ..strokeCap = StrokeCap.round
        ..color = _bowlBand.withValues(alpha: 0.85),
    );

    // 碗口厚边
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.150, h * 0.720)
        ..quadraticBezierTo(w * 0.5, h * 0.676, w * 0.850, h * 0.720),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.018
        ..strokeCap = StrokeCap.round
        ..color = Colors.white,
    );
  }

  void _paintWhale(Canvas canvas, double w, double h) {
    // 尾巴：圆润的两片
    final tail = Path()
      ..moveTo(w * 0.222, h * 0.396)
      ..cubicTo(
        w * 0.150,
        h * 0.332,
        w * 0.092,
        h * 0.310,
        w * 0.058,
        h * 0.322,
      )
      ..cubicTo(
        w * 0.090,
        h * 0.380,
        w * 0.100,
        h * 0.410,
        w * 0.072,
        h * 0.442,
      )
      ..cubicTo(
        w * 0.118,
        h * 0.452,
        w * 0.172,
        h * 0.440,
        w * 0.226,
        h * 0.424,
      )
      ..close();
    canvas.drawPath(
      tail,
      Paint()
        ..isAntiAlias = true
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [_whaleLow, _whaleMid],
        ).createShader(Rect.fromLTRB(w * 0.05, h * 0.30, w * 0.24, h * 0.45)),
    );

    // 背鳍：小小的圆三角
    final fin = Path()
      ..moveTo(w * 0.420, h * 0.292)
      ..quadraticBezierTo(w * 0.470, h * 0.234, w * 0.536, h * 0.274)
      ..quadraticBezierTo(w * 0.486, h * 0.292, w * 0.420, h * 0.292)
      ..close();
    canvas.drawPath(fin, Paint()..color = _fin);

    // 圆滚滚的身体
    final body = Path()
      ..moveTo(w * 0.216, h * 0.398)
      ..cubicTo(
        w * 0.216,
        h * 0.286,
        w * 0.360,
        h * 0.228,
        w * 0.508,
        h * 0.232,
      )
      ..cubicTo(
        w * 0.686,
        h * 0.236,
        w * 0.826,
        h * 0.314,
        w * 0.844,
        h * 0.406,
      )
      ..cubicTo(
        w * 0.826,
        h * 0.498,
        w * 0.686,
        h * 0.566,
        w * 0.508,
        h * 0.562,
      )
      ..cubicTo(
        w * 0.360,
        h * 0.558,
        w * 0.216,
        h * 0.510,
        w * 0.216,
        h * 0.398,
      )
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..isAntiAlias = true
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_whaleTop, _whaleMid, _whaleLow],
          stops: [0, 0.52, 1],
        ).createShader(Rect.fromLTRB(w * 0.21, h * 0.22, w * 0.85, h * 0.57)),
    );

    // 肚子：奶白的大椭圆
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.520, h * 0.472),
        width: w * 0.460,
        height: h * 0.130,
      ),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_belly, Color(0xFFCDE2FF)],
        ).createShader(Rect.fromLTRB(w * 0.29, h * 0.40, w * 0.75, h * 0.54)),
    );

    // 身体顶部高光
    canvas.save();
    canvas.clipPath(body);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.44, h * 0.285),
        width: w * 0.42,
        height: h * 0.075,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.30),
    );
    canvas.restore();

    // 眼睛：emoji 式的大眼睛
    final eye = Offset(w * 0.688, h * 0.370);
    canvas.drawCircle(eye, w * 0.062, Paint()..color = Colors.white);
    canvas.drawCircle(
      eye.translate(w * 0.008, h * 0.006),
      w * 0.033,
      Paint()..color = const Color(0xFF123052),
    );
    canvas.drawCircle(
      eye.translate(w * 0.021, h * -0.014),
      w * 0.012,
      Paint()..color = Colors.white,
    );

    // 腮红
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.788, h * 0.430),
        width: w * 0.064,
        height: h * 0.026,
      ),
      Paint()..color = _blush.withValues(alpha: 0.6),
    );

    // 微笑
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.690, h * 0.444)
        ..quadraticBezierTo(w * 0.718, h * 0.480, w * 0.752, h * 0.444),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.009
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF1B4B86),
    );
  }

  /// 鲸鱼头顶喷出的小水花。
  void _paintSpout(Canvas canvas, double w, double h) {
    canvas.drawCircle(
      Offset(w * 0.520, h * 0.198),
      w * 0.024,
      Paint()..color = Colors.white.withValues(alpha: 0.75),
    );
    canvas.drawCircle(
      Offset(w * 0.466, h * 0.160),
      w * 0.014,
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
    canvas.drawCircle(
      Offset(w * 0.578, h * 0.154),
      w * 0.016,
      Paint()..color = const Color(0xFF38D8C4).withValues(alpha: 0.7),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
