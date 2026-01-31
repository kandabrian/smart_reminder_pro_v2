import 'package:flutter/material.dart';
import '../../models/reminder.dart';

class ReminderSearchDelegate extends SearchDelegate<Reminder?> {
  final List<Reminder> reminders;
  final Function(Reminder) onReminderTap;

  ReminderSearchDelegate(this.reminders, this.onReminderTap);

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          query = '';
        },
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        close(context, null);
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildSearchResults();
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return _buildSearchResults();
  }

  Widget _buildSearchResults() {
    final results = reminders.where((reminder) =>
    reminder.title.toLowerCase().contains(query.toLowerCase()) ||
        (reminder.description?.toLowerCase().contains(query.toLowerCase()) ?? false));

    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, index) {
        final reminder = results.elementAt(index);
        return ListTile(
          leading: const Icon(Icons.notifications),
          title: Text(reminder.title),
          subtitle: reminder.description != null ? Text(reminder.description!) : null,
          trailing: reminder.isDone
              ? Icon(Icons.check_circle, color: Colors.green)
              : Icon(Icons.access_time, color: Colors.orange),
          onTap: () {
            onReminderTap(reminder);
            close(context, reminder);
          },
        );
      },
    );
  }

  @override
  String get searchFieldLabel => 'Search reminders...';
}