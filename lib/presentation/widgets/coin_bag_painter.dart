import 'dart:math' as math;

import 'package:flutter/material.dart';

/// コイン袋を描画する CustomPainter。
///
/// [fillRatio]  0.0（空）〜 1.0（満杯）で袋の膨らみが変わる。
/// [animValue]  0.0〜1.0 でループするアニメーション値。
///              呼び出し側が AnimationController.repeat() で渡す。
class CoinBagPainter extends CustomPainter {
  const CoinBagPainter({required this.fillRatio, this.animValue = 0.0});

  final double fillRatio;
  final double animValue;

  // ── 4点星ユーティリティ ────────────────────────────────────────────────────
  static void _star4(Canvas c, Offset center, double r, Color color) {
    if (r <= 0) return;
    final path = Path();
    for (int i = 0; i < 8; i++) {
      final a = i * math.pi / 4 - math.pi / 2;
      final rad = i.isEven ? r : r * 0.38;
      final pt = Offset(center.dx + rad * math.cos(a), center.dy + rad * math.sin(a));
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    c.drawPath(path, Paint()..color = color);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final swell = 1.0 + fillRatio * 0.38;

    // 描画順：背景エフェクト → 袋本体 → 前景エフェクト
    _drawAura(canvas, w, h);
    _drawRays(canvas, w, h);
    _drawShadow(canvas, w, h, swell);
    _drawBagBody(canvas, w, h, swell);
    _drawCrease(canvas, w, h, swell);
    _drawNeck(canvas, w, h);
    _drawRopeAndBow(canvas, w, h);
    _drawYenMark(canvas, w, h, swell);
    _drawShine(canvas, w, h, swell);
    _drawOrbitSparkles(canvas, w, h);
    _drawCoinFountain(canvas, w, h);
  }

  // ── ① 背景オーラ（じんわり脈動）────────────────────────────────────────────
  void _drawAura(Canvas canvas, double w, double h) {
    if (fillRatio < 0.12) return;
    final intensity = ((fillRatio - 0.12) / 0.88).clamp(0.0, 1.0);
    final pulse = 0.80 + 0.20 * math.sin(animValue * math.pi * 2);
    final center = Offset(w * 0.5, h * 0.62);
    final r = w * 0.58 * (1.0 + intensity * 0.72) * pulse;
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFD600).withValues(alpha: 0.38 * intensity * pulse),
            const Color(0xFFFF8F00).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCenter(center: center, width: r * 2, height: r * 2)),
    );
  }

  // ── ② 回転放射光線（長短交互でリッチに）────────────────────────────────────
  void _drawRays(Canvas canvas, double w, double h) {
    if (fillRatio < 0.52) return;
    final intensity = ((fillRatio - 0.52) / 0.48).clamp(0.0, 1.0);
    final center = Offset(w * 0.5, h * 0.635);
    const nRays = 8;
    for (int i = 0; i < nRays; i++) {
      final isLong = i.isEven;
      final angle = i * math.pi * 2 / nRays + animValue * math.pi; // 2s/回転
      final innerR = w * 0.41;
      final outerR = innerR + w * (isLong ? 0.42 : 0.26) * intensity;
      canvas.drawLine(
        Offset(center.dx + innerR * math.cos(angle), center.dy + innerR * math.sin(angle)),
        Offset(center.dx + outerR * math.cos(angle), center.dy + outerR * math.sin(angle)),
        Paint()
          ..color = Colors.amber.withValues(
              alpha: (isLong ? 0.60 : 0.38) * intensity)
          ..strokeWidth = w * (isLong ? 0.058 : 0.036)
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  // ── 袋本体 ──────────────────────────────────────────────────────────────────
  void _drawShadow(Canvas canvas, double w, double h, double swell) {
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.91), width: w * 0.68 * swell, height: h * 0.09),
      Paint()..color = Colors.black.withValues(alpha: 0.14),
    );
  }

  void _drawBagBody(Canvas canvas, double w, double h, double swell) {
    final bodyRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.635),
      width: w * 0.78 * swell,
      height: h * 0.62 * swell,
    );
    canvas.drawOval(
      bodyRect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.4),
          radius: 0.88,
          colors: const [
            Color(0xFFFFF9C4),
            Color(0xFFFFD600),
            Color(0xFFFF8F00),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(bodyRect),
    );
  }

  void _drawCrease(Canvas canvas, double w, double h, double swell) {
    canvas.drawArc(
      Rect.fromCenter(
          center: Offset(w * 0.64, h * 0.64),
          width: w * 0.22 * swell,
          height: h * 0.38 * swell),
      -math.pi * 0.45,
      math.pi * 0.9,
      false,
      Paint()
        ..color = const Color(0xFFE65100).withValues(alpha: 0.22)
        ..strokeWidth = w * 0.014
        ..style = PaintingStyle.stroke,
    );
  }

  void _drawNeck(Canvas canvas, double w, double h) {
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.34, h * 0.35)
        ..quadraticBezierTo(w * 0.37, h * 0.28, w * 0.5, h * 0.27)
        ..quadraticBezierTo(w * 0.63, h * 0.28, w * 0.66, h * 0.35)
        ..quadraticBezierTo(w * 0.61, h * 0.41, w * 0.5, h * 0.42)
        ..quadraticBezierTo(w * 0.39, h * 0.41, w * 0.34, h * 0.35)
        ..close(),
      Paint()..color = const Color(0xFFE65100),
    );
  }

  void _drawRopeAndBow(Canvas canvas, double w, double h) {
    final ropePaint = Paint()
      ..color = const Color(0xFF6D4C41)
      ..strokeWidth = w * 0.048
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.29), width: w * 0.35, height: h * 0.11),
      math.pi * 0.1,
      math.pi * 0.8,
      false,
      ropePaint,
    );
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(w * 0.34, h * 0.21), width: w * 0.22, height: h * 0.1),
        Paint()..color = const Color(0xFF6D4C41));
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(w * 0.66, h * 0.21), width: w * 0.22, height: h * 0.1),
        Paint()..color = const Color(0xFF6D4C41));
    canvas.drawCircle(Offset(w * 0.5, h * 0.235), w * 0.06,
        Paint()..color = const Color(0xFF4E342E));
  }

  void _drawYenMark(Canvas canvas, double w, double h, double swell) {
    final tp = TextPainter(
      text: TextSpan(
        text: '¥',
        style: TextStyle(
          color: const Color(0xFFE65100).withValues(alpha: 0.65),
          fontSize: w * 0.28,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(w * 0.5 - tp.width / 2,
          h * 0.52 + (swell - 1.0) * h * 0.12 - tp.height / 2),
    );
  }

  void _drawShine(Canvas canvas, double w, double h, double swell) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.36, h * 0.51 + (swell - 1.0) * h * 0.06),
        width: w * 0.16,
        height: h * 0.12,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );
  }

  // ── ③ 軌道スパークル（楕円軌道をくるくる）──────────────────────────────────
  void _drawOrbitSparkles(Canvas canvas, double w, double h) {
    if (fillRatio < 0.22) return;
    final intensity = ((fillRatio - 0.22) / 0.78).clamp(0.0, 1.0);
    final count = 2 + (intensity * 4).floor();
    final center = Offset(w * 0.5, h * 0.55);
    final rx = w * 0.57;
    final ry = h * 0.43;
    for (int i = 0; i < count; i++) {
      final angle = i * math.pi * 2 / count + animValue * math.pi * 2;
      final pos = Offset(center.dx + rx * math.cos(angle), center.dy + ry * math.sin(angle));
      // 袋の後ろに回るとき（sin が正＝下半分）は薄く → 奥行き感
      final depth = ((-math.sin(angle) + 1) / 2).clamp(0.15, 1.0);
      final sz = w * (0.030 + 0.018 * intensity);
      _star4(canvas, pos, sz,
          (i.isEven ? Colors.amber : Colors.white).withValues(alpha: depth));
    }
  }

  // ── ④ コインファウンテン（噴水アニメーション）──────────────────────────────
  void _drawCoinFountain(Canvas canvas, double w, double h) {
    if (fillRatio < 0.80) return;
    final intensity = ((fillRatio - 0.80) / 0.20).clamp(0.0, 1.0);
    // 5本の異なる弧でコインが連続して飛ぶ
    const spreads = [-0.48, -0.22, 0.0, 0.22, 0.48];
    final origin = Offset(w * 0.5, h * 0.285);
    for (int i = 0; i < spreads.length; i++) {
      final phase = (animValue + i / spreads.length) % 1.0;
      final sx = math.sin(phase * math.pi); // 0→1→0 の放物線係数
      // 水平変位（弧の広がり）
      final x = origin.dx + w * spreads[i] * sx;
      // 垂直変位（最大 h*0.4 上に飛ぶ）
      final y = origin.dy - h * 0.40 * math.sin(phase * math.pi);
      final alpha = (sx * intensity).clamp(0.0, 1.0);
      if (alpha < 0.06) continue;
      final r = w * 0.078 * (0.45 + 0.55 * alpha);
      // コイン本体
      canvas.drawCircle(Offset(x, y), r,
          Paint()..color = const Color(0xFFFFD600).withValues(alpha: alpha));
      // コイン縁
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()
          ..color = const Color(0xFFF9A825).withValues(alpha: alpha)
          ..strokeWidth = r * 0.22
          ..style = PaintingStyle.stroke,
      );
      // キラリ光（頂点付近で強く）
      final sparkAlpha = math.sin(phase * math.pi);
      if (sparkAlpha > 0.5) {
        _star4(canvas, Offset(x - r * 0.28, y - r * 0.28), r * 0.32,
            Colors.white.withValues(alpha: (sparkAlpha - 0.5) * 2 * intensity));
      }
    }
  }

  @override
  bool shouldRepaint(covariant CoinBagPainter old) =>
      old.fillRatio != fillRatio || old.animValue != animValue;
}
