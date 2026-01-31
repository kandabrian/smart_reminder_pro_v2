import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../data/services/db_helper.dart';
import '../../data/services/preference_service.dart';
import '../../data/services/notification_service.dart';
import '../../data/services/location_service.dart';
import '../../main.dart';
import 'privacy_policy_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;
  bool _darkModeEnabled = false;
  bool _locationEnabled = false;
  bool _analyticsEnabled = true;
  bool _isClearingData = false;

  String _selectedNotificationSound = 'subtle';

  final List<Map<String, dynamic>> _notificationSounds = [
    {'name': 'Subtle', 'value': 'subtle', 'icon': Icons.volume_mute_rounded},
    {'name': 'Digital', 'value': 'digital', 'icon': Icons.computer_rounded},
    {'name': 'Chime', 'value': 'chime', 'icon': Icons.notifications_active_rounded},
    {'name': 'Bell', 'value': 'bell', 'icon': Icons.notifications_rounded},
  ];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final notifications = await PreferenceService.instance.getNotificationsEnabled();
    final sound = await PreferenceService.instance.getSoundEnabled();
    final vibration = await PreferenceService.instance.getVibrationEnabled();
    final dark = await PreferenceService.instance.getDarkModeEnabled();
    final selectedSound = await PreferenceService.instance.getNotificationSound();
    final locationEnabled = await PreferenceService.instance.getLocationEnabled();

    setState(() {
      _notificationsEnabled = notifications;
      _soundEnabled = sound;
      _vibrationEnabled = vibration;
      _darkModeEnabled = dark;
      _analyticsEnabled = AppConstants.enableAnalytics;
      _selectedNotificationSound = selectedSound;
      _locationEnabled = locationEnabled;
    });

    if (_locationEnabled) {
      await LocationService.instance.init();
    }
  }

  Future<void> _toggleNotificationSettings(bool value) async {
    setState(() => _notificationsEnabled = value);
    await PreferenceService.instance.setNotificationsEnabled(value);
    if (!value) {
      await NotificationService().cancelAllNotifications();
    }
  }

  Future<void> _toggleSoundSettings(bool value) async {
    setState(() => _soundEnabled = value);
    await PreferenceService.instance.setSoundEnabled(value);
  }

  Future<void> _toggleVibrationSettings(bool value) async {
    setState(() => _vibrationEnabled = value);
    await PreferenceService.instance.setVibrationEnabled(value);
  }

  Future<void> _toggleDarkMode(bool value) async {
    setState(() => _darkModeEnabled = value);
    await PreferenceService.instance.setDarkModeEnabled(value);
    themeNotifier.value = value ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> _toggleLocationEnabled(bool value) async {
    setState(() => _locationEnabled = value);
    await PreferenceService.instance.setLocationEnabled(value);
    if (value) {
      await LocationService.instance.init();
    } else {
      LocationService.instance.stopMonitoring();
    }
  }

  Future<void> _selectNotificationSound(String value) async {
    setState(() => _selectedNotificationSound = value);
    await PreferenceService.instance.setNotificationSound(value);
    // Preview the sound
    await NotificationService().previewNotificationSound(value);
  }

  Future<void> _clearAllData() async {
    setState(() => _isClearingData = true);
    try {
      await DBHelper.instance.deleteAllReminders();
      await PreferenceService.instance.clearAllPreferences();
      await NotificationService().cancelAllNotifications();
      // Reset theme
      themeNotifier.value = ThemeMode.light;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('All data cleared successfully'),
            backgroundColor: AppTheme.successColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to clear data: $e'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
            ),
          ),
        );
      }
    } finally {
      setState(() => _isClearingData = false);
    }
  }

  Widget _buildToggleTile({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
    String? subtitle,
    IconData? icon,
    Color? color,
  }) {
    return ListTile(
      title: Text(
        title,
        style: GoogleFonts.inter(
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: subtitle != null ? Text(subtitle) : null,
      leading: icon != null ? Icon(icon, color: color) : null,
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: AppTheme.primaryColor,
      ),
    );
  }

  Widget _buildActionTile({
    required String title,
    String? subtitle,
    IconData? icon,
    VoidCallback? onTap,
    Color? color,
    bool isDestructive = false,
  }) {
    return ListTile(
      title: Text(
        title,
        style: GoogleFonts.inter(
          fontWeight: FontWeight.w600,
          color: isDestructive ? AppTheme.errorColor : null,
        ),
      ),
      subtitle: subtitle != null ? Text(subtitle) : null,
      leading: icon != null ? Icon(icon, color: color) : null,
      onTap: onTap,
      trailing: Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5)),
    );
  }

  Widget _buildSoundSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'Notification Sound',
            style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        ..._notificationSounds.map((sound) => RadioListTile<String>(
          title: Text(sound['name']),
          value: sound['value'],
          groupValue: _selectedNotificationSound,
          onChanged: (value) => _selectNotificationSound(value!),
          secondary: Icon(sound['icon'], color: AppTheme.primaryColor),
        )),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Settings',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: _isClearingData
          ? Center(
        child: CircularProgressIndicator(
          color: AppTheme.primaryColor,
        ),
      )
          : ListView(
        children: [
          const SizedBox(height: 8),
          _buildToggleTile(
            title: 'Notifications',
            value: _notificationsEnabled,
            onChanged: _toggleNotificationSettings,
            icon: Icons.notifications_rounded,
            color: AppTheme.primaryColor,
          ),
          _buildToggleTile(
            title: 'Sound',
            value: _soundEnabled,
            onChanged: _toggleSoundSettings,
            icon: Icons.volume_up_rounded,
            color: AppTheme.primaryColor,
          ),
          _buildToggleTile(
            title: 'Vibration',
            value: _vibrationEnabled,
            onChanged: _toggleVibrationSettings,
            icon: Icons.vibration_rounded,
            color: AppTheme.primaryColor,
          ),
          _buildSoundSelection(),
          _buildToggleTile(
            title: 'Dark Mode',
            value: _darkModeEnabled,
            onChanged: _toggleDarkMode,
            icon: Icons.dark_mode_rounded,
            color: AppTheme.primaryColor,
          ),
          _buildToggleTile(
            title: 'Location Services',
            value: _locationEnabled,
            onChanged: _toggleLocationEnabled,
            subtitle: 'For location-based reminders',
            icon: Icons.location_on_rounded,
            color: AppTheme.primaryColor,
          ),
          _buildActionTile(
            title: 'Privacy Policy',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const PrivacyPolicyScreen())),
            icon: Icons.privacy_tip_rounded,
            color: AppTheme.primaryColor,
          ),
          _buildActionTile(
            title: 'Clear All Data',
            subtitle: 'Delete all reminders and reset app',
            icon: Icons.delete_forever_rounded,
            onTap: _clearAllData,
            color: AppTheme.errorColor,
            isDestructive: true,
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}