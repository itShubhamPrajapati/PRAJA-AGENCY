import 'package:flutter/material.dart';
import '../utils/app_theme.dart';

/// Custom card widget with glassmorphism effect
/// Provides dark semi-transparent surfaces with subtle colored drop-shadows
class GlassCard extends StatelessWidget {
  /// The child widget to display inside the card
  final Widget child;
  
  /// Background color - defaults to elevated card surface
  final Color? color;
  
  /// Padding inside the card
  final EdgeInsetsGeometry? padding;
  
  /// Border radius
  final double borderRadius;
  
  /// Gradient for glassmorphism effect
  final Gradient? gradient;
  
  /// Border color and width
  final Border? border;
  
  /// Box shadow
  final List<BoxShadow>? boxShadow;
  
  /// Border only on specific sides
  final bool borderTop;
  final bool borderBottom;
  
  /// Callback for tap events
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.color,
    this.padding,
    this.borderRadius = 16,
    this.gradient,
    this.border,
    this.boxShadow,
    this.borderTop = false,
    this.borderBottom = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: color ?? AppTheme.darkCard,
          borderRadius: BorderRadius.circular(borderRadius),
          gradient: gradient,
          border: _buildBorder(),
          boxShadow: boxShadow ?? _buildDefaultShadow(),
        ),
        child: padding != null ? Padding(padding: padding!, child: child) : child,
      ),
    );
  }

  Border? _buildBorder() {
    if (border != null) return border;
    
    EdgeInsetsGeometry? borderInsets;
    if (borderTop && borderBottom) {
      borderInsets = const EdgeInsets.symmetric(horizontal: 1);
    } else if (borderTop) {
      borderInsets = const EdgeInsets.only(top: 1);
    } else if (borderBottom) {
      borderInsets = const EdgeInsets.only(bottom: 1);
    }
    
    if (borderInsets != null) {
      return Border.all(
        color: AppTheme.primaryColor.withValues(alpha: 0.2),
        width: 1,
      );
    }
    return null;
  }

  List<BoxShadow> _buildDefaultShadow() {
    return [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.3),
        blurRadius: 10,
        offset: const Offset(0, 4),
      ),
      BoxShadow(
        color: AppTheme.primaryColor.withValues(alpha: 0.1),
        blurRadius: 20,
        offset: const Offset(0, 8),
      ),
    ];
  }
}

/// Status card widget with colored indicator
class StatusCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const StatusCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const Spacer(),
              // Small colored indicator arrow
              Icon(
                color == AppTheme.errorColor 
                    ? Icons.arrow_downward 
                    : Icons.arrow_upward,
                color: color,
                size: 14,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              color: Colors.grey[400],
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// Stat card with large number and label
class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String? subtitle;
  final IconData? icon;
  final Color? valueColor;
  final Color? backgroundColor;
  final VoidCallback? onTap;

  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.subtitle,
    this.icon,
    this.valueColor,
    this.backgroundColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      color: backgroundColor ?? AppTheme.darkCard,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, color: AppTheme.primaryColor, size: 20),
            const SizedBox(height: 8),
          ],
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: valueColor ?? Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[400],
              fontSize: 14,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}