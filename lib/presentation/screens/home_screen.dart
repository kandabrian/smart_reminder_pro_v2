import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:confetti/confetti.dart';

// Data Layer
import '../../models/reminder.dart';
import '../../data/services/db_helper.dart';
import '../../data/services/notification_service.dart';

// Core
import '../../core/utils/time_utils.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';

// Widgets & Dialogs
import '../dialogs/add_edit_reminder_dialog.dart';
import '../widgets/smart_floating_action_button.dart';
import '../widgets/reminder_search_delegate.dart';

// Screens
import 'analytics_screen.dart';
import 'privacy_policy_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  List<Reminder> _reminders = [];
  List<Reminder> _filteredReminders = [];
  bool _isLoading = true;

  late ConfettiController _confettiController;
  late TabController _tabController;
  String _searchQuery = '';

  // Countdown Timer
  Timer? _countdownTimer;
  String _countdownText = 'Loading next reminder...';

  final List<String> _tabs = ['All', 'Today', 'Pending', 'Completed'];

  @override
  void initState() {
    super.initState();
    _confettiController =
        ConfettiController(duration: const Duration(seconds: 2));
    _tabController = TabController(length: _tabs.length, vsync: this);
    _initializeData();
    _tabController.addListener(_handleTabChange);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startCountdownTimer();
      _loadReminders();
    } else if (state == AppLifecycleState.paused) {
      _countdownTimer?.cancel();
    }
  }

  Future<void> _initializeData() async {
    try {
      // Initialize database
      await DBHelper.instance.database;

      // Request permissions & init notifications
      await NotificationService().requestPermissions();
      await NotificationService().init();

      // Load reminders
      await _loadReminders();
      _startCountdownTimer();
    } catch (e) {
      debugPrint('Initialization error: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _handleTabChange() {
    if (!_tabController.indexIsChanging) {
      _applyFilters();
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _confettiController.dispose();
    _tabController.removeListener(_handleTabChange);
    _tabController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _loadReminders() async {
    if (!mounted) return;
    try {
      final loaded = await DBHelper.instance.getAllReminders();
      if (mounted) {
        setState(() {
          _reminders = List.from(loaded);
          _applyFilters();
          _isLoading = false;
        });
        _updateCountdown();
      }
    } catch (e) {
      debugPrint('Error loading reminders: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _applyFilters() {
    var filtered = _reminders;
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((r) {
        final titleMatch =
            r.title.toLowerCase().contains(_searchQuery.toLowerCase());
        final descMatch =
            r.description?.toLowerCase().contains(_searchQuery.toLowerCase()) ??
                false;
        return titleMatch || descMatch;
      }).toList();
    }
    if (mounted) {
      setState(() => _filteredReminders = filtered);
    }
  }

  void _startCountdownTimer() {
    _updateCountdown();
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateCountdown();
    });
  }

  void _updateCountdown() {
    if (!mounted) return;
    final pending = _reminders
        .where((r) => !r.isDone && r.dateTime.isAfter(DateTime.now()))
        .toList();
    if (pending.isEmpty) {
      setState(() {
        _countdownText = 'No upcoming reminders';
      });
      return;
    }
    pending.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    final nextReminder = pending.first;
    final difference = nextReminder.dateTime.difference(DateTime.now());
    if (difference.isNegative) {
      setState(() {
        _countdownText = 'Reminder overdue!';
      });
      return;
    }
    final hours = difference.inHours;
    final minutes = difference.inMinutes % 60;
    final seconds = difference.inSeconds % 60;
    String locationTag = nextReminder.locationName != null
        ? ' (📍 Near ${nextReminder.locationName})'
        : '';
    if (mounted) {
      setState(() {
        if (hours > 0) {
          _countdownText =
              '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')} until "${nextReminder.title}"$locationTag';
        } else {
          _countdownText =
              '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')} until "${nextReminder.title}"$locationTag';
        }
      });
    }
  }

  Future<void> _addOrUpdateReminder(Reminder reminder) async {
    try {
      if (reminder.id == null) {
        final id = await DBHelper.instance.insertReminder(reminder);
        final saved = reminder.copyWith(id: id);
        await Future.delayed(const Duration(milliseconds: 200));
        try {
          await NotificationService().scheduleReminderNotification(saved);
        } catch (e) {
          debugPrint('Notification error (non-critical): $e');
        }
        await _loadReminders();
        _showSnackbar('Reminder created successfully! ✅');
      } else {
        await DBHelper.instance.updateReminder(reminder);
        await Future.delayed(const Duration(milliseconds: 200));
        try {
          await NotificationService().scheduleReminderNotification(reminder);
        } catch (e) {
          debugPrint('Notification error (non-critical): $e');
        }
        await _loadReminders();
        _showSnackbar('Reminder updated! ✅');
      }
    } catch (e) {
      debugPrint('Error saving reminder: $e');
      _showSnackbar('Error: Could not save reminder - $e', isError: true);
    }
  }

  Future<void> _deleteReminder(Reminder reminder) async {
    try {
      if (reminder.id != null) {
        await DBHelper.instance.deleteReminder(reminder.id!);
        try {
          await NotificationService().cancelNotification(reminder.id!);
        } catch (e) {
          debugPrint('Notification cancel error: $e');
        }
        await Future.delayed(const Duration(milliseconds: 200));
      }
      _showSnackbar('Reminder deleted ✅');
      await _loadReminders();
    } catch (e) {
      debugPrint('Error deleting reminder: $e');
      _showSnackbar('Error: Could not delete reminder', isError: true);
    }
  }

  Future<void> _toggleReminderStatus(Reminder reminder, bool isDone) async {
    try {
      final updated = reminder.copyWith(isDone: isDone);
      await DBHelper.instance.updateReminder(updated);
      await Future.delayed(const Duration(milliseconds: 200));
      try {
        if (updated.isDone) {
          await NotificationService().cancelNotification(updated.id ?? 0);
        } else {
          await NotificationService().scheduleReminderNotification(updated);
        }
      } catch (e) {
        debugPrint('Notification error (non-critical): $e');
      }
      if (isDone) {
        _confettiController.play();
        _showSnackbar('Great job! Reminder completed 🎉');
      } else {
        _showSnackbar('Reminder unmarked ✅');
      }
      await _loadReminders();
    } catch (e) {
      debugPrint('Error updating reminder status: $e');
      _showSnackbar('Error: Could not update status - $e', isError: true);
    }
  }

  void _openAddEditDialog([Reminder? reminder]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddEditReminderDialog(
        reminder: reminder,
        onSave: (newReminder) {
          Navigator.pop(context);
          _addOrUpdateReminder(newReminder);
        },
      ),
    );
  }

  void _showSnackbar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
        ),
        backgroundColor: isError ? AppTheme.errorColor : AppTheme.successColor,
        behavior: SnackBarBehavior.fixed,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Color _priorityColor(int priority) => switch (priority) {
        3 => AppTheme.errorColor,
        2 => AppTheme.warningColor,
        _ => AppTheme.successColor,
      };

  String _priorityText(int priority) => switch (priority) {
        3 => 'HIGH',
        2 => 'MEDIUM',
        _ => 'LOW',
      };

  Widget _buildReminderCard(Reminder reminder) {
    return Slidable(
      key: ValueKey(reminder.id),
      startActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.25,
        children: [
          SlidableAction(
            onPressed: (_) => _toggleReminderStatus(reminder, !reminder.isDone),
            backgroundColor: AppTheme.successColor,
            foregroundColor: Colors.white,
            icon: reminder.isDone ? Icons.restore_rounded : Icons.check_rounded,
            label: reminder.isDone ? 'Undo' : 'Complete',
          ),
        ],
      ),
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.25,
        children: [
          SlidableAction(
            onPressed: (_) => _deleteReminder(reminder),
            backgroundColor: AppTheme.errorColor,
            foregroundColor: Colors.white,
            icon: Icons.delete_rounded,
            label: 'Delete',
          ),
        ],
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withOpacity(0.8),
              Colors.white.withOpacity(0.4),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryColor.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
          border: Border.all(
            color: Colors.white.withOpacity(0.5),
            width: 1.5,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: InkWell(
              onTap: () => _openAddEditDialog(reminder),
              borderRadius:
                  BorderRadius.circular(AppConstants.borderRadiusLarge),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    _buildAnimatedCheckbox(reminder),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildReminderDetails(reminder),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedCheckbox(Reminder reminder) {
    return GestureDetector(
      onTap: () => _toggleReminderStatus(reminder, !reminder.isDone),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: reminder.isDone ? AppTheme.successColor : Colors.transparent,
          border: Border.all(
            color:
                reminder.isDone ? AppTheme.successColor : Colors.grey.shade400,
            width: 2,
          ),
          boxShadow: reminder.isDone
              ? [
                  BoxShadow(
                    color: AppTheme.successColor.withOpacity(0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  )
                ]
              : [],
        ),
        child: reminder.isDone
            ? const Icon(Icons.check, size: 18, color: Colors.white)
            : null,
      ),
    );
  }

  Widget _buildReminderDetails(Reminder reminder) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                reminder.title,
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: reminder.isDone
                      ? Colors.grey.shade500
                      : Theme.of(context).colorScheme.onSurface,
                  decoration:
                      reminder.isDone ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
            _buildPriorityBadge(reminder.priority),
          ],
        ),
        if (reminder.description?.isNotEmpty ?? false) ...[
          const SizedBox(height: 6),
          Text(
            reminder.description!,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: Colors.grey.shade600,
              decoration: reminder.isDone ? TextDecoration.lineThrough : null,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Icon(Icons.access_time_filled_rounded,
                size: 16, color: AppTheme.primaryColor),
            const SizedBox(width: 6),
            Text(
              TimeUtils.humanReadableDateTime(reminder.dateTime),
              style: GoogleFonts.outfit(
                color: Colors.grey.shade700,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (reminder.locationName != null) ...[
              const SizedBox(width: 12),
              const Icon(Icons.location_on_rounded,
                  size: 16, color: Colors.orange),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  reminder.locationName!,
                  style: GoogleFonts.outfit(
                    color: Colors.grey.shade700,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildPriorityBadge(int priority) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _priorityColor(priority).withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _priorityColor(priority).withOpacity(0.3)),
      ),
      child: Text(
        _priorityText(priority),
        style: GoogleFonts.outfit(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: _priorityColor(priority),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildEmptyState(String tab) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(60),
              ),
              child: Icon(
                Icons.event_note_rounded,
                size: 60,
                color: AppTheme.primaryColor.withOpacity(0.5),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              tab == 'All' ? 'No reminders yet' : 'No $tab reminders',
              style: GoogleFonts.outfit(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Tap the + button to create one',
              style: GoogleFonts.inter(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Loading reminders...',
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    return TabBarView(
      controller: _tabController,
      children: _tabs.map((tab) {
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final tomorrow = today.add(const Duration(days: 1));
        final filtered = _filteredReminders.where((r) {
          switch (tab) {
            case 'Today':
              return !r.isDone &&
                  !r.dateTime.isBefore(today) &&
                  r.dateTime.isBefore(tomorrow);
            case 'Pending':
              return !r.isDone && r.dateTime.isAfter(now);
            case 'Completed':
              return r.isDone;
            case 'All':
            default:
              return true;
          }
        }).toList();

        if (_isLoading) return _buildLoadingState();
        if (filtered.isEmpty) return _buildEmptyState(tab);

        return RefreshIndicator(
          onRefresh: _loadReminders,
          color: AppTheme.primaryColor,
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 100),
            itemCount: filtered.length,
            itemBuilder: (_, i) => _buildReminderCard(filtered[i]),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white,
                AppTheme.primaryColor.withOpacity(0.05),
              ],
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppConstants.appName,
              style: GoogleFonts.outfit(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: AppTheme.primaryColor,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _countdownText,
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryColor.withOpacity(0.8),
                ),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            color: AppTheme.primaryColor,
            onPressed: () async {
              final result = await showSearch(
                context: context,
                delegate:
                    ReminderSearchDelegate(_reminders, _openAddEditDialog),
              );
              if (result != null) {
                await _loadReminders();
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.analytics_outlined),
            color: AppTheme.primaryColor,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => AnalyticsScreen(reminders: _reminders)),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            color: AppTheme.primaryColor,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: Colors.grey.shade600,
          indicatorColor: AppTheme.primaryColor,
          labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600),
          unselectedLabelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w500),
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
        ),
      ),
      body: Stack(
        children: [
          _buildBody(),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [
                AppTheme.primaryColor,
                AppTheme.secondaryColor,
                AppTheme.accentColor,
                Colors.white,
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: SmartFloatingActionButton(
        onReminderAdded: (reminder) async {
          try {
            final id = await DBHelper.instance.insertReminder(reminder);
            final created = reminder.copyWith(id: id);
            await NotificationService().scheduleReminderNotification(created);
            _showSnackbar('Reminder created!');
            await _loadReminders();
          } catch (e) {
            _showSnackbar('Failed to create reminder', isError: true);
          }
        },
        onFullAdd: () => _openAddEditDialog(),
      ),
    );
  }
}
