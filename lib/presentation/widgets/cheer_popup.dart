import 'dart:math' as math;

import 'package:flutter/material.dart';

// ── エントリーポイント ────────────────────────────────────────────────────────

class CheerPopup {
  static const _messages = [
    'すごーい！',
    'やったね！',
    'さすが！',
    'どんどん行こう！',
    'ナイス！',
    '最高だよ！',
    'がんばってるね！',
    'めちゃくちゃ偉い！',
  ];

  static OverlayEntry? _current;

  /// 50pt マイルストーン達成時に呼び出す。
  static void show(BuildContext context, int points) {
    _current?.remove();
    _current = null;

    final msg = _messages[(points ~/ 50 - 1) % _messages.length];
    OverlayEntry? entry;
    entry = OverlayEntry(
      builder: (_) => _CheerOverlay(
        message: msg,
        points: points,
        onDone: () {
          if (_current == entry) {
            _current?.remove();
            _current = null;
          }
        },
      ),
    );
    _current = entry;
    Overlay.of(context).insert(entry);
  }
}

// ── オーバーレイ本体 ──────────────────────────────────────────────────────────

class _CheerOverlay extends StatefulWidget {
  const _CheerOverlay({
    required this.message,
    required this.points,
    required this.onDone,
  });

  final String message;
  final int points;
  final VoidCallback onDone;

  @override
  State<_CheerOverlay> createState() => _CheerOverlayState();
}

