import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../models/volunteer_hour.dart';

/// Animated bar chart — bars grow from baseline on entry.
/// Insight: reveals weekly trends and whether the user is volunteering more
/// or less than the previous week (trend arrow + percentage change).
class HoursBarChart extends StatefulWidget {
  final List<VolunteerHour> hours;
  const HoursBarChart({super.key, required this.hours});

  @override
  State<HoursBarChart> createState() => _HoursBarChartState();
}

class _HoursBarChartState extends State<HoursBarChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100));
    _progress =
        CurvedAnimation(parent: _ctrl, curve: Curves.easeOutQuart);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  List<_WeekData> _buildWeeklyData() {
    final now = DateTime.now();
    return List.generate(5, (i) {
      final weekStart =
          now.subtract(Duration(days: now.weekday - 1 + (4 - i) * 7));
      final weekEnd = weekStart.add(const Duration(days: 6));
      final total = widget.hours
          .where((h) =>
              !h.date.isBefore(weekStart) && !h.date.isAfter(weekEnd))
          .fold(0.0, (sum, h) => sum + h.hours);
      return _WeekData(
        label: DateFormat('M/d').format(weekStart),
        hours: total,
        isCurrent: i == 4,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final weeklyData = _buildWeeklyData();
    final maxHours = weeklyData
        .map((e) => e.hours)
        .fold(0.0, (a, b) => a > b ? a : b);
    final trend = _trendInfo(weeklyData);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header row
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Weekly Hours', style: AppTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    _insight(weeklyData),
                    style: AppTheme.bodyMedium.copyWith(
                        color: AppTheme.primary,
                        fontStyle: FontStyle.italic,
                        fontSize: 12),
                  ),
                ],
              ),
            ),
            if (trend != null) _TrendChip(trend: trend),
          ],
        ),
        const SizedBox(height: AppTheme.md),
        // Chart
        SizedBox(
          height: 160,
          child: AnimatedBuilder(
            animation: _progress,
            builder: (_, child) => CustomPaint(
              painter: _BarChartPainter(
                data: weeklyData,
                maxHours: maxHours,
                progress: _progress.value,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        const SizedBox(height: AppTheme.sm),
        // Week labels
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: weeklyData
              .map((w) => Text(
                    w.label,
                    style: AppTheme.labelSmall.copyWith(
                      color: w.isCurrent
                          ? AppTheme.accentDark
                          : AppTheme.textSecondary,
                      fontWeight: w.isCurrent
                          ? FontWeight.w700
                          : FontWeight.normal,
                    ),
                  ))
              .toList(),
        ),
      ],
    );
  }

  String _insight(List<_WeekData> data) {
    final peak = data.reduce((a, b) => a.hours >= b.hours ? a : b);
    if (peak.hours == 0) return 'Log your first hours to see trends here.';
    if (peak.isCurrent) return 'Your best week yet — keep going!';
    return 'Peak: ${peak.hours.toStringAsFixed(1)}h on week of ${peak.label}';
  }

  _TrendData? _trendInfo(List<_WeekData> data) {
    if (data.length < 2) return null;
    final current = data.last.hours;
    final previous = data[data.length - 2].hours;
    if (previous == 0 && current == 0) return null;
    if (previous == 0) {
      return _TrendData(pct: 100, isUp: true, isNew: true);
    }
    final pct = ((current - previous) / previous * 100).round();
    return _TrendData(pct: pct.abs(), isUp: current >= previous, isNew: false);
  }
}

class _TrendData {
  final int pct;
  final bool isUp;
  final bool isNew;
  const _TrendData({required this.pct, required this.isUp, required this.isNew});
}

class _TrendChip extends StatelessWidget {
  final _TrendData trend;
  const _TrendChip({required this.trend});

  @override
  Widget build(BuildContext context) {
    final color = trend.isUp ? AppTheme.success : AppTheme.error;
    final icon =
        trend.isNew ? Icons.star_rounded : (trend.isUp ? Icons.trending_up : Icons.trending_down);
    final label = trend.isNew
        ? 'New this week!'
        : '${trend.isUp ? '+' : '-'}${trend.pct}% vs last week';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTheme.labelSmall.copyWith(
                color: color, fontWeight: FontWeight.w700, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _WeekData {
  final String label;
  final double hours;
  final bool isCurrent;
  const _WeekData(
      {required this.label, required this.hours, required this.isCurrent});
}

class _BarChartPainter extends CustomPainter {
  final List<_WeekData> data;
  final double maxHours;
  final double progress;

  const _BarChartPainter(
      {required this.data, required this.maxHours, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final barCount = data.length;
    final barWidth = (size.width / barCount) * 0.52;
    final gap = (size.width / barCount) * 0.48;
    final maxBarH = size.height - 28;
    final baseY = size.height - 24;

    // Guide lines
    final guidePaint = Paint()
      ..color = AppTheme.divider.withValues(alpha: 0.7)
      ..strokeWidth = 0.8;
    for (int i = 1; i <= 4; i++) {
      final y = baseY - (maxBarH * i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), guidePaint);
    }

    for (int i = 0; i < barCount; i++) {
      final x = i * (barWidth + gap) + gap / 2;
      final rawH = maxHours == 0
          ? 0.0
          : (data[i].hours / maxHours) * maxBarH;
      final h = rawH * progress;

      if (h <= 0) continue;

      // Shadow
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(x + 1, baseY - h + 3, barWidth, h),
          topLeft: const Radius.circular(6),
          topRight: const Radius.circular(6),
        ),
        Paint()
          ..color = (data[i].isCurrent ? AppTheme.accent : AppTheme.primary)
              .withValues(alpha: 0.15)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );

      // Bar
      final barRect =
          Rect.fromLTWH(x, baseY - h, barWidth, h);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          barRect,
          topLeft: const Radius.circular(6),
          topRight: const Radius.circular(6),
        ),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: data[i].isCurrent
                ? [AppTheme.accentLight, AppTheme.accentDark]
                : [AppTheme.primaryLight, AppTheme.primary],
          ).createShader(barRect)
          ..style = PaintingStyle.fill,
      );

      // Current week highlight ring
      if (data[i].isCurrent) {
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            barRect.inflate(1.5),
            topLeft: const Radius.circular(7.5),
            topRight: const Radius.circular(7.5),
          ),
          Paint()
            ..color = AppTheme.accent.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }

      // Hours label on top
      if (progress > 0.7) {
        final labelAlpha = math.min(1.0, (progress - 0.7) / 0.3);
        final tp = TextPainter(
          text: TextSpan(
            text: data[i].hours.toStringAsFixed(1),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: (data[i].isCurrent
                      ? AppTheme.accentDark
                      : AppTheme.primary)
                  .withValues(alpha: labelAlpha),
            ),
          ),
          textDirection: ui.TextDirection.ltr,
        )..layout();
        tp.paint(canvas,
            Offset(x + (barWidth - tp.width) / 2, baseY - h - 15));
      }
    }

    // Baseline
    canvas.drawLine(
      Offset(0, baseY),
      Offset(size.width, baseY),
      Paint()
        ..color = AppTheme.textHint.withValues(alpha: 0.5)
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(_BarChartPainter old) =>
      old.progress != progress || old.maxHours != maxHours;
}
