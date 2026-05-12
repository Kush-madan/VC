import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Branded card with layered shadow, press-lift effect, and crisp border.
class VCCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final double? elevation;

  const VCCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.color,
    this.elevation,
  });

  @override
  State<VCCard> createState() => _VCCardState();
}

class _VCCardState extends State<VCCard> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _elevAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _elevAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeIn),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bg = widget.color ?? AppTheme.cardBg;
    final inner = Padding(
      padding: widget.padding ?? const EdgeInsets.all(AppTheme.md),
      child: widget.child,
    );

    if (widget.onTap == null) {
      return _CardShell(elevation: 0, bg: bg, child: inner);
    }

    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) => _ctrl.reverse(),
      onTapCancel: () => _ctrl.reverse(),
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _elevAnim,
        builder: (_, child) => Transform.scale(
          scale: 1.0 - _elevAnim.value * 0.005,
          child: _CardShell(
            elevation: _elevAnim.value,
            bg: bg,
            child: child!,
          ),
        ),
        child: inner,
      ),
    );
  }
}

class _CardShell extends StatelessWidget {
  final Widget child;
  final double elevation;
  final Color bg;
  const _CardShell({required this.child, required this.elevation, required this.bg});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppTheme.divider.withValues(alpha: 0.6), width: 0.8),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.06 + elevation * 0.02),
            blurRadius: 12 + elevation * 4,
            offset: Offset(0, 3 + elevation * 2),
            spreadRadius: elevation * 0.5,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
