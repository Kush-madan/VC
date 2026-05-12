import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import 'vc_button.dart';

/// Animated empty-state: icon scales in, content fades up.
class VCEmptyState extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const VCEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  State<VCEmptyState> createState() => _VCEmptyStateState();
}

class _VCEmptyStateState extends State<VCEmptyState>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _iconScale;
  late Animation<double> _contentFade;
  late Animation<Offset> _contentSlide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _iconScale = CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.55, curve: Curves.elasticOut));
    _contentFade = CurvedAnimation(
        parent: _ctrl, curve: const Interval(0.35, 0.9, curve: Curves.easeOut));
    _contentSlide = Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero)
        .animate(CurvedAnimation(
            parent: _ctrl,
            curve: const Interval(0.35, 0.9, curve: Curves.easeOut)));
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: _iconScale,
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primary.withValues(alpha: 0.10),
                      AppTheme.primaryLight.withValues(alpha: 0.06),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.primary.withValues(alpha: 0.12),
                    width: 1.5,
                  ),
                ),
                child: Icon(widget.icon, size: 40, color: AppTheme.primary),
              ),
            ),
            const SizedBox(height: AppTheme.lg),
            SlideTransition(
              position: _contentSlide,
              child: FadeTransition(
                opacity: _contentFade,
                child: Column(
                  children: [
                    Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      style: AppTheme.titleLarge,
                    ),
                    const SizedBox(height: AppTheme.sm),
                    Text(
                      widget.subtitle,
                      textAlign: TextAlign.center,
                      style: AppTheme.bodyMedium,
                    ),
                    if (widget.actionLabel != null && widget.onAction != null) ...[
                      const SizedBox(height: AppTheme.lg),
                      VCButton(
                        label: widget.actionLabel!,
                        onPressed: widget.onAction,
                        variant: VCButtonVariant.outline,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
