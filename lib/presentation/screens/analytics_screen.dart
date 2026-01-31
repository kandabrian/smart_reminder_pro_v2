import 'package:flutter/material.dart';
import 'package:flutter_heatmap_calendar/flutter_heatmap_calendar.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math';

import '../../models/reminder.dart';
import '../../core/utils/time_utils.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';

class AnalyticsScreen extends StatefulWidget {
  final List<Reminder> reminders;
  const AnalyticsScreen({super.key, required this.reminders});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  late Map<DateTime, int> _heatmapData;
  late int _currentStreak;
  late int _bestStreak;
  late double _completionRate;
  late double _averageCompletionTime;

  @override
  void initState() {
    super.initState();
    _processData();
  }

  void _processData() {
    final completedReminders = widget.reminders.where((r) => r.isDone).toList();
    final pendingReminders = widget.reminders.where((r) => !r.isDone).toList();

    // Heatmap Data
    _heatmapData = {};
    for (final reminder in completedReminders) {
      final day = DateTime(reminder.dateTime.year, reminder.dateTime.month, reminder.dateTime.day);
      _heatmapData[day] = (_heatmapData[day] ?? 0) + 1;
    }

    // Stats
    final total = widget.reminders.length;
    final completed = completedReminders.length;
    _completionRate = total > 0 ? (completed / total * 100).clamp(0, 100) : 0.0;

    // Average completion time
    if (completedReminders.isNotEmpty) {
      final now = DateTime.now();
      int totalMinutes = 0;
      for (final reminder in completedReminders) {
        final scheduled = reminder.dateTime;
        totalMinutes += max(0, now.difference(scheduled).inMinutes);
      }
      _averageCompletionTime = totalMinutes / completedReminders.length;
    } else {
      _averageCompletionTime = 0;
    }

    // Streaks
    _currentStreak = _calculateCurrentStreak(completedReminders);
    _bestStreak = _calculateBestStreak(completedReminders);
  }

  int _calculateCurrentStreak(List<Reminder> completed) {
    if (completed.isEmpty) return 0;

    final completedDays = completed.map((r) {
      return DateTime(r.dateTime.year, r.dateTime.month, r.dateTime.day);
    }).toSet();

    DateTime checkDate = DateTime.now();
    int streak = 0;

    while (true) {
      final dayKey = DateTime(checkDate.year, checkDate.month, checkDate.day);
      if (!completedDays.any((d) => TimeUtils.isSameDay(d, dayKey))) break;
      streak++;
      checkDate = checkDate.subtract(const Duration(days: 1));
    }

    return streak;
  }

