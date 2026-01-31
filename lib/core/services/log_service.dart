// lib/core/services/log_service.dart
import 'package:flutter/foundation.dart';

import '../constants/app_constants.dart';

enum LogLevel { debug, info, warning, error, critical }

/// Enhanced logging service with production-ready controls
class LogService {
  static bool _enableLogging = kDebugMode && !AppConstants.isProduction;
  static LogLevel _minLogLevel = LogLevel.debug;
  static final List<LogEntry> _logHistory = [];
  static const int _maxLogHistory = 100;

  static void configure({
    bool? enableLogging,
    LogLevel minLevel = LogLevel.debug,
  }) {
    _enableLogging = enableLogging ?? (kDebugMode && !AppConstants.isProduction);
    _minLogLevel = minLevel;
  }

  static void debug(String message, {String? tag, Object? data}) {
    _log(LogLevel.debug, message, tag: tag, data: data, emoji: '🔍');
  }

  static void info(String message, {String? tag, Object? data}) {
    _log(LogLevel.info, message, tag: tag, data: data, emoji: 'ℹ️');
  }

  static void warning(String message, {String? tag, Object? data}) {
    _log(LogLevel.warning, message, tag: tag, data: data, emoji: '⚠️');
  }

  static void error(String message, {String? tag, Object? error, StackTrace? stackTrace}) {
    _log(LogLevel.error, message, tag: tag, data: error, emoji: '❌');
    if (stackTrace != null && _enableLogging) {
      debugPrint('Stack trace:\n${stackTrace.toString().split('\n').take(10).join('\n')}');
    }
  }

  static void critical(String message, {String? tag, Object? error, StackTrace? stackTrace}) {
    _log(LogLevel.critical, message, tag: tag, data: error, emoji: '🔴');
    if (stackTrace != null && _enableLogging) {
      debugPrint('Stack trace:\n${stackTrace.toString()}');
    }
  }

  static void success(String message, {String? tag, Object? data}) {
    _log(LogLevel.info, message, tag: tag, data: data, emoji: '✅');
  }

  static void _log(
      LogLevel level,
      String message, {
        String? tag,
        Object? data,
        String emoji = '📝',
      }) {
    if (!_enableLogging) return;
    if (level.index < _minLogLevel.index) return;

    final timestamp = DateTime.now().toIso8601String().substring(11, 23);
    final tagStr = tag != null ? '[$tag]' : '';
    final levelStr = level.name.toUpperCase().padRight(8);
    final dataStr = data != null ? '\nData: $data' : '';

    debugPrint('$emoji [$timestamp] $levelStr $tagStr $message$dataStr');

    _logHistory.add(LogEntry(
      level: level,
      message: message,
      tag: tag,
      data: data,
      timestamp: DateTime.now(),
    ));
    if (_logHistory.length > _maxLogHistory) _logHistory.removeAt(0);
  }
}

class LogEntry {
  final LogLevel level;
  final String message;
  final String? tag;
  final Object? data;
  final DateTime timestamp;

  LogEntry({
    required this.level,
    required this.message,
    this.tag,
    this.data,
    required this.timestamp,
  });

  @override
  String toString() {
    return '[$timestamp] ${level.name}: $message';
  }
}