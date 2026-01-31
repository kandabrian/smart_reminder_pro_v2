// lib/data/services/notification_service.dart
// AGGRESSIVE FIX: Creates separate channel for each sound type
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../core/services/log_service.dart';
import '../../core/constants/app_constants.dart';
import '../../models/reminder.dart';
import 'preference_service.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;

    try {
      // Initialize timezone
      tz.initializeTimeZones();

      // Android initialization settings
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

      // iOS initialization settings
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      // Request permissions for Android 13+
      await _requestPermissions();

      _isInitialized = true;
      LogService.success('NotificationService initialized');
    } catch (e, stackTrace) {
      LogService.error('NotificationService init failed', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<void> _requestPermissions() async {
    try {
      // Request Android permissions
      final androidPlugin = _notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

      if (androidPlugin != null) {
        await androidPlugin.requestNotificationsPermission();
      }

      // Request iOS permissions
      final iosPlugin = _notifications.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();

      if (iosPlugin != null) {
        await iosPlugin.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
      }
    } catch (e, stackTrace) {
      LogService.error('Request permissions failed', error: e, stackTrace: stackTrace);
    }
  }

  // Public method for requesting permissions
  Future<void> requestPermissions() async {
    if (!_isInitialized) {
      await init();
    }
    await _requestPermissions();
  }

  void _onNotificationTapped(NotificationResponse response) {
    LogService.debug('Notification tapped', data: response.payload);
    // Handle notification tap - navigate to reminder details, etc.
  }

  Future<void> scheduleReminderNotification(Reminder reminder) async {
    if (!_isInitialized) {
      await init();
    }

    try {
      final notificationsEnabled = await PreferenceService.instance.getNotificationsEnabled();
      if (!notificationsEnabled) {
        LogService.debug('Notifications disabled, skipping schedule');
        return;
      }

      if (reminder.id == null) {
        LogService.warning('Cannot schedule notification without reminder ID');
        return;
      }

      // Don't schedule if already past
      if (reminder.dateTime.isBefore(DateTime.now())) {
        LogService.debug('Reminder is in the past, not scheduling notification');
        return;
      }

      final soundEnabled = await PreferenceService.instance.getSoundEnabled();
      final vibrationEnabled = await PreferenceService.instance.getVibrationEnabled();
      final notificationSound = await PreferenceService.instance.getNotificationSound();

      // AGGRESSIVE FIX: Create separate channel for each sound
      // This forces Android to create a new channel that MUST use the specified sound
      final channelId = 'reminders_$notificationSound';
      final channelName = 'Reminders ($notificationSound)';

      final androidDetails = AndroidNotificationDetails(
        channelId,  // Unique channel per sound type
        channelName,
        channelDescription: 'Smart Reminder notifications with $notificationSound sound',
        importance: Importance.high,
        priority: Priority.high,
        playSound: soundEnabled,
        sound: soundEnabled ? RawResourceAndroidNotificationSound(notificationSound) : null,
        enableVibration: vibrationEnabled,
        styleInformation: BigTextStyleInformation(
          reminder.description ?? '',
          contentTitle: reminder.title,
        ),
      );

      // iOS sound configuration
      final iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: soundEnabled,
        sound: soundEnabled ? '$notificationSound.aiff' : null,
      );

      final details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _notifications.zonedSchedule(
        reminder.id!,
        reminder.title,
        reminder.description,
        tz.TZDateTime.from(reminder.dateTime, tz.local),
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
        payload: reminder.id.toString(),
      );

      LogService.success('Scheduled notification for reminder ${reminder.id} on channel: $channelId with sound: $notificationSound');
    } catch (e, stackTrace) {
      LogService.error('Schedule notification failed', error: e, stackTrace: stackTrace);
    }
  }

  Future<void> cancelNotification(int id) async {
    try {
      await _notifications.cancel(id);
      LogService.debug('Cancelled notification $id');
    } catch (e, stackTrace) {
      LogService.error('Cancel notification failed', error: e, stackTrace: stackTrace);
    }
  }

  Future<void> cancelAllNotifications() async {
    try {
      await _notifications.cancelAll();
      LogService.success('Cancelled all notifications');
    } catch (e, stackTrace) {
      LogService.error('Cancel all notifications failed', error: e, stackTrace: stackTrace);
    }
  }

  Future<void> showImmediateNotification({
    required int id,
    required String title,
    String? body,
    String? sound,
  }) async {
    if (!_isInitialized) {
      await init();
    }

    try {
      final soundEnabled = await PreferenceService.instance.getSoundEnabled();
      final selectedSound = sound ?? await PreferenceService.instance.getNotificationSound();

      // Use separate channel for each sound
      final channelId = 'reminders_$selectedSound';
      final channelName = 'Reminders ($selectedSound)';

      final androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: 'Smart Reminder notifications with $selectedSound sound',
        importance: Importance.high,
        priority: Priority.high,
        playSound: soundEnabled,
        sound: soundEnabled ? RawResourceAndroidNotificationSound(selectedSound) : null,
      );

      final iosDetails = DarwinNotificationDetails(
        presentSound: soundEnabled,
        sound: soundEnabled ? '$selectedSound.aiff' : null,
      );

      final details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _notifications.show(id, title, body, details);
      LogService.debug('Showed immediate notification on channel: $channelId with sound: $selectedSound');
    } catch (e, stackTrace) {
      LogService.error('Show immediate notification failed', error: e, stackTrace: stackTrace);
    }
  }

  Future<void> previewNotificationSound(String soundName) async {
    try {
      await showImmediateNotification(
        id: 999999,
        title: 'Sound Preview',
        body: 'This is how your notification will sound',
        sound: soundName,
      );
    } catch (e, stackTrace) {
      LogService.error('Preview notification sound failed', error: e, stackTrace: stackTrace);
    }
  }

  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    try {
      return await _notifications.pendingNotificationRequests();
    } catch (e, stackTrace) {
      LogService.error('Get pending notifications failed', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  Future<void> rescheduleReminder(Reminder reminder) async {
    if (reminder.id == null) return;

    await cancelNotification(reminder.id!);
    await scheduleReminderNotification(reminder);
  }
}