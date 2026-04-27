// lib/data/services/smart_reminder_parser.dart
import 'package:flutter/material.dart';

import '../../models/reminder.dart';
import '../../core/services/log_service.dart';

class SmartReminderParser {
  static final RegExp _timePhraseRegex = RegExp(
    r'(today|tomorrow|at\s\d{1,2}(:\d{2})?\s?(am|pm)?|in\s\d+\s(minutes|hours|days|weeks))',
    caseSensitive: false,
  );

  static final Map<String, int> _priorityMap = {
    'high': 3,
    'important': 3,
    'urgent': 3,
    'medium': 2,
    'normal': 2,
    'low': 1,
    'default': 1,
  };

  Reminder parse(String rawText) {
    if (rawText.trim().isEmpty) {
      throw const FormatException('Reminder text cannot be empty');
    }

    try {
      DateTime scheduledTime = _parseDateTime(rawText);
      int priority = _parsePriority(rawText);
      final repeatInfo = _parseRepeat(rawText);

      String title = _cleanupTitle(rawText);

      if (title.isEmpty) {
        title = "New Reminder";
      }

      title = title[0].toUpperCase() + title.substring(1);

      LogService.success('Parsed reminder: $title');

      return Reminder(
        title: title,
        description: rawText,
        dateTime: scheduledTime,
        priority: priority,
        repeatType: repeatInfo['type'] ?? 0,
        repeatInterval: repeatInfo['interval'] ?? 1,
      );
    } catch (e) {
      LogService.error('Parse error', error: e);
      throw FormatException('Could not parse reminder: $e');
    }
  }

  int _parsePriority(String text) {
    final lowerText = text.toLowerCase();
    for (var entry in _priorityMap.entries) {
      if (RegExp('\\b${entry.key}\\b', caseSensitive: false)
          .hasMatch(lowerText)) {
        return entry.value;
      }
    }
    return 1; // default
  }

  String _cleanupTitle(String text) {
    String cleaned = text.toLowerCase();

    cleaned = cleaned
        .replaceAll(RegExp(r'remind\sme\s(to)?\s?', caseSensitive: false), '')
        .trim();

    for (var key in _priorityMap.keys) {
      cleaned = cleaned
          .replaceAll(RegExp('\\b$key\\b', caseSensitive: false), '')
          .trim();
    }

    cleaned = cleaned
        .replaceAll(
            RegExp(
                r'every\s+(\d+\s+)?(day|week|month|year|monday|tuesday|wednesday|thursday|friday|saturday|sunday)s?',
                caseSensitive: false),
            '')
        .trim();

    cleaned = cleaned.replaceAll(_timePhraseRegex, '').trim();

    return cleaned;
  }

  Map<String, int> _parseRepeat(String text) {
    final lowerText = text.toLowerCase();
    int type = 0; // none
    int interval = 1;

    final repeatMatch = RegExp(
            r'every\s+(\d+\s+)?(day|week|month|year|monday|tuesday|wednesday|thursday|friday|saturday|sunday)s?',
            caseSensitive: false)
        .firstMatch(lowerText);

    if (repeatMatch != null) {
      final intervalStr = repeatMatch.group(1)?.trim();
      if (intervalStr != null) {
        interval = int.parse(intervalStr);
      }
      final unit = repeatMatch.group(2)!.toLowerCase();
      switch (unit) {
        case 'day':
        case 'days':
          type = 1; // daily
          break;
        case 'week':
        case 'weeks':
          type = 2; // weekly
          break;
        case 'month':
        case 'months':
          type = 3; // monthly
          break;
        case 'year':
        case 'years':
          type = 4; // yearly
          break;
        default:
          type = 5; // custom
          interval = _getWeekdayIndex(unit);
          break;
      }
    }

    return {'type': type, 'interval': interval};
  }

  DateTime _parseDateTime(String text) {
    final lowerText = text.toLowerCase();
    final now = DateTime.now();
    DateTime baseDate = now;

    // Parse "in X units"
    final inMatch = RegExp(r'in\s+(\d+)\s+(minute|hour|day|week|month)s?',
            caseSensitive: false)
        .firstMatch(lowerText);
    if (inMatch != null) {
      final amount = int.parse(inMatch.group(1)!);
      final unit = inMatch.group(2)!;
      switch (unit) {
        case 'minute':
          baseDate = now.add(Duration(minutes: amount));
          break;
        case 'hour':
          baseDate = now.add(Duration(hours: amount));
          break;
        case 'day':
          baseDate = now.add(Duration(days: amount));
          break;
        case 'week':
          baseDate = now.add(Duration(days: amount * 7));
          break;
        case 'month':
          baseDate = DateTime(now.year, now.month + amount, now.day);
          break;
      }
      return baseDate;
    }

    // Parse "today" or "tomorrow"
    if (lowerText.contains('tomorrow')) {
      baseDate = now.add(const Duration(days: 1));
    }

    // Parse "next weekday"
    final weekdayMatch = RegExp(
            r'next\s(monday|tuesday|wednesday|thursday|friday|saturday|sunday)',
            caseSensitive: false)
        .firstMatch(lowerText);
    if (weekdayMatch != null) {
      final targetDay = weekdayMatch.group(1)!;
      int targetIdx = _getWeekdayIndex(targetDay);
      int currentIdx = now.weekday;

      int daysUntil = (targetIdx - currentIdx + 7) % 7;
      if (daysUntil == 0) daysUntil = 7;

      baseDate = now.add(Duration(days: daysUntil));
    }

    // Parse time
    TimeOfDay timeOfDay = const TimeOfDay(hour: 9, minute: 0);
    bool timeSpecified = false;

    final timeMatch =
        RegExp(r'at\s+(\d{1,2})(?::(\d{2}))?\s*(am|pm)?', caseSensitive: false)
            .firstMatch(lowerText);
    if (timeMatch != null) {
      int hour = int.parse(timeMatch.group(1)!);
      int minute = int.tryParse(timeMatch.group(2) ?? '0') ?? 0;
      final period = timeMatch.group(3)?.toLowerCase();

      if (period == 'pm' && hour < 12) hour += 12;
      if (period == 'am' && hour == 12) hour = 0;

      timeOfDay = TimeOfDay(hour: hour, minute: minute);
      timeSpecified = true;
    }

    DateTime scheduledTime = DateTime(baseDate.year, baseDate.month,
        baseDate.day, timeOfDay.hour, timeOfDay.minute);

    if (!timeSpecified && scheduledTime.isBefore(now)) {
      scheduledTime = now.add(const Duration(hours: 1));
    } else if (scheduledTime.isBefore(now)) {
      scheduledTime = scheduledTime.add(const Duration(days: 1));
    }

    return scheduledTime;
  }

  int _getWeekdayIndex(String day) {
    switch (day.toLowerCase()) {
      case 'monday':
        return 1;
      case 'tuesday':
        return 2;
      case 'wednesday':
        return 3;
      case 'thursday':
        return 4;
      case 'friday':
        return 5;
      case 'saturday':
        return 6;
      case 'sunday':
        return 7;
      default:
        return 1;
    }
  }
}
