// lib/data/services/voice_service.dart
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';

import '../../core/services/log_service.dart';

class VoiceService {
  static final VoiceService _instance = VoiceService._internal();
  factory VoiceService() => _instance;
  VoiceService._internal();

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isAvailable = false;
  bool _isListening = false;
  String _lastWords = '';

  bool get isAvailable => _isAvailable;
  bool get isListening => _isListening;
  String get lastWords => _lastWords;

  Future<void> initSpeech() async {
    try {
      _isAvailable = await _speech.initialize(
        onStatus: (status) {
          LogService.debug('Speech status: $status');
          _isListening = status == 'listening';
        },
        onError: (error) {
          LogService.error('Speech error', error: error);
          _isListening = false;
        },
      );

      if (_isAvailable) {
        LogService.success('Voice service initialized');
      } else {
        LogService.warning('Speech recognition not available');
      }
    } catch (e, stackTrace) {
      LogService.error('Voice service init failed', error: e, stackTrace: stackTrace);
      _isAvailable = false;
    }
  }

  Future<bool> checkAndRequestPermission() async {
    try {
      final status = await Permission.microphone.status;

      if (status.isGranted) {
        return true;
      }

      if (status.isDenied) {
        final result = await Permission.microphone.request();
        return result.isGranted;
      }

      return false;
    } catch (e, stackTrace) {
      LogService.error('Check permission failed', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<void> startListening({
    required Function(String) onResult,
    Function(String)? onPartialResult,
    VoidCallback? onListeningStarted,
    VoidCallback? onListeningComplete,
  }) async {
    if (!_isAvailable) {
      LogService.warning('Speech recognition not available');
      return;
    }

    if (_isListening) {
      LogService.warning('Already listening');
      return;
    }

    try {
      await _speech.listen(
        onResult: (result) {
          _lastWords = result.recognizedWords;

          if (result.finalResult) {
            onResult(_lastWords);
            onListeningComplete?.call();
            LogService.debug('Final speech result: $_lastWords');
          } else if (onPartialResult != null) {
            onPartialResult(_lastWords);
            LogService.debug('Partial speech result: $_lastWords');
          }
        },
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        partialResults: onPartialResult != null,
        cancelOnError: true,
        listenMode: stt.ListenMode.confirmation,
      );

      _isListening = true;
      onListeningStarted?.call();
      LogService.success('Started listening');
    } catch (e, stackTrace) {
      LogService.error('Start listening failed', error: e, stackTrace: stackTrace);
      _isListening = false;
    }
  }

  Future<void> stopListening() async {
    if (!_isListening) return;

    try {
      await _speech.stop();
      _isListening = false;
      LogService.success('Stopped listening');
    } catch (e, stackTrace) {
      LogService.error('Stop listening failed', error: e, stackTrace: stackTrace);
    }
  }

  Future<void> cancelListening() async {
    if (!_isListening) return;

    try {
      await _speech.cancel();
      _isListening = false;
      _lastWords = '';
      LogService.success('Cancelled listening');
    } catch (e, stackTrace) {
      LogService.error('Cancel listening failed', error: e, stackTrace: stackTrace);
    }
  }

  Future<List<stt.LocaleName>> getAvailableLocales() async {
    try {
      return await _speech.locales();
    } catch (e, stackTrace) {
      LogService.error('Get locales failed', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  Future<String?> get systemLocale async {
    try {
      final locale = await _speech.systemLocale();
      return locale?.localeId;
    } catch (e, stackTrace) {
      LogService.error('Get system locale failed', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  void dispose() {
    _speech.stop();
    _isListening = false;
  }
}