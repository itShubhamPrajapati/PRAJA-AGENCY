import 'package:flutter/material.dart';
import '../utils/app_design_system.dart';
import '../utils/haptic_util.dart';

class TapFeedback extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;
  final VoidCallback? onLongPress;
  final bool enableScale;
  final bool enableHaptic;
  final double scaleFactor;

  const TapFeedback({
    super.key,
    required this.child,
    this.onTap,
    this.onDoubleTap,
    this.onLongPress,
    this.enableScale = true,
    this.enableHaptic = true,
    this.scaleFactor = 0.95,
  });

  @override
  State<TapFeedback> createState() => _TapFeedbackState();
}

class _TapFeedbackState extends State<TapFeedback>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: widget.scaleFactor,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    if (widget.enableScale) {
      _controller.forward();
    }
    if (widget.enableHaptic) {
      HapticUtil.light();
    }
  }

  void _onTapUp(TapUpDetails details) {
    if (widget.enableScale) {
      _controller.reverse();
    }
    if (widget.enableHaptic) {
      HapticUtil.medium();
    }
  }

  void _onTapCancel() {
    if (widget.enableScale) {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onTap: widget.onTap,
      onDoubleTap: widget.onDoubleTap,
      onLongPress: widget.onLongPress != null
          ? () {
              HapticUtil.heavy();
              widget.onLongPress!();
            }
          : null,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}

class PremiumButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool isOutlined;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double? width;
  final double height;

  const PremiumButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.isOutlined = false,
    this.backgroundColor,
    this.foregroundColor,
    this.width,
    this.height = 48,
  });

  @override
  Widget build(BuildContext context) {
    final isDisabled = onPressed == null || isLoading;
    final bgColor = backgroundColor ?? AppDesignSystem.primary;
    final fgColor = foregroundColor ?? Colors.white;

    return SizedBox(
      width: width,
      height: height,
      child: TapFeedback(
        enableHaptic: true,
        enableScale: !isDisabled,
        onTap: isDisabled ? null : () {
          onPressed?.call();
        },
        child: Container(
          decoration: BoxDecoration(
            color: isOutlined
                ? Colors.transparent
                : (isDisabled ? bgColor.withValues(alpha: 0.5) : bgColor),
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusMedium),
            border: isOutlined
                ? Border.all(
                    color: isDisabled
                        ? bgColor.withValues(alpha: 0.5)
                        : bgColor,
                    width: 1.5,
                  )
                : null,
          ),
          child: Center(
            child: isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: isOutlined ? bgColor : fgColor,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, color: isOutlined ? bgColor : fgColor, size: 20),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        label,
                        style: TextStyle(
                          color: isOutlined
                              ? (isDisabled
                                  ? bgColor.withValues(alpha: 0.5)
                                  : bgColor)
                              : fgColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class PremiumListTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? backgroundColor;

  const PremiumListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return TapFeedback(
      onTap: onTap,
      enableHaptic: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDesignSystem.spacingLarge,
          vertical: AppDesignSystem.spacingMedium,
        ),
        decoration: BoxDecoration(
          color: backgroundColor ?? AppDesignSystem.darkCard,
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusMedium),
          border: Border.all(color: AppDesignSystem.darkBorder),
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppDesignSystem.darkTextPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        color: AppDesignSystem.darkTextSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

class PremiumCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final LinearGradient? gradient;
  final Color? backgroundColor;

  const PremiumCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.margin,
    this.gradient,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        gradient: gradient,
        color: gradient == null
            ? (backgroundColor ?? AppDesignSystem.darkCard)
            : null,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLarge),
        border: Border.all(
          color: gradient == null ? AppDesignSystem.darkBorder : Colors.transparent,
        ),
        boxShadow: AppDesignSystem.shadowSmall,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap != null
              ? () {
                  HapticUtil.medium();
                  onTap?.call();
                }
              : null,
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusLarge),
          child: Padding(
            padding: padding ?? AppDesignSystem.cardPadding,
            child: child,
          ),
        ),
      ),
    );
  }
}
