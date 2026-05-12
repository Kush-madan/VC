import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Animated stat card — value counts up from zero when first built.
class VCStat extends StatelessWidget {
  final String emoji;
  final String label;
  final double value;
  final bool isInt;
  final List<Color> colors;

  const VCStat({
    super.key,
    required this.emoji,
    required this.label,
    required this.value,
    required this.colors,
    this.isInt = false,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutQuart,
      builder: (_, v, _) {
        final display = isInt ? '${v.round()}' : v.toStringAsFixed(1);
        return Container(
          padding: const EdgeInsets.symmetric(
              vertical: AppTheme.md, horizontal: AppTheme.sm),
          decoration: BoxDecoration(
            gradient: LinearGradient(
                colors: colors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            boxShadow: [
              BoxShadow(
                color: colors[0].withValues(alpha: 0.32),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(height: AppTheme.xs),
              Text(display,
                  style: AppTheme.headlineMedium
                      .copyWith(color: Colors.white, fontSize: 20)),
              const SizedBox(height: 2),
              Text(label,
                  textAlign: TextAlign.center,
                  style:
                      AppTheme.labelSmall.copyWith(color: Colors.white70, fontSize: 11)),
            ],
          ),
        );
      },
    );
  }
}
