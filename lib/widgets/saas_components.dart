import 'package:flutter/material.dart';
import '../utils/saas_theme.dart';

/// Custom Card Widget - Base card with shadow, radius, padding
class SaaSCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final double? borderRadius;
  final bool hasBorder;
  final bool hasShadow;
  final VoidCallback? onTap;
  final Gradient? gradient;

  const SaaSCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.backgroundColor,
    this.borderRadius,
    this.hasBorder = true,
    this.hasShadow = true,
    this.onTap,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: gradient != null ? null : (backgroundColor ?? SaaSTheme.surface),
        gradient: gradient,
        borderRadius: BorderRadius.circular(borderRadius ?? SaaSTheme.radiusLg),
        border: hasBorder
            ? Border.all(color: SaaSTheme.border, width: 1)
            : null,
        boxShadow: hasShadow ? SaaSTheme.cardShadow : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(borderRadius ?? SaaSTheme.radiusLg),
          child: Padding(
            padding: padding ?? const EdgeInsets.all(SaaSTheme.spaceMd),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Summary Card - For dashboard metrics with icon, number, label
class SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? iconColor;
  final Color? valueColor;
  final bool isPositive;
  final VoidCallback? onTap;
  final bool isLoading;
  final String? trend;

  const SummaryCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.iconColor,
    this.valueColor,
    this.isPositive = true,
    this.onTap,
    this.isLoading = false,
    this.trend,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return SaaSCard(
        padding: const EdgeInsets.all(SaaSTheme.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _ShimmerBox(width: 40, height: 40),
            const SizedBox(height: SaaSTheme.spaceMd),
            const _ShimmerBox(width: 80, height: 28),
            const SizedBox(height: SaaSTheme.spaceSm),
            const _ShimmerBox(width: 60, height: 14),
          ],
        ),
      );
    }

    return SaaSCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(SaaSTheme.spaceSm),
                decoration: BoxDecoration(
                  color: (iconColor ?? SaaSTheme.primary).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: iconColor ?? SaaSTheme.primary,
                ),
              ),
              if (trend != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SaaSTheme.spaceSm,
                    vertical: SaaSTheme.spaceXs,
                  ),
                  decoration: BoxDecoration(
                    color: isPositive
                        ? SaaSTheme.success.withValues(alpha: 0.1)
                        : SaaSTheme.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(SaaSTheme.radiusFull),
                  ),
                  child: Text(
                    trend!,
                    style: SaaSTheme.caption.copyWith(
                      color: isPositive ? SaaSTheme.success : SaaSTheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: SaaSTheme.spaceMd),
          Text(
            value,
            style: SaaSTheme.numberLarge.copyWith(
              color: valueColor ?? SaaSTheme.textPrimary,
            ),
          ),
          const SizedBox(height: SaaSTheme.spaceXs),
          Text(
            label,
            style: SaaSTheme.caption,
          ),
        ],
      ),
    );
  }
}

/// Transaction Tile - List item with icon, title, subtitle, amount
class TransactionTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final double? amount;
  final IconData icon;
  final Color iconColor;
  final bool isCredit;
  final VoidCallback? onTap;
  final Widget? trailing;
  final DateTime? date;

  const TransactionTile({
    super.key,
    required this.title,
    this.subtitle,
    this.amount,
    required this.icon,
    this.iconColor = SaaSTheme.primary,
    this.isCredit = true,
    this.onTap,
    this.trailing,
    this.date,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: SaaSTheme.spaceSm,
          horizontal: SaaSTheme.spaceXs,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(SaaSTheme.spaceSm),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(SaaSTheme.radiusMd),
              ),
              child: Icon(
                icon,
                size: 20,
                color: iconColor,
              ),
            ),
            const SizedBox(width: SaaSTheme.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: SaaSTheme.bodyMedium.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle != null || date != null)
                    Text(
                      subtitle ?? _formatDate(date),
                      style: SaaSTheme.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            if (trailing != null) trailing!,
            if (amount != null)
              Text(
                '${isCredit ? '+' : '-'}₹${amount!.toStringAsFixed(0)}',
                style: SaaSTheme.numberMedium.copyWith(
                  color: isCredit ? SaaSTheme.success : SaaSTheme.error,
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    return '${date.day}/${date.month}/${date.year}';
  }
}

/// Section Header - Bold text with optional icon
class SectionHeader extends StatelessWidget {
  final String title;
  final IconData? icon;
  final VoidCallback? onActionTap;
  final String? actionLabel;
  final Widget? trailing;

  const SectionHeader({
    super.key,
    required this.title,
    this.icon,
    this.onActionTap,
    this.actionLabel,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SaaSTheme.spaceSm),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: SaaSTheme.primary),
            const SizedBox(width: SaaSTheme.spaceSm),
          ],
          Expanded(
            child: Text(
              title,
              style: SaaSTheme.headingSmall,
            ),
          ),
          if (trailing != null) trailing!,
          if (onActionTap != null && actionLabel != null)
            TextButton(
              onPressed: onActionTap,
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}

/// Shimmer loading placeholder
class _ShimmerBox extends StatefulWidget {
  final double width;
  final double height;

  const _ShimmerBox({required this.width, required this.height});

  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(SaaSTheme.radiusSm),
            gradient: LinearGradient(
              colors: [
                SaaSTheme.border,
                SaaSTheme.surfaceElevated,
                SaaSTheme.border,
              ],
              stops: [
                0.0,
                _controller.value,
                1.0,
              ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
          ),
        );
      },
    );
  }
}

/// Loading shimmer for cards
class ShimmerCard extends StatelessWidget {
  const ShimmerCard({super.key});

  @override
  Widget build(BuildContext context) {
    return SaaSCard(
      padding: const EdgeInsets.all(SaaSTheme.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _ShimmerBox(width: 40, height: 40),
          const SizedBox(height: SaaSTheme.spaceMd),
          const _ShimmerBox(width: 80, height: 28),
          const SizedBox(height: SaaSTheme.spaceSm),
          const _ShimmerBox(width: 60, height: 14),
        ],
      ),
    );
  }
}

/// Empty State Widget
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(SaaSTheme.spaceXl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(SaaSTheme.spaceLg),
              decoration: BoxDecoration(
                color: SaaSTheme.surfaceElevated,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 48,
                color: SaaSTheme.textTertiary,
              ),
            ),
            const SizedBox(height: SaaSTheme.spaceLg),
            Text(
              title,
              style: SaaSTheme.subheading.copyWith(color: SaaSTheme.textSecondary),
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: SaaSTheme.spaceSm),
              Text(
                subtitle!,
                style: SaaSTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: SaaSTheme.spaceLg),
              ElevatedButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Status Badge
class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SaaSTheme.spaceSm,
        vertical: SaaSTheme.spaceXs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(SaaSTheme.radiusFull),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: SaaSTheme.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Avatar with initials
class InitialsAvatar extends StatelessWidget {
  final String name;
  final double size;
  final Color? backgroundColor;

  const InitialsAvatar({
    super.key,
    required this.name,
    this.size = 40,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final initials = _getInitials(name);
    final bgColor = backgroundColor ?? _getColorFromName(name);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.4,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  String _getInitials(String name) {
    if (name.isEmpty) return '?';
    final parts = name.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  Color _getColorFromName(String name) {
    final colors = [
      SaaSTheme.primary,
      SaaSTheme.accentPurple,
      SaaSTheme.success,
      SaaSTheme.warning,
      const Color(0xFFEC4899),
      const Color(0xFF06B6D4),
    ];
    return colors[name.hashCode.abs() % colors.length];
  }
}