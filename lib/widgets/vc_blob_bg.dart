import 'package:flutter/material.dart';

/// Animated dark-navy + glowing blue-orb background matching the Volunteer Connect design.
/// Place inside a bounded layout (Stack with StackFit.expand, Positioned.fill, etc.)
class VCBlobBg extends StatefulWidget {
  final Widget? child;
  const VCBlobBg({super.key, this.child});

  @override
  State<VCBlobBg> createState() => _VCBlobBgState();
}

class _VCBlobBgState extends State<VCBlobBg> with TickerProviderStateMixin {
  late final AnimationController _ctrlA = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..repeat(reverse: true);

  late final AnimationController _ctrlB = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrlA.dispose();
    _ctrlB.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_ctrlA, _ctrlB]),
      builder: (_, child) => CustomPaint(
        painter: _BlobPainter(_ctrlA.value, _ctrlB.value),
        size: Size.infinite,
        child: child,
      ),
      child: widget.child,
    );
  }
}

class _BlobPainter extends CustomPainter {
  final double floatA, floatB;
  _BlobPainter(this.floatA, this.floatB);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bgRect = Rect.fromLTWH(0, 0, w, h);

    // ── Dark navy background ─────────────────────────────────────────────────
    canvas.drawRect(
      bgRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF080C1E), Color(0xFF0A0F28), Color(0xFF0D1232)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(bgRect),
    );

    // ── Large central orb — dominant blue glow (floatA) ─────────────────────
    final s1r = w * 0.32 + 8 * floatA;
    final s1x = w * 0.50 + 8 * floatA;
    final s1y = h * 0.38 - 12 * floatA;
    _drawOrb(canvas, s1x, s1y, s1r, bright: true);

    // ── Medium orb — upper right (floatB) ───────────────────────────────────
    final s2r = w * 0.17 + 4 * floatB;
    final s2x = w * 0.83 - 7 * floatB;
    final s2y = h * 0.14 + 9 * floatB;
    _drawOrb(canvas, s2x, s2y, s2r, bright: false);

    // ── Small orb — lower left (reversed floatA) ────────────────────────────
    final s3r = w * 0.11;
    final s3x = w * 0.13 + 4 * (1 - floatA);
    final s3y = h * 0.70 - 7 * (1 - floatA);
    _drawOrb(canvas, s3x, s3y, s3r, bright: false);

    // ── Tiny accent orbs ─────────────────────────────────────────────────────
    _drawOrb(canvas, w * 0.88, h * 0.56, w * 0.055 + 2 * floatB, bright: false);
    _drawOrb(canvas, w * 0.08, h * 0.22, w * 0.040, bright: false);

    // ── Tiny star dots ───────────────────────────────────────────────────────
    canvas.drawCircle(
      Offset(w * 0.78, h * 0.10),
      w * 0.013,
      Paint()..color = const Color(0xFF4B6AEA).withValues(alpha: 0.60),
    );
    canvas.drawCircle(
      Offset(w * 0.25, h * 0.86),
      w * 0.009,
      Paint()..color = Colors.white.withValues(alpha: 0.25),
    );
    canvas.drawCircle(
      Offset(w * 0.60, h * 0.82),
      w * 0.007,
      Paint()..color = Colors.white.withValues(alpha: 0.20),
    );
  }

  void _drawOrb(Canvas canvas, double cx, double cy, double r,
      {required bool bright}) {
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.25, -0.25),
          radius: 0.90,
          colors: bright
              ? [
                  const Color(0xFF4B6AEA).withValues(alpha: 0.85),
                  const Color(0xFF2A45CC).withValues(alpha: 0.65),
                  const Color(0xFF1225A0).withValues(alpha: 0.28),
                  Colors.transparent,
                ]
              : [
                  const Color(0xFF253070).withValues(alpha: 0.60),
                  const Color(0xFF181F55).withValues(alpha: 0.40),
                  const Color(0xFF0E1540).withValues(alpha: 0.15),
                  Colors.transparent,
                ],
          stops: const [0.0, 0.45, 0.72, 1.0],
        ).createShader(rect),
    );
    if (bright) {
      canvas.drawCircle(
        Offset(cx - r * 0.28, cy - r * 0.28),
        r * 0.18,
        Paint()..color = Colors.white.withValues(alpha: 0.20),
      );
    }
  }

  @override
  bool shouldRepaint(_BlobPainter old) =>
      floatA != old.floatA || floatB != old.floatB;
}
