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
  bool _isClearingData = false;

  String _selectedNotificationSound = 'subtle';

  final List<Map<String, dynamic>> _notificationSounds = [
    {'name': 'Subtle', 'value': 'subtle', 'icon': Icons.volume_mute_rounded},
    {'name': 'Digital', 'value': 'digital', 'icon': Icons.computer_rounded},
    {'name': 'Chime', 'value': 'chime', 'icon': Icons.notifications_active_rounded},
    {'name': 'Bell', 'value': 'bell', 'icon': Icons.notifications_rounded},
    {'name': 'Ding', 'value': 'ding', 'icon': Icons.notification_important_rounded},
    {'name': 'Pop', 'value': 'pop', 'icon': Icons.bubble_chart_rounded},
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

    if (mounted) {
      setState(() {
        _notificationsEnabled = notifications;
        _soundEnabled = sound;
        _vibrationEnabled = vibration;
        _darkModeEnabled = dark;
        _selectedNotificationSound = selectedSound;
        _locationEnabled = locationEnabled;
      });
    }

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
    _showSnackbar(value ? 'Notifications enabled' : 'Notifications disabled');
  }

  Future<void> _toggleSoundSettings(bool value) async {
    setState(() => _soundEnabled = value);
    await PreferenceService.instance.setSoundEnabled(value);
    _showSnackbar(value ? 'Sound enabled' : 'Sound disabled');
  }

  Future<void> _toggleVibrationSettings(bool value) async {
    setState(() => _vibrationEnabled = value);
    await PreferenceService.instance.setVibrationEnabled(value);
    _showSnackbar(value ? 'Vibration enabled' : 'Vibration disabled');
  }

  Future<void> _toggleDarkMode(bool value) async {
    setState(() => _darkModeEnabled = value);
    await PreferenceService.instance.setDarkModeEnabled(value);
    themeNotifier.value = value ? ThemeMode.dark : ThemeMode.light;
    _showSnackbar(value ? 'Dark mode enabled' : 'Light mode enabled');
  }

  Future<void> _toggleLocationEnabled(bool value) async {
    if (value) {
      // Request permissions first
      final hasPermission = await LocationService.instance.checkPermissions();
      if (!hasPermission) {
        final granted = await LocationService.instance.requestPermissions();
        if (!granted) {
          _showSnackbar('Location permission denied', isError: true);
          return;
        }
      }
      await LocationService.instance.init();
    } else {
      LocationService.instance.stopMonitoring();
    }

    setState(() => _locationEnabled = value);
    await PreferenceService.instance.setLocationEnabled(value);
    _showSnackbar(value ? 'Location services enabled' : 'Location services disabled');
  }

  Future<void> _selectNotificationSound(String value) async {
    setState(() => _selectedNotificationSound = value);
    await PreferenceService.instance.setNotificationSound(value);
    // Preview the sound
    await NotificationService().previewNotificationSound(value);
  }

  Future<void> _confirmClearData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge),
        ),
        title: Row(
          children: [
            Icon(Icons.warning_rounded, color: AppTheme.errorColor, size: 28),
            const SizedBox(width: 12),
            Text(
              'Clear All Data?',
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w700,
                fontSize: 20,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This will permanently delete:',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 12),
            _buildWarningItem('All reminders'),
            _buildWarningItem('All preferences'),
            _buildWarningItem('All notifications'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.errorColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
                border: Border.all(
                  color: AppTheme.errorColor.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded, color: AppTheme.errorColor, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This action cannot be undone',
                      style: GoogleFonts.inter(
                        color: AppTheme.errorColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
              ),
            ),
            child: Text(
              'Clear All',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _clearAllData();
    }
  }

  Widget _buildWarningItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(Icons.close_rounded, size: 16, color: AppTheme.errorColor),
          const SizedBox(width: 8),
          Text(
            text,
            style: GoogleFonts.inter(fontSize: 13),
          ),
        ],
      ),
    );
  }

  Future<void> _clearAllData() async {
    setState(() => _isClearingData = true);
    try {
      await DBHelper.instance.deleteAllReminders();
      await NotificationService().cancelAllNotifications();
      await PreferenceService.instance.clearAllPreferences();

      // Reset to defaults
      themeNotifier.value = ThemeMode.light;

      if (mounted) {
        _showSnackbar('All data cleared successfully', isSuccess: true);
        await _loadSettings(); // Reload default settings
      }
    } catch (e) {
      if (mounted) {
        _showSnackbar('Failed to clear data: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isClearingData = false);
      }
    }
  }

  void _showSnackbar(String message, {bool isError = false, bool isSuccess = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline_rounded :
              isSuccess ? Icons.check_circle_outline_rounded :
              Icons.info_outline_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? AppTheme.errorColor :
        isSuccess ? AppTheme.successColor :
        AppTheme.primaryColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.outfit(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppTheme.primaryColor,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildToggleTile({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
    String? subtitle,
    IconData? icon,
    Color? color,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        border: Border.all(
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.1),
        ),
      ),
      child: ListTile(
        title: Text(
          title,
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        subtitle: subtitle != null
            ? Text(
          subtitle,
          style: GoogleFonts.inter(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
          ),
        )
            : null,
        leading: icon != null
            ? Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: (color ?? AppTheme.primaryColor).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color ?? AppTheme.primaryColor, size: 20),
        )
            : null,
        trailing: Switch(
          value: value,
          onChanged: onChanged,
          activeColor: AppTheme.primaryColor,
        ),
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
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        border: Border.all(
          color: isDestructive
              ? AppTheme.errorColor.withOpacity(0.3)
              : Theme.of(context).colorScheme.onSurface.withOpacity(0.1),
        ),
      ),
      child: ListTile(
        title: Text(
          title,
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 15,
            color: isDestructive ? AppTheme.errorColor : null,
          ),
        ),
        subtitle: subtitle != null
            ? Text(
          subtitle,
          style: GoogleFonts.inter(
            fontSize: 12,
            color: isDestructive
                ? AppTheme.errorColor.withOpacity(0.7)
                : Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
          ),
        )
            : null,
        leading: icon != null
            ? Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: (color ?? AppTheme.primaryColor).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color ?? AppTheme.primaryColor, size: 20),
        )
            : null,
        onTap: onTap,
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
        ),
      ),
    );
  }

  Widget _buildSoundSelection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        border: Border.all(
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.music_note_rounded,
                    color: AppTheme.primaryColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Notification Sound',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ..._notificationSounds.map((sound) => RadioListTile<String>(
            title: Text(
              sound['name'],
              style: GoogleFonts.inter(fontSize: 14),
            ),
            value: sound['value'],
            groupValue: _selectedNotificationSound,
            onChanged: _soundEnabled ? (value) => _selectNotificationSound(value!) : null,
            activeColor: AppTheme.primaryColor,
            secondary: Icon(
              sound['icon'],
              color: _selectedNotificationSound == sound['value']
                  ? AppTheme.primaryColor
                  : Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
              size: 20,
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildAppInfo() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            Icons.notifications_active_rounded,
            size: 48,
            color: Colors.white,
          ),
          const SizedBox(height: 12),
          Text(
            AppConstants.appName,
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Version ${AppConstants.appVersion}',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: Colors.white.withOpacity(0.9),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppConstants.appTagline,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Colors.white.withOpacity(0.9),
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Settings',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w800,
            fontSize: 24,
            color: AppTheme.primaryColor,
          ),
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: _isClearingData
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppTheme.primaryColor),
            const SizedBox(height: 16),
            Text(
              'Clearing data...',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          ],
        ),
      )
          : ListView(
        children: [
          const SizedBox(height: 8),

          // Notifications Section
          _buildSectionHeader('Notifications'),
          _buildToggleTile(
            title: 'Enable Notifications',
            value: _notificationsEnabled,
            onChanged: _toggleNotificationSettings,
            subtitle: 'Receive reminder alerts',
            icon: Icons.notifications_rounded,
            color: AppTheme.primaryColor,
          ),
          _buildToggleTile(
            title: 'Sound',
            value: _soundEnabled,
            onChanged: _toggleSoundSettings,
            subtitle: 'Play sound for notifications',
            icon: Icons.volume_up_rounded,
            color: AppTheme.primaryColor,
          ),
          _buildToggleTile(
            title: 'Vibration',
            value: _vibrationEnabled,
            onChanged: _toggleVibrationSettings,
            subtitle: 'Vibrate on notifications',
            icon: Icons.vibration_rounded,
            color: AppTheme.primaryColor,
          ),
          const SizedBox(height: 8),
          _buildSoundSelection(),

          // Appearance Section
          _buildSectionHeader('Appearance'),
          _buildToggleTile(
            title: 'Dark Mode',
            value: _darkModeEnabled,
            onChanged: _toggleDarkMode,
            subtitle: 'Use dark theme',
            icon: _darkModeEnabled ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
            color: _darkModeEnabled ? AppTheme.primaryColor : AppTheme.accentColor,
          ),

          // Location Section
          _buildSectionHeader('Location'),
          _buildToggleTile(
            title: 'Location Services',
            value: _locationEnabled,
            onChanged: _toggleLocationEnabled,
            subtitle: 'Enable location-based reminders',
            icon: Icons.location_on_rounded,
            color: AppTheme.errorColor,
          ),

          // About Section
          _buildSectionHeader('About'),
          _buildActionTile(
            title: 'Privacy Policy',
            subtitle: 'View our privacy policy',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const PrivacyPolicyScreen()),
            ),
            icon: Icons.privacy_tip_rounded,
            color: AppTheme.infoColor,
          ),

          // Data Management Section
          _buildSectionHeader('Data Management'),
          _buildActionTile(
            title: 'Clear All Data',
            subtitle: 'Delete all reminders and reset app',
            icon: Icons.delete_forever_rounded,
            onTap: _confirmClearData,
            color: AppTheme.errorColor,
            isDestructive: true,
          ),

          const SizedBox(height: 24),
          _buildAppInfo(),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}