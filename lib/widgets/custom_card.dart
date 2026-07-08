import 'package:flutter/material.dart';
import '../utils/app_theme.dart';
import '../utils/haptic_util.dart';

/// Custom card widget with consistent styling and animations
class CustomCard extends StatefulWidget {
  /// Child widget
  final Widget child;

  /// Callback when card is tapped
  final VoidCallback? onTap;

  /// Card padding
  final EdgeInsetsGeometry? padding;

  /// Card margin
  final EdgeInsetsGeometry? margin;

  /// Background gradient (optional)
  final Gradient? gradient;

  /// Background color (used if gradient is null)
  final Color? color;

  /// Border radius (default is 16)
  final double borderRadius;

  /// Enable or disable tap animation
  final bool enableTapAnimation;

  /// Custom border color
  final Color? borderColor;

  /// Custom border width
  final double borderWidth;

  /// Elevation (shadow)
  final double elevation;

  const CustomCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.margin,
    this.gradient,
    this.color,
    this.borderRadius = 16.0,
    this.enableTapAnimation = true,
    this.borderColor,
    this.borderWidth = 1.0,
    this.elevation = 4.0,
  });

  @override
  State<CustomCard> createState() => _CustomCardState();
}

class _CustomCardState extends State<CustomCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.98).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    if (widget.onTap != null && widget.enableTapAnimation) {
      _animationController.forward();
      HapticUtil.light();
    }
  }

  void _onTapUp(TapUpDetails details) {
    _animationController.reverse();
  }

  void _onTapCancel() {
    _animationController.reverse();
  }

  Color _getBackgroundColor() {
    if (widget.color != null) return widget.color!;
    return AppTheme.darkCard;
  }

  Color _getBorderColor() {
    if (widget.borderColor != null) return widget.borderColor!;
    return Colors.white.withValues(alpha: 0.1);
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = widget.color ??
        (isDarkMode ? AppTheme.darkCard : AppTheme.lightCard);

    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: child,
        );
      },
      child: GestureDetector(
        onTapDown: _onTapDown,
        onTapUp: _onTapUp,
        onTapCancel: _onTapCancel,
        onTap: widget.onTap != null
            ? () {
                HapticUtil.medium();
                widget.onTap!.call();
              }
            : null,
        child: Container(
          margin: widget.margin,
          padding: widget.padding ?? const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: widget.gradient,
            color: widget.gradient == null ? backgroundColor : null,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border.all(
              color: _getBorderColor().withValues(alpha: 0.3),
              width: widget.borderWidth,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: widget.elevation,
                offset: Offset(0, widget.elevation / 2),
              ),
            ],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}