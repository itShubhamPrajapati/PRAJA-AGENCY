import 'package:flutter/material.dart';
import '../utils/app_theme.dart';
import '../utils/app_typography.dart';
import '../utils/haptic_util.dart';

/// Button variants for different visual styles
enum ButtonVariant {
  primary,
  secondary,
  success,
  warning,
  error,
  outline,
}

/// Button sizes for different touch targets
enum ButtonSize {
  small,
  medium,
  large,
}

/// Custom button widget with variants, sizes, and animations
class CustomButton extends StatefulWidget {
  /// Button text
  final String text;

  /// Callback when button is pressed
  final VoidCallback? onPressed;

  /// Button variant (visual style)
  final ButtonVariant variant;

  /// Button size
  final ButtonSize size;

  /// Show loading spinner
  final bool isLoading;

  /// Icon to display before text
  final IconData? icon;

  /// Full width button
  final bool fullWidth;

  /// Custom gradient (only for primary variant)
  final Gradient? gradient;

  const CustomButton({
    super.key,
    required this.text,
    this.onPressed,
    this.variant = ButtonVariant.primary,
    this.size = ButtonSize.medium,
    this.isLoading = false,
    this.icon,
    this.fullWidth = false,
    this.gradient,
  });

  @override
  State<CustomButton> createState() => _CustomButtonState();
}

class _CustomButtonState extends State<CustomButton>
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
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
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
    if (widget.onPressed != null && !widget.isLoading) {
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

  Gradient _getGradient() {
    if (widget.gradient != null) return widget.gradient!;

    switch (widget.variant) {
      case ButtonVariant.primary:
        return AppTheme.primaryGradient;
      case ButtonVariant.secondary:
        return const LinearGradient(
          colors: [AppTheme.secondaryColor, Color(0xFFA78BFA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case ButtonVariant.success:
        return AppTheme.successGradient;
      case ButtonVariant.warning:
        return AppTheme.warningGradient;
      case ButtonVariant.error:
        return AppTheme.errorGradient;
      case ButtonVariant.outline:
        return const LinearGradient(
          colors: [Colors.transparent, Colors.transparent],
        );
    }
  }

  Color _getTextColor() {
    if (widget.variant == ButtonVariant.outline) {
      return AppTheme.primaryColor;
    }
    return Colors.white;
  }

  EdgeInsets _getPadding() {
    switch (widget.size) {
      case ButtonSize.small:
        return const EdgeInsets.symmetric(horizontal: 16, vertical: 10);
      case ButtonSize.medium:
        return const EdgeInsets.symmetric(horizontal: 24, vertical: 14);
      case ButtonSize.large:
        return const EdgeInsets.symmetric(horizontal: 32, vertical: 18);
    }
  }

  TextStyle _getTextStyle() {
    switch (widget.size) {
      case ButtonSize.small:
        return AppTypography.buttonSmall;
      case ButtonSize.medium:
        return AppTypography.buttonMedium;
      case ButtonSize.large:
        return AppTypography.buttonLarge;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDisabled = widget.onPressed == null || widget.isLoading;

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
        onTap: widget.isLoading
            ? null
            : () {
                HapticUtil.medium();
                widget.onPressed?.call();
              },
        child: Container(
          width: widget.fullWidth ? double.infinity : null,
          padding: _getPadding(),
          decoration: BoxDecoration(
            gradient: widget.variant == ButtonVariant.outline
                ? null
                : _getGradient(),
            border: widget.variant == ButtonVariant.outline
                ? Border.all(color: AppTheme.primaryColor, width: 2)
                : null,
            borderRadius: BorderRadius.circular(12),
            boxShadow: widget.variant == ButtonVariant.outline
                ? null
                : [
                    BoxShadow(
                      color: _getShadowColor().withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Opacity(
            opacity: isDisabled ? 0.5 : 1.0,
            child: Row(
              mainAxisSize: widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.isLoading)
                  SizedBox(
                    width: _getIconSize(),
                    height: _getIconSize(),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(_getTextColor()),
                    ),
                  )
                else if (widget.icon != null)
                  Icon(
                    widget.icon,
                    size: _getIconSize(),
                    color: _getTextColor(),
                  ),
                if ((widget.isLoading || widget.icon != null) &&
                    widget.text.isNotEmpty)
                  const SizedBox(width: 8),
                if (!widget.isLoading)
                  Text(
                    widget.text,
                    style: _getTextStyle().copyWith(color: _getTextColor()),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  double _getIconSize() {
    switch (widget.size) {
      case ButtonSize.small:
        return 16;
      case ButtonSize.medium:
        return 20;
      case ButtonSize.large:
        return 24;
    }
  }

  Color _getShadowColor() {
    switch (widget.variant) {
      case ButtonVariant.primary:
        return AppTheme.primaryColor;
      case ButtonVariant.secondary:
        return AppTheme.secondaryColor;
      case ButtonVariant.success:
        return AppTheme.successColor;
      case ButtonVariant.warning:
        return AppTheme.warningColor;
      case ButtonVariant.error:
        return AppTheme.errorColor;
      case ButtonVariant.outline:
        return Colors.transparent;
    }
  }
}
