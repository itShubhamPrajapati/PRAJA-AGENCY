import 'package:flutter/material.dart';
import '../../models/timeline_event.dart';
import '../../utils/app_theme.dart';

/// Timeline View Widget for displaying ticket events
class TicketTimelineView extends StatelessWidget {
  final List<TimelineEvent> events;
  final String? emptyMessage;

  const TicketTimelineView({
    super.key,
    required this.events,
    this.emptyMessage,
  });

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return _buildEmptyState();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 8, bottom: 12),
          child: Text(
            'Activity Timeline',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        ...events.asMap().entries.map((entry) {
          final index = entry.key;
          final event = entry.value;
          final isLast = index == events.length - 1;
          return _TimelineItem(
            event: event,
            isLast: isLast,
          );
        }),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.history,
              size: 40,
              color: Colors.grey.shade600,
            ),
            const SizedBox(height: 12),
            Text(
              emptyMessage ?? 'No activity yet',
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final TimelineEvent event;
  final bool isLast;

  const _TimelineItem({
    required this.event,
    this.isLast = false,
  });

  Color get _eventColor {
    switch (event.type) {
      case TimelineEventType.created:
        return const Color(0xFF5352ed); // Blue
      case TimelineEventType.paymentAdded:
        return const Color(0xFF2ed573); // Green
      case TimelineEventType.cancelled:
        return const Color(0xFFff4757); // Red
      case TimelineEventType.refunded:
        return const Color(0xFFffa502); // Orange
      case TimelineEventType.statusChanged:
        return const Color(0xFF7f8fa6); // Grey
    }
  }

  IconData get _eventIcon {
    switch (event.type) {
      case TimelineEventType.created:
        return Icons.add_circle_outline;
      case TimelineEventType.paymentAdded:
        return Icons.payment;
      case TimelineEventType.cancelled:
        return Icons.cancel_outlined;
      case TimelineEventType.refunded:
        return Icons.replay;
      case TimelineEventType.statusChanged:
        return Icons.sync;
    }
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final eventDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (eventDate == today) {
      return 'Today, ${_formatTimeOnly(dateTime)}';
    } else if (eventDate == today.subtract(const Duration(days: 1))) {
      return 'Yesterday, ${_formatTimeOnly(dateTime)}';
    } else {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}, ${_formatTimeOnly(dateTime)}';
    }
  }

  String _formatTimeOnly(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline indicator
          SizedBox(
            width: 40,
            child: Column(
              children: [
                // Icon circle
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _eventColor.withOpacity(0.2),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _eventColor,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    _eventIcon,
                    color: _eventColor,
                    size: 18,
                  ),
                ),
                // Connecting line
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: Colors.grey.shade800,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Event content
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Event title
                  Text(
                    event.type.displayName,
                    style: TextStyle(
                      color: _eventColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Description
                  if (event.description != null)
                    Text(
                      event.description!,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  const SizedBox(height: 6),
                  // Time
                  Text(
                    _formatTime(event.timestamp),
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 11,
                    ),
                  ),
                  // Amount badge (for payment events)
                  if (event.amount != null && event.amount! > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _eventColor.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '₹${event.amount!.toStringAsFixed(2)}',
                          style: TextStyle(
                            color: _eventColor,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact timeline for list views
class CompactTicketTimeline extends StatelessWidget {
  final List<TimelineEvent> events;
  final int maxItems;

  const CompactTicketTimeline({
    super.key,
    required this.events,
    this.maxItems = 3,
  });

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return const SizedBox.shrink();
    }

    final displayEvents = events.take(maxItems).toList();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: displayEvents.map((event) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              _CompactEventIcon(type: event.type),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  event.description ?? event.type.displayName,
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                _formatDate(event.timestamp),
                style: const TextStyle(
                  color: Colors.white38,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  String _formatDate(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final eventDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (eventDate == today) {
      return 'Today';
    } else if (eventDate == today.subtract(const Duration(days: 1))) {
      return 'Yesterday';
    } else {
      return '${dateTime.day}/${dateTime.month}';
    }
  }
}

class _CompactEventIcon extends StatelessWidget {
  final TimelineEventType type;

  const _CompactEventIcon({required this.type});

  Color get _color {
    switch (type) {
      case TimelineEventType.created:
        return const Color(0xFF5352ed);
      case TimelineEventType.paymentAdded:
        return const Color(0xFF2ed573);
      case TimelineEventType.cancelled:
        return const Color(0xFFff4757);
      case TimelineEventType.refunded:
        return const Color(0xFFffa502);
      case TimelineEventType.statusChanged:
        return const Color(0xFF7f8fa6);
    }
  }

  IconData get _icon {
    switch (type) {
      case TimelineEventType.created:
        return Icons.add;
      case TimelineEventType.paymentAdded:
        return Icons.attach_money;
      case TimelineEventType.cancelled:
        return Icons.close;
      case TimelineEventType.refunded:
        return Icons.replay;
      case TimelineEventType.statusChanged:
        return Icons.sync;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.2),
        shape: BoxShape.circle,
      ),
      child: Icon(
        _icon,
        color: _color,
        size: 12,
      ),
    );
  }
}