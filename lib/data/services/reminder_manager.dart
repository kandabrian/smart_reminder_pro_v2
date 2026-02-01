import '../../models/reminder.dart';
import 'db_helper.dart';
import 'location_service.dart';
import 'notification_service.dart';
import '../../core/services/log_service.dart';

class ReminderManager {
  ReminderManager._privateConstructor();
  static final ReminderManager instance = ReminderManager._privateConstructor();

  Future<void> startMonitoring() async {
    final reminders = await DBHelper.instance.getAllReminders();

    LocationService.instance.startMonitoring(
      onPositionUpdate: (position) async {
        for (final reminder in reminders) {
          if (reminder.latitude != null && reminder.longitude != null) {
            final isNear = await LocationService.instance.isNearLocation(
              targetLat: reminder.latitude!,
              targetLng: reminder.longitude!,
              radiusMeters: 100, // configurable radius
            );

            if (isNear && !reminder.isDone) {
              await NotificationService().showImmediateNotification(
                id: reminder.id ?? 0,
                title: reminder.title,
                body: reminder.description ??
                    reminder.locationName ??
                    'Nearby reminder',
              );

              LogService.success(
                  'Triggered location reminder: ${reminder.title}');
            }
          }
        }
      },
      onError: (error) {
        LogService.error('Location monitoring error', error: error);
      },
    );
  }
}
