// lib/data/services/preference_service.dart
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/log_service.dart';

class PreferenceService {
  PreferenceService._privateConstructor();
  static final PreferenceService instance =
      PreferenceService._privateConstructor();

  SharedPreferences? _prefs;

  Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      LogService.success('PreferenceService initialized');
    } catch (e, stackTrace) {
      LogService.error('PreferenceService init failed',
          error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<SharedPreferences> get prefs async {
    if (_prefs != null) return _prefs!;
    _prefs = await SharedPreferences.getInstance();
    return _prefs!;
  }

  // Notifications
  Future<bool> getNotificationsEnabled() async {
    try {
      final p = await prefs;
      return p.getBool(AppConstants.prefNotificationsEnabled) ?? true;
    } catch (e) {
      LogService.error('Get notifications enabled failed', error: e);
      return true;
    }
  }

  Future<void> setNotificationsEnabled(bool value) async {
    try {
      final p = await prefs;
      await p.setBool(AppConstants.prefNotificationsEnabled, value);
      LogService.debug('Notifications enabled set to: $value');
    } catch (e, stackTrace) {
      LogService.error('Set notifications enabled failed',
          error: e, stackTrace: stackTrace);
    }
  }

  // Sound
  Future<bool> getSoundEnabled() async {
    try {
      final p = await prefs;
      return p.getBool(AppConstants.prefSoundEnabled) ?? true;
    } catch (e) {
      LogService.error('Get sound enabled failed', error: e);
      return true;
    }
  }

  Future<void> setSoundEnabled(bool value) async {
    try {
      final p = await prefs;
      await p.setBool(AppConstants.prefSoundEnabled, value);
      LogService.debug('Sound enabled set to: $value');
    } catch (e, stackTrace) {
      LogService.error('Set sound enabled failed',
          error: e, stackTrace: stackTrace);
    }
  }

  // Vibration
  Future<bool> getVibrationEnabled() async {
    try {
      final p = await prefs;
      return p.getBool(AppConstants.prefVibrationEnabled) ?? true;
    } catch (e) {
      LogService.error('Get vibration enabled failed', error: e);
      return true;
    }
  }

  Future<void> setVibrationEnabled(bool value) async {
    try {
      final p = await prefs;
      await p.setBool(AppConstants.prefVibrationEnabled, value);
      LogService.debug('Vibration enabled set to: $value');
    } catch (e, stackTrace) {
      LogService.error('Set vibration enabled failed',
          error: e, stackTrace: stackTrace);
    }
  }

  // Notification Sound
  Future<String> getNotificationSound() async {
    try {
      final p = await prefs;
      return p.getString(AppConstants.prefNotificationSound) ?? 'subtle';
    } catch (e) {
      LogService.error('Get notification sound failed', error: e);
      return 'subtle';
    }
  }

  Future<void> setNotificationSound(String value) async {
    try {
      final p = await prefs;
      await p.setString(AppConstants.prefNotificationSound, value);
      LogService.debug('Notification sound set to: $value');
    } catch (e, stackTrace) {
      LogService.error('Set notification sound failed',
          error: e, stackTrace: stackTrace);
    }
  }

  // Dark Mode
  Future<bool> getDarkModeEnabled() async {
    try {
      final p = await prefs;
      return p.getBool(AppConstants.prefDarkMode) ?? false;
    } catch (e) {
      LogService.error('Get dark mode failed', error: e);
      return false;
    }
  }

  Future<void> setDarkModeEnabled(bool value) async {
    try {
      final p = await prefs;
      await p.setBool(AppConstants.prefDarkMode, value);
      LogService.debug('Dark mode set to: $value');
    } catch (e, stackTrace) {
      LogService.error('Set dark mode failed',
          error: e, stackTrace: stackTrace);
    }
  }

  // Location Services
  Future<bool> getLocationEnabled() async {
    try {
      final p = await prefs;
      return p.getBool(AppConstants.prefLocationEnabled) ?? false;
    } catch (e) {
      LogService.error('Get location enabled failed', error: e);
      return false;
    }
  }

  Future<void> setLocationEnabled(bool value) async {
    try {
      final p = await prefs;
      await p.setBool(AppConstants.prefLocationEnabled, value);
      LogService.debug('Location enabled set to: $value');
    } catch (e, stackTrace) {
      LogService.error('Set location enabled failed',
          error: e, stackTrace: stackTrace);
    }
  }

  // First Launch
  Future<bool> isFirstLaunch() async {
    try {
      final p = await prefs;
      return p.getBool(AppConstants.prefFirstLaunch) ?? true;
    } catch (e) {
      LogService.error('Get first launch failed', error: e);
      return true;
    }
  }

  Future<void> setFirstLaunch(bool value) async {
    try {
      final p = await prefs;
      await p.setBool(AppConstants.prefFirstLaunch, value);
      LogService.debug('First launch set to: $value');
    } catch (e, stackTrace) {
      LogService.error('Set first launch failed',
          error: e, stackTrace: stackTrace);
    }
  }

  // Onboarding
  Future<bool> isOnboardingComplete() async {
    try {
      final p = await prefs;
      return p.getBool(AppConstants.prefOnboardingComplete) ?? false;
    } catch (e) {
      LogService.error('Get onboarding complete failed', error: e);
      return false;
    }
  }

  Future<void> setOnboardingComplete(bool value) async {
    try {
      final p = await prefs;
      await p.setBool(AppConstants.prefOnboardingComplete, value);
      LogService.debug('Onboarding complete set to: $value');
    } catch (e, stackTrace) {
      LogService.error('Set onboarding complete failed',
          error: e, stackTrace: stackTrace);
    }
  }

  // Statistics
  Future<int> getTotalRemindersCreated() async {
    try {
      final p = await prefs;
      return p.getInt(AppConstants.prefTotalRemindersCreated) ?? 0;
    } catch (e) {
      LogService.error('Get total reminders created failed', error: e);
      return 0;
    }
  }

  Future<void> incrementTotalRemindersCreated() async {
    try {
      final current = await getTotalRemindersCreated();
      final p = await prefs;
      await p.setInt(AppConstants.prefTotalRemindersCreated, current + 1);
      LogService.debug('Total reminders created: ${current + 1}');
    } catch (e, stackTrace) {
      LogService.error('Increment total reminders created failed',
          error: e, stackTrace: stackTrace);
    }
  }

  Future<int> getTotalRemindersCompleted() async {
    try {
      final p = await prefs;
      return p.getInt(AppConstants.prefTotalRemindersCompleted) ?? 0;
    } catch (e) {
      LogService.error('Get total reminders completed failed', error: e);
      return 0;
    }
  }

  Future<void> incrementTotalRemindersCompleted() async {
    try {
      final current = await getTotalRemindersCompleted();
      final p = await prefs;
      await p.setInt(AppConstants.prefTotalRemindersCompleted, current + 1);
      LogService.debug('Total reminders completed: ${current + 1}');
    } catch (e, stackTrace) {
      LogService.error('Increment total reminders completed failed',
          error: e, stackTrace: stackTrace);
    }
  }

  // Clear All
  Future<void> clearAllPreferences() async {
    try {
      final p = await prefs;
      await p.clear();
      LogService.success('All preferences cleared');
    } catch (e, stackTrace) {
      LogService.error('Clear all preferences failed',
          error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Generic getters/setters
  Future<String?> getString(String key) async {
    try {
      final p = await prefs;
      return p.getString(key);
    } catch (e) {
      LogService.error('Get string failed for key: $key', error: e);
      return null;
    }
  }

  Future<void> setString(String key, String value) async {
    try {
      final p = await prefs;
      await p.setString(key, value);
    } catch (e, stackTrace) {
      LogService.error('Set string failed for key: $key',
          error: e, stackTrace: stackTrace);
    }
  }

  Future<int?> getInt(String key) async {
    try {
      final p = await prefs;
      return p.getInt(key);
    } catch (e) {
      LogService.error('Get int failed for key: $key', error: e);
      return null;
    }
  }

  Future<void> setInt(String key, int value) async {
    try {
      final p = await prefs;
      await p.setInt(key, value);
    } catch (e, stackTrace) {
      LogService.error('Set int failed for key: $key',
          error: e, stackTrace: stackTrace);
    }
  }

  Future<bool?> getBool(String key) async {
    try {
      final p = await prefs;
      return p.getBool(key);
    } catch (e) {
      LogService.error('Get bool failed for key: $key', error: e);
      return null;
    }
  }

  Future<void> setBool(String key, bool value) async {
    try {
      final p = await prefs;
      await p.setBool(key, value);
    } catch (e, stackTrace) {
      LogService.error('Set bool failed for key: $key',
          error: e, stackTrace: stackTrace);
    }
  }
}
