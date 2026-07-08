import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../utils/app_theme.dart';
import '../utils/app_typography.dart';
import '../utils/haptic_util.dart';

/// Ticket card widget for displaying ticket information
/// Redesigned with modern, premium styling
class TicketCard extends StatelessWidget {
  final Ticket ticket;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onPayment;
  final VoidCallback? onCancel;

  const TicketCard({
    super.key,
    required this.ticket,
    this.onTap,
    this.onLongPress,
    this.onPayment,
    this.onCancel,
  });

  // PART 3: Currency symbol as class-level constant
  String get _currency => '₹';

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd MMM');

    return Hero(
      tag: 'ticket_${ticket.id}',
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.darkCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _getStatusColor(ticket.autoStatus).withValues(alpha: 0.3),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              HapticUtil.light();
              onTap?.call();
            },
            onLongPress: onLongPress,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header row with status
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Customer name and date
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    gradient: AppTheme.primaryGradient,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.person,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    ticket.customerName,
                                    style: AppTypography.bodyLarge.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Icon(
                                  Icons.calendar_today,
                                  size: 14,
                                  color: Colors.grey[500],
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  dateFormat.format(ticket.travelDate),
                                  style: AppTypography.bodySmall.copyWith(
                                    color: Colors.grey[400],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Icon(
                                  Icons.access_time,
                                  size: 14,
                                  color: Colors.grey[500],
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  ticket.travelTime,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: Colors.grey[400],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Status badge
                      _buildStatusBadge(context),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Route with arrow
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.darkBackground,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.trip_origin,
                                    size: 14,
                                    color: AppTheme.successColor,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      ticket.fromStation,
                                      style: AppTypography.bodyMedium.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(
                                    Icons.location_on,
                                    size: 14,
                                    color: AppTheme.errorColor,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      ticket.toStation,
                                      style: AppTypography.bodyMedium.copyWith(
                                        color: Colors.grey[400],
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // PNR and ticket type
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                ticket.ticketType.displayName,
                                style: AppTypography.captionSmall.copyWith(
                                  color: AppTheme.primaryColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'PNR: ${ticket.pnrNumber}',
                              style: AppTypography.captionSmall.copyWith(
                                color: Colors.grey[500],
                              ),
                            ),
                            if (ticket.passengerCount > 0) ...[
                              const SizedBox(height: 6),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.people,
                                    size: 14,
                                    color: AppTheme.primaryColor,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    ticket.passengerNamesDisplay.isNotEmpty
                                        ? ticket.passengerNamesDisplay
                                        : '${ticket.passengerCount} ${ticket.passengerCount == 1 ? 'Passenger' : 'Passengers'}',
                                    style: AppTypography.captionSmall.copyWith(
                                      color: AppTheme.primaryColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  // PART 3: Enhanced Payment Info with progress indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildAmountInfo(
                        context,
                        'Total',
                        '$_currency${ticket.totalAmount.toStringAsFixed(2)}',
                      ),
                      _buildAmountInfo(
                        context,
                        'Paid',
                        '$_currency${ticket.paidAmount.toStringAsFixed(2)}',
                        color: const Color(0xFF5f8def), // Blue for paid
                      ),
                      _buildAmountInfo(
                        context,
                        ticket.hasProfit ? 'Profit' : 'Pending',
                        '$_currency${ticket.hasProfit ? ticket.profitAmount.toStringAsFixed(2) : ticket.remainingAmount.toStringAsFixed(2)}',
                        color: ticket.hasProfit 
                            ? AppTheme.successColor // Green for profit
                            : (ticket.hasPendingPayment ? const Color(0xFFff6b6b) : Colors.grey), // Red for pending
                      ),
                    ],
                  ),
                  // PART 3: Add progress bar showing % paid
                  const SizedBox(height: 12),
                  _buildProgressIndicator(),
                  if (onPayment != null || onCancel != null) ...[
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (onPayment != null && ticket.hasPendingPayment)
                          TextButton.icon(
                            onPressed: () {
                              HapticUtil.light();
                              onPayment!();
                            },
                            icon: const Icon(Icons.payment, size: 18),
                            label: const Text('Pay'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppTheme.primaryColor,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            ),
                          ),
                        if (onCancel != null && ticket.status != TicketStatus.cancelled)
                          TextButton.icon(
                            onPressed: () {
                              HapticUtil.light();
                              onCancel!();
                            },
                            icon: const Icon(Icons.cancel_outlined, size: 18),
                            label: const Text('Cancel'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppTheme.errorColor,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(TicketStatus status) {
    switch (status) {
      case TicketStatus.booked:
        return AppTheme.primaryColor;
      case TicketStatus.pendingPayment:
        return AppTheme.warningColor;
      case TicketStatus.partialPaid:
        return AppTheme.warningColor;
      case TicketStatus.completed:
        return AppTheme.successColor;
      case TicketStatus.cancelled:
        return AppTheme.errorColor;
    }
  }

  Widget _buildStatusBadge(BuildContext context) {
    final displayStatus = ticket.autoStatus;
    Color color = _getStatusColor(displayStatus);
    IconData icon;
    String label;

    // PART 3: Enhanced status badge with icons
    switch (displayStatus) {
      case TicketStatus.booked:
      case TicketStatus.completed:
        icon = Icons.check_circle;
        label = displayStatus == TicketStatus.completed ? 'Completed' : 'Paid';
        color = AppTheme.successColor; // Green for paid/completed
        break;
      case TicketStatus.pendingPayment:
      case TicketStatus.partialPaid:
        icon = Icons.schedule;
        label = 'Pending';
        color = AppTheme.warningColor; // Orange for pending
        break;
      case TicketStatus.cancelled:
        icon = Icons.cancel;
        label = 'Cancelled';
        color = AppTheme.errorColor; // Red for cancelled
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.8),
            color.withValues(alpha: 0.6),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountInfo(
    BuildContext context,
    String label,
    String amount, {
    Color? color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.captionSmall.copyWith(
            color: Colors.grey[500],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          amount,
          style: AppTypography.bodyMedium.copyWith(
            color: color ?? Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  /// PART 3: Build progress indicator showing % paid
  Widget _buildProgressIndicator() {
    // Calculate progress percentage
    final progress = ticket.totalAmount > 0 
        ? (ticket.paidAmount / ticket.totalAmount).clamp(0.0, 1.0) 
        : 0.0;
    final percentage = (progress * 100).toStringAsFixed(0);
    
    // Determine color based on status
    Color progressColor;
    if (ticket.status == TicketStatus.cancelled) {
      progressColor = Colors.grey;
    } else if (ticket.hasProfit) {
      progressColor = AppTheme.successColor; // Green for overpaid
    } else if (ticket.isFullyPaid) {
      progressColor = AppTheme.successColor; // Green for fully paid
    } else {
      progressColor = AppTheme.warningColor; // Orange for pending
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Progress bar
        Container(
          height: 8,
          decoration: BoxDecoration(
            color: AppTheme.darkBackground,
            borderRadius: BorderRadius.circular(4),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            ),
          ),
        ),
        const SizedBox(height: 4),
        // Percentage text
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              ticket.status == TicketStatus.cancelled 
                  ? 'Cancelled' 
                  : '$percentage% Paid',
              style: AppTypography.captionSmall.copyWith(
                color: progressColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (ticket.hasProfit)
              Text(
                'Profit: $_currency${ticket.profitAmount.toStringAsFixed(2)}',
                style: AppTypography.captionSmall.copyWith(
                  color: AppTheme.successColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
