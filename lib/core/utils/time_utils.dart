import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class TimeUtils {
  static String humanReadableDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final date = DateTime(dateTime.year, dateTime.month, dateTime.day);

    String datePart;
    if (date.isAtSameMomentAs(today)) {
      datePart = 'Today';
    } else if (date.isAtSameMomentAs(tomorrow)) {
      datePart = 'Tomorrow';
    } else if (date.isBefore(today)) {
      final daysAgo = today.difference(date).inDays;
      if (daysAgo == 1) {
        datePart = 'Yesterday';
      } else if (daysAgo < 7) {
        datePart = '$daysAgo days ago';
      } else {
        datePart = DateFormat('MMM dd, yyyy').format(dateTime);
      }
    } else {
      final daysUntil = date.difference(today).inDays;
      if (daysUntil < 7) {
        datePart = 'In $daysUntil days';
      } else {
        datePart = DateFormat('MMM dd, yyyy').format(dateTime);
      }
    }

    final timePart = DateFormat('h:mm a').format(dateTime).toLowerCase();
    return '$datePart at $timePart';
  }

  static String formatTimeOnly(DateTime dateTime) {
    return DateFormat('h:mm a').format(dateTime).toLowerCase();
  }

  static String formatTimeOfDay(TimeOfDay timeOfDay) {
    final now = DateTime.now();
    final dateTime = DateTime(
      now.year,
      now.month,
      now.day,
      timeOfDay.hour,
      timeOfDay.minute,
    );
    return formatTimeOnly(dateTime);
  }

  static String formatDate(DateTime dateTime) {
    return DateFormat('MMM dd, yyyy').format(dateTime);
  }

  static String formatDateShort(DateTime dateTime) {
    return DateFormat('MMM dd').format(dateTime);
  }

  static bool isToday(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(dateTime.year, dateTime.month, dateTime.day);
    return date.isAtSameMomentAs(today);
  }

  static bool isTomorrow(DateTime dateTime) {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
    final date = DateTime(dateTime.year, dateTime.month, dateTime.day);
    return date.isAtSameMomentAs(tomorrow);
  }

  static bool isPast(DateTime dateTime) {
    return dateTime.isBefore(DateTime.now());
  }

  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static String getRelativeTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = dateTime.difference(now);

    if (difference.isNegative) {
      final absDiff = difference.abs();
      if (absDiff.inSeconds < 60) {
        return 'Just now';
      } else if (absDiff.inMinutes < 60) {
        return '${absDiff.inMinutes}m ago';
      } else if (absDiff.inHours < 24) {
        return '${absDiff.inHours}h ago';
      } else if (absDiff.inDays < 7) {
        return '${absDiff.inDays}d ago';
      } else {
        return formatDate(dateTime);
      }
    } else {
      if (difference.inSeconds < 60) {
        return 'in ${difference.inSeconds}s';
      } else if (difference.inMinutes < 60) {
        return 'in ${difference.inMinutes}m';
      } else if (difference.inHours < 24) {
        return 'in ${difference.inHours}h';
      } else if (difference.inDays < 7) {
        return 'in ${difference.inDays}d';
      } else {
        return formatDate(dateTime);
      }
    }
  }

  static String getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      final minutes = difference.inMinutes;
      return '$minutes minute${minutes > 1 ? 's' : ''} ago';
    } else if (difference.inHours < 24) {
      final hours = difference.inHours;
      return '$hours hour${hours > 1 ? 's' : ''} ago';
    } else if (difference.inDays < 7) {
      final days = difference.inDays;
      return '$days day${days > 1 ? 's' : ''} ago';
    } else {
      return formatDate(dateTime);
    }
  }
}