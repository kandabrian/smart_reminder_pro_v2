import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'data/services/notification_service.dart';
import 'data/services/db_helper.dart';
import 'data/services/voice_service.dart';
import 'data/services/preference_service.dart';
import 'data/services/location_service.dart';
import 'data/services/reminder_manager.dart'; // NEW
import 'core/services/log_service.dart';
import 'presentation/screens/home_screen.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';

// Global notifier for theme
final themeNotifier = ValueNotifier<ThemeMode>(ThemeMode.light);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Ensure Google Fonts are loaded
  GoogleFonts.config.allowRuntimeFetching = false;

  try {
    // Initialize database
    await DBHelper.instance.database;
    LogService.success('Database initialized');

    // Initialize voice service
    await VoiceService().initSpeech();
    LogService.success('Voice service initialized');

    // Initialize notification service
    await NotificationService().init();
    LogService.success('Notification service initialized');

    // Check and initialize location if previously enabled
    final locationEnabled =
    await PreferenceService.instance.getLocationEnabled();
    if (locationEnabled && AppConstants.enableLocationReminders) {
      await LocationService.instance.init();
      LogService.success('Location service initialized');

      // 🔑 Start monitoring reminders
      await ReminderManager.instance.startMonitoring();
    }

    // Load theme preference
    final isDark = await PreferenceService.instance.getDarkModeEnabled();
    themeNotifier.value = isDark ? ThemeMode.dark : ThemeMode.light;
    LogService.success('Theme loaded: ${isDark ? 'Dark' : 'Light'}');

    LogService.success('All services initialized successfully');
  } catch (e, stackTrace) {
    LogService.error('Initialization error', error: e, stackTrace: stackTrace);
  }

  runApp(const SmartReminderApp());
}

class SmartReminderApp extends StatelessWidget {
  const SmartReminderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, mode, __) {
        return MaterialApp(
          title: AppConstants.appName,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: mode,
          home: const HomeScreen(),
          debugShowCheckedModeBanner: !AppConstants.isProduction,
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler:
                const TextScaler.linear(1.0), // Prevent system font scaling
              ),
              child: child!,
            );
          },
        );
      },
    );
  }
}
