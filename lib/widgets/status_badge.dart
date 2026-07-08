import 'package:flutter/material.dart';
import '../models/ticket.dart';
import '../utils/app_theme.dart';
import '../utils/app_typography.dart';
import '../utils/haptic_util.dart';

/// Status badge for ticket status display
/// Supports: booked, pendingPayment, partialPaid, completed, cancelled
class StatusBadge extends StatelessWidget {
  /// The ticket status to display
  final TicketStatus status;

  /// Whether to show the badge in a compact mode
  final bool compact;

  /// Custom callback when badge is tapped
  final VoidCallback? onTap;

  const StatusBadge({
    super.key,
    required this.status,
    this.compact = false,
    this.onTap,
  });

  /// Get gradient based on status
  Gradient _getGradient() {
    switch (status) {
      case TicketStatus.booked:
        return AppTheme.primaryGradient;
      case TicketStatus.pendingPayment:
        return AppTheme.warningGradient;
      case TicketStatus.partialPaid:
        return const LinearGradient(
          colors: [Color(0xFFF59E0B), Color(0xFFFBBF24)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case TicketStatus.completed:
        return AppTheme.successGradient;
      case TicketStatus.cancelled:
        return AppTheme.errorGradient;
    }
  }

  /// Get display text based on status
  String _getDisplayText() {
    switch (status) {
      case TicketStatus.booked:
        return 'Booked';
      case TicketStatus.pendingPayment:
        return 'Pending';
      case TicketStatus.partialPaid:
        return 'Partial';
      case TicketStatus.completed:
        return 'Completed';
      case TicketStatus.cancelled:
        return 'Cancelled';
    }
  }

  /// Get icon based on status
  IconData _getIcon() {
    switch (status) {
      case TicketStatus.booked:
        return Icons.check_circle_outline;
      case TicketStatus.pendingPayment:
        return Icons.access_time;
      case TicketStatus.partialPaid:
        return Icons.pending_actions;
      case TicketStatus.completed:
        return Icons.check_circle;
      case TicketStatus.cancelled:
        return Icons.cancel;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap != null
          ? () {
              HapticUtil.light();
              onTap!();
            }
          : null,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 12,
          vertical: compact ? 4 : 6,
        ),
        decoration: BoxDecoration(
          gradient: _getGradient(),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: _getGradient().colors.first.withValues(alpha: 0.3),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _getIcon(),
              size: compact ? 12 : 14,
              color: Colors.white,
            ),
            SizedBox(width: compact ? 4 : 6),
            Text(
              _getDisplayText(),
              style: compact
                  ? AppTypography.captionSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    )
                  : AppTypography.labelSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}