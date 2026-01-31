import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/reminder.dart';
import '../../data/services/voice_service.dart';
import '../../data/services/smart_reminder_parser.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/log_service.dart';

class SmartFloatingActionButton extends StatefulWidget {
  final Function(Reminder) onReminderAdded;
  final VoidCallback onFullAdd;

  const SmartFloatingActionButton({
    super.key,
    required this.onReminderAdded,
    required this.onFullAdd,
  });

  @override
  State<SmartFloatingActionButton> createState() => _SmartFloatingActionButtonState();
}

class _SmartFloatingActionButtonState extends State<SmartFloatingActionButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;
  late Animation<Offset> _slideAnimation;

  final VoiceService _voiceService = VoiceService();
  final SmartReminderParser _parser = SmartReminderParser();
  final TextEditingController _quickTextController = TextEditingController();

  final ValueNotifier<bool> _isExpandedNotifier = ValueNotifier(false);
  final ValueNotifier<bool> _isListeningNotifier = ValueNotifier(false);
  final ValueNotifier<String> _listeningTextNotifier = ValueNotifier('');

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutBack,
      ),
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOut,
      ),
    );

    _voiceService.initSpeech();
  }

  void _toggleExpanded() {
    _isExpandedNotifier.value = !_isExpandedNotifier.value;
    if (_isExpandedNotifier.value) {
      _animationController.forward();
    } else {
      _animationController.reverse();
      if (_isListeningNotifier.value) {
        _stopListening();
      }
      _quickTextController.clear();
      _listeningTextNotifier.value = '';
    }
  }

  Future<void> _startListening() async {
    final bool hasPermission = await _voiceService.checkAndRequestPermission();

    if (!hasPermission) {
      _showSnackBar('Microphone permission required');
      return;
    }

    await _voiceService.startListening(
      onResult: (text) {
        if (text.isNotEmpty) {
          _listeningTextNotifier.value = text;
          _quickTextController.text = text;
          _stopListening();
          _submitTextForParsing();
        }
      },
      onListeningStarted: () {
        _isListeningNotifier.value = true;
        _listeningTextNotifier.value = 'Listening...';
        _quickTextController.clear();
        HapticFeedback.lightImpact();
      },
    );
  }

  Future<void> _stopListening() async {
    await _voiceService.stopListening();
    _isListeningNotifier.value = false;
    _listeningTextNotifier.value = '';
  }

  void _submitTextForParsing() {
    final text = _quickTextController.text.trim();
    if (text.isEmpty) return;

    try {
      final reminder = _parser.parse(text);
      widget.onReminderAdded(reminder);
      _toggleExpanded();
      _showSnackBar('Reminder created: ${reminder.title}');
    } catch (e) {
      LogService.error('Parsing failed', error: e);
      _showSnackBar('Failed to create reminder. Please try again.');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge),
        ),
        backgroundColor: AppTheme.primaryColor,
      ),
    );
  }

  Widget _buildExpandedContent() {
    return Positioned(
      bottom: 80 + MediaQuery.of(context).padding.bottom,
      right: 20,
      child: SlideTransition(
        position: _slideAnimation,
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: FadeTransition(
            opacity: _opacityAnimation,
            child: Container(
              width: MediaQuery.of(context).size.width * 0.85,
              constraints: const BoxConstraints(maxWidth: 400),
              decoration: AppTheme.glassDecoration(
                borderRadius: AppConstants.borderRadiusLarge,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Header
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppTheme.primaryColor.withOpacity(0.1),
                              Colors.transparent,
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                gradient: AppTheme.primaryGradient,
                                borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
                              ),
                              child: const Icon(
                                Icons.mic_rounded,
                                size: 20,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Quick Add',
                                    style: GoogleFonts.outfit(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'Speak or type your reminder',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Input Section
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: ValueListenableBuilder<String>(
                          valueListenable: _listeningTextNotifier,
                          builder: (context, listeningText, child) {
                            return Column(
                              children: [
                                if (listeningText.isNotEmpty)
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: AppTheme.successColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Heard:',
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.successColor,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          listeningText,
                                          style: GoogleFonts.inter(
                                            fontSize: 14,
                                            color: Theme.of(context).colorScheme.onSurface,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                const SizedBox(height: 16),
                                Container(
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).cardColor.withOpacity(0.5),
                                    borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
                                  ),
                                  child: TextField(
                                    controller: _quickTextController,
                                    maxLines: 2,
                                    style: GoogleFonts.inter(
                                      fontSize: 15,
                                      color: Theme.of(context).colorScheme.onSurface,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'Type your reminder here...',
                                      border: InputBorder.none,
                                      contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 16,
                                      ),
                                      suffixIcon: ValueListenableBuilder<bool>(
                                        valueListenable: _isListeningNotifier,
                                        builder: (context, isListening, child) {
                                          return Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                icon: AnimatedSwitcher(
                                                  duration: const Duration(milliseconds: 200),
                                                  child: Icon(
                                                    isListening
                                                        ? Icons.stop_circle_rounded
                                                        : Icons.mic_rounded,
                                                    key: ValueKey(isListening),
                                                    color: isListening
                                                        ? AppTheme.errorColor
                                                        : AppTheme.primaryColor,
                                                    size: 24,
                                                  ),
                                                ),
                                                onPressed: isListening ? _stopListening : _startListening,
                                              ),
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.send_rounded,
                                                  color: AppTheme.successColor,
                                                  size: 24,
                                                ),
                                                onPressed: _submitTextForParsing,
                                              ),
                                            ],
                                          );
                                        },
                                      ),
                                    ),
                                    onSubmitted: (_) => _submitTextForParsing(),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),

                      // Divider
                      Divider(
                        height: 1,
                        color: Colors.white.withOpacity(0.1),
                      ),

                      // Full Add Button
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            _toggleExpanded();
                            widget.onFullAdd();
                          },
                          borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
                                  ),
                                  child: const Icon(
                                    Icons.add_rounded,
                                    color: AppTheme.primaryColor,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Create Full Reminder',
                                        style: GoogleFonts.outfit(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        'Advanced options & scheduling',
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppTheme.primaryColor,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMainButton() {
    return ValueListenableBuilder<bool>(
      valueListenable: _isExpandedNotifier,
      builder: (context, isExpanded, child) {
        return FloatingActionButton(
          elevation: 8,
          backgroundColor: isExpanded ? Colors.grey.shade700 : AppTheme.primaryColor,
          foregroundColor: Colors.white,
          onPressed: _toggleExpanded,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) {
              return ScaleTransition(
                scale: animation,
                child: child,
              );
            },
            child: Icon(
              isExpanded ? Icons.close_rounded : Icons.add_rounded,
              size: 28,
              key: ValueKey(isExpanded),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _isExpandedNotifier,
      builder: (context, isExpanded, child) {
        return Stack(
          alignment: Alignment.bottomRight,
          children: [
            // Backdrop
            if (isExpanded)
              GestureDetector(
                onTap: _toggleExpanded,
                child: Container(
                  color: Colors.black.withOpacity(0.3),
                ),
              ),

            // Expanded Content
            if (isExpanded) _buildExpandedContent(),

            // Main FAB
            Positioned(
              bottom: 20 + MediaQuery.of(context).padding.bottom,
              right: 20,
              child: _buildMainButton(),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    _quickTextController.dispose();
    _isExpandedNotifier.dispose();
    _isListeningNotifier.dispose();
    _listeningTextNotifier.dispose();
    super.dispose();
  }
}