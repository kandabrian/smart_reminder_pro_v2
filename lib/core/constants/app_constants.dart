class AppConstants {
  // App Information
  static const String appVersion = '2.0.0';
  static const String appName = 'Smart Reminder Pro';
  static const String appTagline = 'Never Miss What Matters';

  // Build Configuration
  static const bool isProduction = true;
  static const bool enableDebugLogs = false;

  // Notification Settings
  static const int snoozeMinutes = 10;
  static const int notificationIdMultiplier = 1000;
  static const int maxNotificationId = 2147483647;
  static const int defaultReminderHour = 9;
  static const int defaultReminderMinute = 0;

  // Location Settings
  static const double locationRadiusMeters = 30.0;
  static const double locationDistanceFilter = 10.0;
  static const int locationTimeoutSeconds = 10;

  // Recurrence Limits
  static const int maxDailyInstances = 365;
  static const int maxWeeklyInstances = 52;
  static const int maxMonthlyInstances = 24;
  static const int maxYearlyInstances = 10;

  // Input Validation
  static const int maxReminderTitleLength = 100;
  static const int maxReminderDescriptionLength = 500;
  static const int minTitleLength = 1;
  static const int searchMinCharacters = 2;
  static const int maxSearchResults = 50;

  // UI Settings
  static const int countdownUpdateIntervalSeconds = 1;
  static const Duration snackBarDuration = Duration(seconds: 3);
  static const Duration animationDurationMedium = Duration(milliseconds: 300);

  // Border Radius
  static const double borderRadiusLarge = 24.0;
  static const double borderRadiusMedium = 12.0;
  static const double borderRadiusSmall = 8.0;

  // Database
  static const String databaseName = 'smart_reminder_db.db';
  static const int databaseVersion = 4;
  static const String remindersTable = 'reminders';

  // Shared Preferences Keys
  static const String prefNotificationsEnabled = 'notifications_enabled';
  static const String prefSoundEnabled = 'sound_enabled';
  static const String prefVibrationEnabled = 'vibration_enabled';
  static const String prefNotificationSound = 'notification_sound';
  static const String prefDarkMode = 'dark_mode_enabled';
  static const String prefFirstLaunch = 'first_launch';
  static const String prefOnboardingComplete = 'onboarding_complete';
  static const String prefTotalRemindersCreated = 'total_reminders_created';
  static const String prefTotalRemindersCompleted = 'total_reminders_completed';
  static const String prefLocationEnabled = 'location_enabled';

  // Text-to-Speech
  static const String ttsLanguage = 'en-US';
  static const double ttsSpeechRate = 0.5;
  static const double ttsVolume = 1.0;
  static const double ttsPitch = 1.0;

  // Features
  static const bool enableLocationReminders = true;
  static const bool enableAnalytics = true;

  // Support
  static const String supportEmail = 'support@example.com';
  static const String supportWebsite = 'https://example.com/support';

  // Default Timezone
  static const String defaultTimezone = 'UTC';

  // Greeting method
  static String getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good Morning';
    } else if (hour < 17) {
      return 'Good Afternoon';
    } else {
      return 'Good Evening';
    }
  }

  static int getPriorityColor(int priority) {
    switch (priority) {
      case 3:
        return 0xFFEF4444; // High - Red
      case 2:
        return 0xFFF59E0B; // Medium - Amber
      case 1:
        return 0xFF10B981; // Low - Green
      default:
        return 0xFF6B7280; // Default - Gray
    }
  }

  static String getPriorityLabel(int priority) {
    switch (priority) {
      case 3:
        return 'High';
      case 2:
        return 'Medium';
      case 1:
        return 'Low';
      default:
        return 'Normal';
    }
  }

  static bool isValidReminderTitle(String title) {
    return title.trim().isNotEmpty && title.length <= maxReminderTitleLength;
  }

  static bool isValidReminderDescription(String? description) {
    return description == null ||
        description.length <= maxReminderDescriptionLength;
  }

  static const String emptyTitle = 'Title cannot be empty';
  static const String descriptionTooLong = 'Description is too long';

  // Time constants
  static const int oneHourInSeconds = 3600;
  static const int oneDayInSeconds = 86400;
  static const int oneWeekInSeconds = 604800;

  // Repeat types
  static const List<String> repeatOptions = [
    'None',
    'Daily',
    'Weekly',
    'Monthly',
    'Yearly',
    'Weekdays',
    'Weekends',
    'Custom'
  ];

  // Category options
  static const List<String> defaultCategories = [
    'Personal',
    'Work',
    'Shopping',
    'Health',
    'Finance',
    'Education',
    'Social',
    'Other'
  ];

  // Color options for UI themes
  static const List<int> themeColors = [
    0xFF6C63FF, // Primary Purple
    0xFF4ECDC4, // Teal
    0xFFFF6B9D, // Pink
    0xFFFFA62B, // Orange
    0xFF95E1D3, // Mint
    0xFFD59BF6, // Lavender
    0xFF7AC8FF, // Light Blue
    0xFFA8E6CF, // Light Green
  ];

  // Notification sounds
  static const List<String> notificationSounds = [
    'default',
    'subtle',
    'digital',
    'chime',
    'bell',
    'ding',
    'pop'
  ];
}