class _CheerOverlayState extends State<_CheerOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  static const _totalMs = 2800;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _totalMs),
    );

    // 飛び出し → 静止 → フェードアウト
    _scale = TweenSequence([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.elasticOut)),
        weight: 32,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 50),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.85)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 18,
      ),
    ]).animate(_ctrl);

    _fade = TweenSequence([
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 72),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 28,
      ),
    ]).animate(_ctrl);

    _ctrl.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) => Opacity(
            opacity: _fade.value,
            child: Center(
              child: Transform.scale(
                scale: _scale.value,
                child: _CheerCard(message: widget.message, points: widget.points),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── カード ────────────────────────────────────────────────────────────────────

class _CheerCard extends StatelessWidget {
  const _CheerCard({required this.message, required this.points});

  final String message;
  final int points;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 24,
            spreadRadius: 2,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── 吹き出し ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFCE4EC),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(0xFFAD1457),
              ),
            ),
          ),
          // 吹き出しの三角ポインター
          CustomPaint(
            size: const Size(18, 9),
            painter: _TrianglePainter(const Color(0xFFFCE4EC)),
          ),
          const SizedBox(height: 4),
          // ── キャラクター ──
          SizedBox(
            width: 120,
            height: 148,
            child: CustomPaint(painter: _CharacterPainter()),
          ),
          const SizedBox(height: 8),
          // ── 達成ポイント ──
          Text(
            '$points pt 達成！🎉',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

// ── 吹き出し三角 ──────────────────────────────────────────────────────────────

class _TrianglePainter extends CustomPainter {
  const _TrianglePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(size.width / 2, size.height)
        ..lineTo(size.width, 0)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ── キャラクター CustomPainter ────────────────────────────────────────────────
//
//  ルミちゃん：元気いっぱいの応援キャラ
//  ・黒髪ショートボブ ＋ アホ毛 ＋ ヘアアクセ（星ピン・リボン）
//  ・パープルの大きな瞳 ＋ 白ハイライト
//  ・両手を上げてポンポンを持つ
//  ・紫のドレスにピンクのリボン

class _CharacterPainter extends CustomPainter {
  const _CharacterPainter();

  // ── 4点星 ──────────────────────────────────────────────────────────────────
  void _star4(Canvas c, Offset center, double r, Color color) {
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

  // ── ポンポン ────────────────────────────────────────────────────────────────
  void _pomPom(Canvas c, Offset center, double r, Color c1, Color c2) {
    for (int i = 0; i < 14; i++) {
      final a = i * math.pi * 2 / 14;
      c.drawLine(
        center,
        Offset(center.dx + r * math.cos(a), center.dy + r * math.sin(a)),
        Paint()
          ..color = i.isEven ? c1 : c2
          ..strokeWidth = r * 0.3
          ..strokeCap = StrokeCap.round,
      );
    }
    c.drawCircle(center, r * 0.24, Paint()..color = c1);
  }

  // ── リボン ──────────────────────────────────────────────────────────────────
  void _bow(Canvas c, Offset center, double r, Color color, Color knot) {
    final p = Paint()..color = color;
    c.drawOval(Rect.fromCenter(center: Offset(center.dx - r * 0.7, center.dy), width: r * 1.1, height: r * 0.65), p);
    c.drawOval(Rect.fromCenter(center: Offset(center.dx + r * 0.7, center.dy), width: r * 1.1, height: r * 0.65), p);
    c.drawCircle(center, r * 0.22, Paint()..color = knot);
  }

  // ── 目 ─────────────────────────────────────────────────────────────────────
  void _eye(Canvas c, Offset center, double rx, double ry) {
    // 白目
    c.drawOval(Rect.fromCenter(center: center, width: rx * 2, height: ry * 2),
        Paint()..color = Colors.white);
    // 虹彩（パープル）
    c.drawCircle(center, rx * 0.62, Paint()..color = const Color(0xFF7B1FA2));
    // 瞳孔
    c.drawCircle(center, rx * 0.36, Paint()..color = Colors.black);
    // ハイライト大
    c.drawCircle(Offset(center.dx + rx * 0.22, center.dy - ry * 0.28), rx * 0.19,
        Paint()..color = Colors.white);
    // ハイライト小
    c.drawCircle(Offset(center.dx - rx * 0.14, center.dy + ry * 0.1), rx * 0.1,
        Paint()..color = Colors.white.withValues(alpha: 0.75));
    // まつ毛（上弧）
    c.drawArc(
      Rect.fromCenter(center: center, width: rx * 2.3, height: ry * 2.3),
      -math.pi * 0.97,
      -math.pi * 1.06,
      false,
      Paint()
        ..color = Colors.black
        ..strokeWidth = rx * 0.23
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // ── 背景スパークル ──────────────────────────────────────────────────────
    _star4(canvas, Offset(w * 0.07, h * 0.13), w * 0.055, Colors.amber);
    _star4(canvas, Offset(w * 0.93, h * 0.1), w * 0.048, Colors.pinkAccent);
    _star4(canvas, Offset(w * 0.05, h * 0.55), w * 0.038, Colors.lightBlueAccent);
    _star4(canvas, Offset(w * 0.95, h * 0.5), w * 0.042, Colors.amber);
    _star4(canvas, Offset(w * 0.15, h * 0.88), w * 0.032, Colors.pinkAccent);
    _star4(canvas, Offset(w * 0.86, h * 0.85), w * 0.035, Colors.amber);

    // ── ドレス ──────────────────────────────────────────────────────────────
    final dressPath = Path()
      ..moveTo(w * 0.37, h * 0.575)
      ..lineTo(w * 0.19, h * 0.97)
      ..quadraticBezierTo(w * 0.5, h * 1.01, w * 0.81, h * 0.97)
      ..lineTo(w * 0.63, h * 0.575)
      ..close();
    canvas.drawPath(dressPath, Paint()..color = const Color(0xFF7C4DFF));

    // ドレスのシェン（左ハイライト）
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.37, h * 0.575)
        ..lineTo(w * 0.3, h * 0.74)
        ..lineTo(w * 0.5, h * 0.7)
        ..lineTo(w * 0.5, h * 0.575)
        ..close(),
      Paint()..color = const Color(0xFF9C6FFF),
    );

    // 衿リボン
    _bow(canvas, Offset(w * 0.5, h * 0.565), w * 0.08,
        const Color(0xFFFF80AB), const Color(0xFFFF4081));

    // ── 腕（両手を高く上げる） ───────────────────────────────────────────────
    final armPaint = Paint()
      ..color = const Color(0xFFFFCBA4)
      ..strokeWidth = w * 0.09
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawPath(
      Path()
        ..moveTo(w * 0.37, h * 0.62)
        ..quadraticBezierTo(w * 0.17, h * 0.57, w * 0.12, h * 0.39),
      armPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.63, h * 0.62)
        ..quadraticBezierTo(w * 0.83, h * 0.57, w * 0.88, h * 0.39),
      armPaint,
    );
    // 手
    canvas.drawCircle(Offset(w * 0.115, h * 0.375), w * 0.055,
        Paint()..color = const Color(0xFFFFCBA4));
    canvas.drawCircle(Offset(w * 0.885, h * 0.375), w * 0.055,
        Paint()..color = const Color(0xFFFFCBA4));

    // ── ポンポン ────────────────────────────────────────────────────────────
    _pomPom(canvas, Offset(w * 0.09, h * 0.27), w * 0.1,
        const Color(0xFFFFD700), const Color(0xFFFFF176));
    _pomPom(canvas, Offset(w * 0.91, h * 0.27), w * 0.1,
        const Color(0xFFE91E63), const Color(0xFFFF80AB));

    // ── 首 ──────────────────────────────────────────────────────────────────
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.5, h * 0.555), width: w * 0.14, height: h * 0.04),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFFFFCBA4),
    );

    // ── 髪（後ろ） ──────────────────────────────────────────────────────────
    final hairPaint = Paint()..color = const Color(0xFF180800);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.35), width: w * 0.58, height: h * 0.43),
      hairPaint,
    );
    // サイド髪
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.25, h * 0.44), width: w * 0.16, height: h * 0.22),
      hairPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.75, h * 0.44), width: w * 0.16, height: h * 0.22),
      hairPaint,
    );
    // アホ毛
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.5, h * 0.155)
        ..quadraticBezierTo(w * 0.58, h * 0.05, w * 0.545, h * 0.005)
        ..quadraticBezierTo(w * 0.43, h * 0.055, w * 0.5, h * 0.155),
      hairPaint,
    );

    // ── 顔（髪の上に重ねる） ─────────────────────────────────────────────────
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.4), width: w * 0.45, height: h * 0.38),
      Paint()..color = const Color(0xFFFFCBA4),
    );

    // ── 前髪 ────────────────────────────────────────────────────────────────
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.28, h * 0.31)
        ..quadraticBezierTo(w * 0.3, h * 0.205, w * 0.4, h * 0.235)
        ..quadraticBezierTo(w * 0.46, h * 0.265, w * 0.5, h * 0.25)
        ..quadraticBezierTo(w * 0.54, h * 0.265, w * 0.6, h * 0.235)
        ..quadraticBezierTo(w * 0.7, h * 0.205, w * 0.72, h * 0.31)
        ..quadraticBezierTo(w * 0.61, h * 0.285, w * 0.5, h * 0.295)
        ..quadraticBezierTo(w * 0.39, h * 0.285, w * 0.28, h * 0.31)
        ..close(),
      hairPaint,
    );

    // ── 目 ──────────────────────────────────────────────────────────────────
    _eye(canvas, Offset(w * 0.36, h * 0.395), w * 0.095, w * 0.074);
    _eye(canvas, Offset(w * 0.64, h * 0.395), w * 0.095, w * 0.074);

    // ── 眉毛 ────────────────────────────────────────────────────────────────
    final browPaint = Paint()
      ..color = const Color(0xFF180800)
      ..strokeWidth = w * 0.027
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.36, h * 0.342), width: w * 0.19, height: h * 0.065),
      -math.pi * 0.85, -math.pi * 0.3, false, browPaint,
    );
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.64, h * 0.342), width: w * 0.19, height: h * 0.065),
      -math.pi * 0.15, math.pi * 0.3, false, browPaint,
    );

    // ── 鼻 ──────────────────────────────────────────────────────────────────
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.447),
      w * 0.018,
      Paint()..color = const Color(0xFFE8956D),
    );

    // ── 口（大きな笑顔・歯・舌） ─────────────────────────────────────────────
    // 白い歯（塗り）
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.476), width: w * 0.24, height: h * 0.1),
      0, math.pi, false,
      Paint()..color = Colors.white,
    );
    // ピンクの口輪郭
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.476), width: w * 0.24, height: h * 0.1),
      0, math.pi, false,
      Paint()
        ..color = const Color(0xFFE91E63)
        ..strokeWidth = w * 0.029
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    // 舌
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.509), width: w * 0.1, height: h * 0.027),
      Paint()..color = const Color(0xFFFF6B6B),
    );

    // ── ほっぺ ───────────────────────────────────────────────────────────────
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.276, h * 0.45), width: w * 0.13, height: h * 0.057),
      Paint()..color = Colors.pink.withValues(alpha: 0.42),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.724, h * 0.45), width: w * 0.13, height: h * 0.057),
      Paint()..color = Colors.pink.withValues(alpha: 0.42),
    );

    // ── ヘアアクセサリー ─────────────────────────────────────────────────────
    // 右：金の星ピン
    _star4(canvas, Offset(w * 0.725, h * 0.245), w * 0.068, const Color(0xFFFFD700));
    _star4(canvas, Offset(w * 0.725, h * 0.245), w * 0.033, Colors.white);
    // 左：ピンクリボンクリップ
    _bow(canvas, Offset(w * 0.295, h * 0.265), w * 0.07,
        const Color(0xFFFF4081), const Color(0xFFFF80AB));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
