import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/reminder.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/time_utils.dart';

class SearchScreen extends StatefulWidget {
  final List<Reminder> allReminders;
  final Function(Reminder) onReminderTap;

  const SearchScreen({
    super.key,
    required this.allReminders,
    required this.onReminderTap,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Reminder> _searchResults = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    setState(() {
      _isSearching = true;
    });

    // Simple debounce
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;

      final results = widget.allReminders.where((reminder) {
        final titleMatch = reminder.title.toLowerCase().contains(query.toLowerCase());
        final descMatch = reminder.description?.toLowerCase().contains(query.toLowerCase()) ?? false;
        return titleMatch || descMatch;
      }).toList();

      if (mounted) {
        setState(() {
          _searchResults = results;
          _isSearching = false;
        });
      }
    });
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _searchResults = [];
      _isSearching = false;
    });
  }

  Widget _buildReminderCard(Reminder reminder) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      decoration: AppTheme.glassDecoration(borderRadius: AppConstants.borderRadiusLarge),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              widget.onReminderTap(reminder);
              Navigator.pop(context);
            },
            borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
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
                            decoration: reminder.isDone ? TextDecoration.lineThrough : null,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Color(AppConstants.getPriorityColor(reminder.priority)).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          AppConstants.getPriorityLabel(reminder.priority),
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(AppConstants.getPriorityColor(reminder.priority)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (reminder.description != null) const SizedBox(height: 8),
                  if (reminder.description != null)
                    Text(
                      reminder.description!,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.access_time_rounded, size: 16, color: AppTheme.primaryColor),
                      const SizedBox(width: 8),
                      Text(
                        TimeUtils.humanReadableDateTime(reminder.dateTime),
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasQuery = _searchController.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search Reminders'),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200),
              ),
            ),
            child: TextField(
              controller: _searchController,
              autofocus: true,
              style: GoogleFonts.inter(
                color: Theme.of(context).colorScheme.onSurface,
              ),
              decoration: InputDecoration(
                hintText: 'Search reminders...',
                hintStyle: GoogleFonts.inter(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                prefixIcon: Icon(Icons.search_rounded, color: AppTheme.primaryColor),
                suffixIcon: hasQuery
                    ? IconButton(
                  onPressed: _clearSearch,
                  icon: const Icon(Icons.clear_rounded),
                  color: AppTheme.primaryColor,
                )
                    : null,
              ),
            ),
          ),

          // Search Results
          Expanded(
            child: _isSearching
                ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
              ),
            )
                : _searchResults.isEmpty
                ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      hasQuery ? Icons.search_off_rounded : Icons.search_rounded,
                      size: 80,
                      color: Colors.grey.shade300,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      hasQuery ? 'No results found' : 'Search Reminders',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      hasQuery ? 'Try different keywords' : 'Type to search for reminders',
                      style: TextStyle(color: Colors.grey.shade500),
                    ),
                  ],
                ),
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: _searchResults.length,
              itemBuilder: (context, index) {
                return _buildReminderCard(_searchResults[index]);
              },
            ),
          ),
        ],
      ),
    );
  }
}