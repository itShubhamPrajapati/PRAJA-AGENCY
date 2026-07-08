import 'dart:developer' as developer;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import '../models/models.dart';

/// Notification service for managing local notifications
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  /// Initialize notification service
  Future<void> initialize() async {
    if (_isInitialized) return;

    // Initialize timezone
    tz_data.initializeTimeZones();

    // Android settings
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS settings
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    _isInitialized = true;
  }

  /// Handle notification tap
  void _onNotificationTapped(NotificationResponse response) {
    // Handle notification tap - can be used to navigate to specific ticket
  }

  /// Request notification permissions
  Future<bool> requestPermissions() async {
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    
    if (androidPlugin != null) {
      final granted = await androidPlugin.requestNotificationsPermission();
      return granted ?? false;
    }
    
    return true;
  }

  /// Get the appropriate schedule mode - defaults to inexact for Android 12+ compatibility
  /// This avoids the exact_alarms_not_permitted error on Android 12+
  AndroidScheduleMode _getScheduleMode() {
    // Use inexact mode by default to avoid permission issues on Android 12+
    // The notification will still work, just not at the exact scheduled time
    return AndroidScheduleMode.inexactAllowWhileIdle;
  }

  /// Show immediate notification
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'ticket_manager_channel',
      'Ticket Manager',
      channelDescription: 'Notifications for ticket reminders and updates',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
    );
  }

  /// Schedule a notification for train time reminder
  Future<void> scheduleTrainReminder({
    required Ticket ticket,
    required ReminderTime reminderTime,
  }) async {
    try {
      // Parse travel time
      final timeParts = ticket.travelTime.split(':');
      final hours = int.tryParse(timeParts[0]) ?? 0;
      final minutes = timeParts.length > 1 ? int.tryParse(timeParts[1]) ?? 0 : 0;

      // Calculate reminder time
      final travelDateTime = DateTime(
        ticket.travelDate.year,
        ticket.travelDate.month,
        ticket.travelDate.day,
        hours,
        minutes,
      );
      
      final reminderDateTime = travelDateTime.subtract(reminderTime.duration);

      // Don't schedule if time has passed
      if (reminderDateTime.isBefore(DateTime.now())) {
        return;
      }

      final scheduleMode = _getScheduleMode();

      final androidDetails = AndroidNotificationDetails(
        'train_reminder_channel',
        'Train Reminders',
        channelDescription: 'Reminders for upcoming train journeys',
        importance: Importance.high,
        priority: Priority.high,
        showWhen: true,
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _notifications.zonedSchedule(
        id: ticket.id.hashCode,
        title: 'Train Reminder: ${ticket.customerName}',
        body: '${ticket.fromStation} to ${ticket.toStation} at ${ticket.travelTime}',
        scheduledDate: tz.TZDateTime.from(reminderDateTime, tz.local),
        notificationDetails: notificationDetails,
        androidScheduleMode: scheduleMode,
      );
    } catch (e) {
      // Log error silently, don't crash the app
      developer.log('Failed to schedule train reminder: $e', name: 'NotificationService');
    }
  }

  /// Schedule a payment reminder notification
  Future<void> schedulePaymentReminder({
    required Ticket ticket,
  }) async {
    try {
      // Schedule for next day at 9 AM if payment is pending
      if (!ticket.isFullyPaid && ticket.status == TicketStatus.booked) {
        final reminderTime = DateTime.now().add(const Duration(days: 1));
        final scheduledTime = DateTime(
          reminderTime.year,
          reminderTime.month,
          reminderTime.day,
          9,
          0,
        );

        final scheduleMode = _getScheduleMode();

        final androidDetails = AndroidNotificationDetails(
          'payment_reminder_channel',
          'Payment Reminders',
          channelDescription: 'Reminders for pending payments',
          importance: Importance.high,
          priority: Priority.high,
          showWhen: true,
        );

        const iosDetails = DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        );

        final notificationDetails = NotificationDetails(
          android: androidDetails,
          iOS: iosDetails,
        );

        await _notifications.zonedSchedule(
          id: 'payment_${ticket.id}'.hashCode,
          title: 'Payment Pending: ${ticket.customerName}',
          body: 'Amount pending: ₹${ticket.remainingAmount.toStringAsFixed(2)}',
          scheduledDate: tz.TZDateTime.from(scheduledTime, tz.local),
          notificationDetails: notificationDetails,
          androidScheduleMode: scheduleMode,
        );
      }
    } catch (e) {
      // Log error silently, don't crash the app
      developer.log('Failed to schedule payment reminder: $e', name: 'NotificationService');
    }
  }

  /// Schedule a refund reminder notification
  Future<void> scheduleRefundReminder({
    required Ticket ticket,
  }) async {
    try {
      if (ticket.hasRefundPending && ticket.status == TicketStatus.cancelled) {
        final reminderTime = DateTime.now().add(const Duration(days: 1));
        final scheduledTime = DateTime(
          reminderTime.year,
          reminderTime.month,
          reminderTime.day,
          10,
          0,
        );

        final scheduleMode = _getScheduleMode();

        final androidDetails = AndroidNotificationDetails(
          'refund_reminder_channel',
          'Refund Reminders',
          channelDescription: 'Reminders for pending refunds',
          importance: Importance.high,
          priority: Priority.high,
          showWhen: true,
        );

        const iosDetails = DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        );

        final notificationDetails = NotificationDetails(
          android: androidDetails,
          iOS: iosDetails,
        );

        await _notifications.zonedSchedule(
          id: 'refund_${ticket.id}'.hashCode,
          title: 'Refund Pending: ${ticket.customerName}',
          body: 'Refund amount: ₹${ticket.refundPending.toStringAsFixed(2)}',
          scheduledDate: tz.TZDateTime.from(scheduledTime, tz.local),
          notificationDetails: notificationDetails,
          androidScheduleMode: scheduleMode,
        );
      }
    } catch (e) {
      // Log error silently, don't crash the app
      developer.log('Failed to schedule refund reminder: $e', name: 'NotificationService');
    }
  }

  /// Cancel a specific notification
  Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id: id);
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  /// Cancel notification for a specific ticket
  Future<void> cancelTicketNotifications(String ticketId) async {
    await _notifications.cancel(id: ticketId.hashCode);
    await _notifications.cancel(id: 'payment_$ticketId'.hashCode);
    await _notifications.cancel(id: 'refund_$ticketId'.hashCode);
  }

  /// Get pending notifications
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _notifications.pendingNotificationRequests();
  }
}
