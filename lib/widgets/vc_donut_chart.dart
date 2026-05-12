import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class DonutSegment {
  final String label;
  final double value;
  final Color color;
  final String emoji;
  const DonutSegment({
    required this.label,
    required this.value,
    required this.color,
    required this.emoji,
  });
}

/// Animated donut chart — shows how the user's volunteering is distributed
/// across cause categories.
/// Insight: reveals which cause areas the user is most engaged with so they
/// can discover new opportunities in under-represented categories.
class VCDonutChart extends StatefulWidget {
  final List<DonutSegment> segments;
  final String centerValue;
  final String centerLabel;

  const VCDonutChart({
    super.key,
    required this.segments,
    required this.centerValue,
    required this.centerLabel,
  });

  @override
  State<VCDonutChart> createState() => _VCDonutChartState();
}

class _VCDonutChartState extends State<VCDonutChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1300));
    _progress =
        CurvedAnimation(parent: _ctrl, curve: Curves.easeOutQuart);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total =
        widget.segments.fold(0.0, (s, e) => s + e.value);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // ── Donut ──
        SizedBox(
          width: 140,
          height: 140,
          child: AnimatedBuilder(
            animation: _progress,
            builder: (ctx, child) => CustomPaint(
              painter: _DonutPainter(
                segments: widget.segments,
                progress: _progress.value,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.centerValue,
                      style: AppTheme.headlineMedium.copyWith(
                        color: AppTheme.primary,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      widget.centerLabel,
                      textAlign: TextAlign.center,
                      style: AppTheme.labelSmall.copyWith(fontSize: 10),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppTheme.md),
        // ── Legend ──
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: widget.segments.map((s) {
              final pct = total == 0
                  ? 0.0
                  : (s.value / total) * 100;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: s.color,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        '${s.emoji} ${s.label}',
                        style: AppTheme.labelSmall.copyWith(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${pct.round()}%',
                      style: AppTheme.labelSmall.copyWith(
                        color: s.color,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<DonutSegment> segments;
  final double progress;
  static const double _stroke = 24;
  static const double _gap = 0.05;

  const _DonutPainter({required this.segments, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (segments.isEmpty || progress == 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide / 2) - _stroke / 2 - 4;
    final total = segments.fold(0.0, (s, e) => s + e.value);
    if (total == 0) return;

    // Background ring
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppTheme.divider.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke,
    );

    double startAngle = -math.pi / 2;
    for (final seg in segments) {
      final sweep =
          (seg.value / total) * 2 * math.pi * progress - _gap;
      if (sweep <= 0) continue;

      // Glow layer
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle + _gap / 2,
        sweep,
        false,
        Paint()
          ..color = seg.color.withValues(alpha: 0.18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = _stroke + 6
          ..strokeCap = StrokeCap.round,
      );

      // Main arc
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle + _gap / 2,
        sweep,
        false,
        Paint()
          ..color = seg.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = _stroke
          ..strokeCap = StrokeCap.round,
      );

      startAngle += sweep + _gap;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.progress != progress || old.segments != segments;
}