  int _calculateBestStreak(List<Reminder> completed) {
    if (completed.isEmpty) return 0;

    final completedDays = completed.map((r) {
      return DateTime(r.dateTime.year, r.dateTime.month, r.dateTime.day);
    }).toSet();

    final sortedDays = completedDays.toList()..sort();

    int best = 0;
    int current = 1;

    for (int i = 1; i < sortedDays.length; i++) {
      if (sortedDays[i].difference(sortedDays[i - 1]).inDays == 1) {
        current++;
      } else {
        best = best > current ? best : current;
        current = 1;
      }
    }

    best = best > current ? best : current;
    return best;
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      decoration: AppTheme.glassDecoration(
        borderRadius: AppConstants.borderRadiusLarge,
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
                  ),
                  child: Icon(icon, size: 20, color: color),
                ),
                const Spacer(),
                if (title == 'Completion Rate')
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$value%',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              title == 'Completion Rate' ? value : title,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title == 'Completion Rate' ? 'Completion Rate' : value,
              style: GoogleFonts.outfit(
                fontSize: title == 'Completion Rate' ? 20 : 28,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final completedReminders = widget.reminders.where((r) => r.isDone).length;
    final pendingReminders = widget.reminders.where((r) => !r.isDone).length;
    final hasData = widget.reminders.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Analytics',
          style: GoogleFonts.outfit(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: AppTheme.primaryColor,
          ),
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).colorScheme.background,
              AppTheme.primaryColor.withOpacity(0.03),
            ],
          ),
        ),
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Heatmap
                  Container(
                    decoration: AppTheme.glassDecoration(
                      borderRadius: AppConstants.borderRadiusLarge,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  gradient: AppTheme.primaryGradient,
                                  borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
                                ),
                                child: const Icon(
                                  Icons.calendar_today_rounded,
                                  size: 20,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Activity Heatmap',
                                style: GoogleFonts.outfit(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          HeatMap(
                            datasets: _heatmapData,
                            colorMode: ColorMode.opacity,
                            showText: true,
                            scrollable: true,
                            colorsets: {
                              1: AppTheme.primaryColor.withOpacity(0.2),
                              3: AppTheme.primaryColor.withOpacity(0.4),
                              5: AppTheme.primaryColor.withOpacity(0.6),
                              7: AppTheme.primaryColor.withOpacity(0.8),
                              10: AppTheme.primaryColor,
                            },
                            size: 24,
                            fontSize: 10,
                            borderRadius: 6,
                            margin: const EdgeInsets.all(2),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Stats Grid
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    childAspectRatio: 1.2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    children: [
                      _buildStatCard(
                        'Total Reminders',
                        widget.reminders.length.toString(),
                        Icons.list_alt_rounded,
                        AppTheme.primaryColor,
                      ),
                      _buildStatCard(
                        'Completed',
                        completedReminders.toString(),
                        Icons.check_circle_rounded,
                        AppTheme.successColor,
                      ),
                      _buildStatCard(
                        'Pending',
                        pendingReminders.toString(),
                        Icons.pending_actions_rounded,
                        AppTheme.warningColor,
                      ),
                      _buildStatCard(
                        'Completion Rate',
                        _completionRate.toStringAsFixed(1),
                        Icons.percent_rounded,
                        AppTheme.infoColor,
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Streaks
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: AppTheme.glassDecoration(
                            borderRadius: AppConstants.borderRadiusLarge,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        AppTheme.accentColor,
                                        AppTheme.accentColor.withOpacity(0.8),
                                      ],
                                    ),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppTheme.accentColor.withOpacity(0.3),
                                        blurRadius: 10,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.whatshot_rounded,
                                    size: 30,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  '$_currentStreak',
                                  style: GoogleFonts.outfit(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.accentColor,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Current Streak',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Container(
                          decoration: AppTheme.glassDecoration(
                            borderRadius: AppConstants.borderRadiusLarge,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    gradient: AppTheme.primaryGradient,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppTheme.primaryColor.withOpacity(0.3),
                                        blurRadius: 10,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.star_rounded,
                                    size: 30,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  '$_bestStreak',
                                  style: GoogleFonts.outfit(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.primaryColor,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Best Streak',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Productivity Chart
                  if (hasData)
                    Container(
                      decoration: AppTheme.glassDecoration(
                        borderRadius: AppConstants.borderRadiusLarge,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    gradient: AppTheme.primaryGradient,
                                    borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
                                  ),
                                  child: const Icon(
                                    Icons.timeline_rounded,
                                    size: 20,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'Productivity',
                                  style: GoogleFonts.outfit(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Average Completion Time',
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _averageCompletionTime > 60
                                            ? '${(_averageCompletionTime / 60).toStringAsFixed(1)} hours'
                                            : '${_averageCompletionTime.toStringAsFixed(0)} minutes',
                                        style: GoogleFonts.outfit(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                          color: Theme.of(context).colorScheme.onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: _completionRate > 75
                                        ? const LinearGradient(
                                      colors: [AppTheme.successColor, Color(0xFF43E97B)],
                                    )
                                        : _completionRate > 50
                                        ? const LinearGradient(
                                      colors: [AppTheme.warningColor, Color(0xFFFAD961)],
                                    )
                                        : const LinearGradient(
                                      colors: [AppTheme.errorColor, Color(0xFFFF5E62)],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppTheme.primaryColor.withOpacity(0.2),
                                        blurRadius: 10,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${_completionRate.toStringAsFixed(0)}%',
                                      style: GoogleFonts.outfit(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                  if (!hasData)
                    Container(
                      decoration: AppTheme.glassDecoration(
                        borderRadius: AppConstants.borderRadiusLarge,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(40),
                        child: Column(
                          children: [
                            Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    AppTheme.primaryColor.withOpacity(0.1),
                                    AppTheme.secondaryColor.withOpacity(0.1),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(50),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.5),
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.bar_chart_rounded,
                                size: 50,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              'No Data Yet',
                              style: GoogleFonts.outfit(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Complete some reminders to see your progress!',
                              style: GoogleFonts.inter(
                                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 40),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}