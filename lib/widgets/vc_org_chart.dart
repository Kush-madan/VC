import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class OrgContribution {
  final String name;
  final int capacity;
  final int registered;
  final List<Color> colors;
  const OrgContribution({
    required this.name,
    required this.capacity,
    required this.registered,
    required this.colors,
  });
  double get fillRate => capacity == 0 ? 0 : registered / capacity;
}

/// Animated staggered horizontal-bar chart for organisation volunteer capacity.
/// Insight: shows which organisations are engaging the most volunteers and how
/// full each one's slots are (fill rate = urgency to sign up).
class VCOrgChart extends StatefulWidget {
  final List<OrgContribution> data;
  const VCOrgChart({super.key, required this.data});

  @override
  State<VCOrgChart> createState() => _VCOrgChartState();
}

class _VCOrgChartState extends State<VCOrgChart> with TickerProviderStateMixin {
  late List<AnimationController> _ctrls;
  late List<Animation<double>> _anims;

  @override
  void initState() {
    super.initState();
    _ctrls = List.generate(
      widget.data.length,
      (_) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 950),
      ),
    );
    _anims = _ctrls
        .map((c) => CurvedAnimation(parent: c, curve: Curves.easeOutQuart))
        .toList();
    _stagger();
  }

  void _stagger() {
    for (int i = 0; i < _ctrls.length; i++) {
      Future.delayed(Duration(milliseconds: 70 * i), () {
        if (mounted) _ctrls[i].forward();
      });
    }
  }

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final maxCap = widget.data.isEmpty
        ? 1
        : widget.data.map((o) => o.capacity).reduce(math.max);
    return Column(
      children: List.generate(widget.data.length, (i) {
        final org = widget.data[i];
        return AnimatedBuilder(
          animation: _anims[i],
          builder: (ctx, child) => _OrgBar(
            org: org,
            maxCap: maxCap.toDouble(),
            progress: _anims[i].value,
            rank: i + 1,
          ),
        );
      }),
    );
  }
}

class _OrgBar extends StatelessWidget {
  final OrgContribution org;
  final double maxCap;
  final double progress;
  final int rank;
  const _OrgBar(
      {required this.org,
      required this.maxCap,
      required this.progress,
      required this.rank});

  Color get _fillColor {
    if (org.fillRate >= 0.8) return AppTheme.error;
    if (org.fillRate >= 0.5) return AppTheme.warning;
    return AppTheme.success;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: LayoutBuilder(builder: (_, constraints) {
        final w = constraints.maxWidth;
        final capW = (org.capacity / maxCap) * w * progress;
        final regW = (org.registered / maxCap) * w * progress;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Label row
            Row(children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: org.colors),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Center(
                  child: Text(
                    '$rank',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  org.name,
                  style: AppTheme.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                      fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${org.registered}/${org.capacity}',
                style: AppTheme.labelSmall
                    .copyWith(color: AppTheme.textSecondary),
              ),
            ]),
            const SizedBox(height: 6),
            // Bar
            Stack(
              clipBehavior: Clip.none,
              children: [
                // Capacity track
                Container(
                  height: 10,
                  width: capW.clamp(0, w),
                  decoration: BoxDecoration(
                    color: org.colors[0].withValues(alpha: 0.12),
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusFull),
                  ),
                ),
                // Fill bar
                Container(
                  height: 10,
                  width: regW.clamp(0, w),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: org.colors),
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusFull),
                    boxShadow: [
                      BoxShadow(
                        color: org.colors[0].withValues(alpha: 0.28),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            // Fill rate label
            Row(children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: _fillColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                '${(org.fillRate * 100 * progress).round()}% filled',
                style: AppTheme.labelSmall.copyWith(
                    color: _fillColor, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              Text(
                '${org.capacity} volunteer slots',
                style:
                    AppTheme.labelSmall.copyWith(color: AppTheme.textHint),
              ),
            ]),
          ],
        );
      }),
    );
  }
}
