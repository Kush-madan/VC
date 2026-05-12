import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

enum VCButtonVariant { primary, secondary, outline }

/// Branded button with spring press-scale micro-interaction.
class VCButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool fullWidth;
  final VCButtonVariant variant;

  const VCButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.loading = false,
    this.fullWidth = false,
    this.variant = VCButtonVariant.primary,
  });

  @override
  State<VCButton> createState() => _VCButtonState();
}

class _VCButtonState extends State<VCButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressCtrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
      reverseDuration: const Duration(milliseconds: 180),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _pressCtrl, curve: Curves.easeIn),
    );
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) {
    if (widget.onPressed != null && !widget.loading) _pressCtrl.forward();
  }

  void _onTapUp(TapUpDetails _) => _pressCtrl.reverse();
  void _onTapCancel() => _pressCtrl.reverse();

  @override
  Widget build(BuildContext context) {
    final isDisabled = widget.onPressed == null && !widget.loading;

    final content = widget.loading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: 18),
                const SizedBox(width: AppTheme.sm),
              ],
              Text(widget.label),
            ],
          );

    Widget button;
    switch (widget.variant) {
      case VCButtonVariant.secondary:
        button = ElevatedButton(
          onPressed: widget.loading ? null : widget.onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.accent,
            foregroundColor: AppTheme.textPrimary,
            elevation: isDisabled ? 0 : 2,
            shadowColor: AppTheme.accent.withValues(alpha: 0.4),
            padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.lg, vertical: 14),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
            textStyle: AppTheme.titleMedium,
          ),
          child: content,
        );
      case VCButtonVariant.outline:
        button = OutlinedButton(
          onPressed: widget.loading ? null : widget.onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.primary,
            side: BorderSide(
              color: isDisabled
                  ? AppTheme.divider
                  : AppTheme.primary,
              width: 1.5,
            ),
            padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.lg, vertical: 14),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
            textStyle: AppTheme.titleMedium,
          ),
          child: content,
        );
      case VCButtonVariant.primary:
        button = DecoratedBox(
          decoration: BoxDecoration(
            gradient: isDisabled
                ? null
                : AppTheme.primaryGradient,
            color: isDisabled ? AppTheme.divider : null,
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            boxShadow: isDisabled
                ? null
                : [
                    BoxShadow(
                      color: AppTheme.primary.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: ElevatedButton(
            onPressed: widget.loading ? null : widget.onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.lg, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
              textStyle: AppTheme.titleMedium.copyWith(color: Colors.white),
            ),
            child: content,
          ),
        );
    }

    final sized = widget.fullWidth
        ? SizedBox(width: double.infinity, child: button)
        : button;

    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: ScaleTransition(scale: _scale, child: sized),
    );
  }
}
