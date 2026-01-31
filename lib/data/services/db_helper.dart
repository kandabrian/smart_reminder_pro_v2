// lib/data/services/db_helper.dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../../models/reminder.dart';
import '../../core/services/log_service.dart';
import '../../core/constants/app_constants.dart';

class DBHelper {
  DBHelper._privateConstructor();
  static final DBHelper instance = DBHelper._privateConstructor();

  static Database? _database;
  bool _isInitialized = false;

  Future<Database> get database async {
    if (_database != null && _isInitialized) return _database!;
    _database = await initDB();
    return _database!;
  }

  Future<Database> initDB() async {
    try {
      final databasesPath = await getDatabasesPath();
      final path = join(databasesPath, AppConstants.databaseName);

      LogService.debug('Initializing database at: $path');

      return await openDatabase(
        path,
        version: AppConstants.databaseVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
        onOpen: (db) async {
          LogService.success('Database opened successfully');
          _isInitialized = true;
        },
      );
    } catch (e, stackTrace) {
      LogService.error('Database init failed', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    LogService.debug('Creating database tables');

    await db.execute('''
      CREATE TABLE ${AppConstants.remindersTable}(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT,
        dateTime TEXT NOT NULL,
        priority INTEGER DEFAULT 1,
        isDone INTEGER DEFAULT 0,
        category TEXT,
        repeatType INTEGER DEFAULT 0,
        repeatInterval INTEGER DEFAULT 1,
        latitude REAL,
        longitude REAL,
        locationName TEXT,
        createdAt TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
        updatedAt TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    await _createIndexes(db);
    LogService.success('Database tables created');
  }

  Future<void> _createIndexes(Database db) async {
    LogService.debug('Creating indexes');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_isDone 
      ON ${AppConstants.remindersTable}(isDone)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_dateTime 
      ON ${AppConstants.remindersTable}(dateTime)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_priority 
      ON ${AppConstants.remindersTable}(priority)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_composite 
      ON ${AppConstants.remindersTable}(isDone, dateTime)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_category 
      ON ${AppConstants.remindersTable}(category)
    ''');

    LogService.success('Indexes created');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    LogService.debug('Upgrading database from v$oldVersion to v$newVersion');

    if (oldVersion < 2) {
      await db.execute('ALTER TABLE ${AppConstants.remindersTable} ADD COLUMN repeatType INTEGER DEFAULT 0');
      await db.execute('ALTER TABLE ${AppConstants.remindersTable} ADD COLUMN repeatInterval INTEGER DEFAULT 1');
    }

    if (oldVersion < 3) {
      await db.execute('ALTER TABLE ${AppConstants.remindersTable} ADD COLUMN latitude REAL');
      await db.execute('ALTER TABLE ${AppConstants.remindersTable} ADD COLUMN longitude REAL');
      await db.execute('ALTER TABLE ${AppConstants.remindersTable} ADD COLUMN locationName TEXT');
    }

    if (oldVersion < 4) {
      await db.execute('ALTER TABLE ${AppConstants.remindersTable} ADD COLUMN createdAt TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP');
      await db.execute('ALTER TABLE ${AppConstants.remindersTable} ADD COLUMN updatedAt TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP');
    }

    await _createIndexes(db);
    LogService.success('Database upgraded');
  }

  Future<int> insertReminder(Reminder reminder) async {
    try {
      if (!AppConstants.isValidReminderTitle(reminder.title)) {
        throw Exception(AppConstants.emptyTitle);
      }
      if (!AppConstants.isValidReminderDescription(reminder.description)) {
        throw Exception(AppConstants.descriptionTooLong);
      }

      final db = await database;

      // Ensure timestamps are set
      final now = DateTime.now();
      final reminderWithTimestamps = reminder.copyWith(
        createdAt: reminder.createdAt ?? now,
        updatedAt: now,
      );

      final id = await db.insert(
        AppConstants.remindersTable,
        reminderWithTimestamps.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      LogService.debug('Inserted reminder', data: {'id': id, 'title': reminder.title});
      return id;
    } catch (e, stackTrace) {
      LogService.error('Insert reminder failed', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<List<Reminder>> getAllReminders() async {
    try {
      final db = await database;
      final maps = await db.query(
        AppConstants.remindersTable,
        orderBy: 'dateTime ASC',
      );

      final reminders = maps.map((map) => Reminder.fromMap(map)).toList();
      LogService.debug('Retrieved ${reminders.length} reminders');
      return reminders;
    } catch (e, stackTrace) {
      LogService.error('Get reminders failed', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  Future<Reminder?> getReminderById(int id) async {
    try {
      final db = await database;
      final maps = await db.query(
        AppConstants.remindersTable,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (maps.isEmpty) {
        LogService.warning('Reminder not found', data: id);
        return null;
      }

      return Reminder.fromMap(maps.first);
    } catch (e, stackTrace) {
      LogService.error('Get reminder by ID failed', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  Future<List<Reminder>> getCompletedReminders() async {
    try {
      final db = await database;
      final maps = await db.query(
        AppConstants.remindersTable,
        where: 'isDone = 1',
        orderBy: 'updatedAt DESC',
      );

      return maps.map((map) => Reminder.fromMap(map)).toList();
    } catch (e, stackTrace) {
      LogService.error('Get completed reminders failed', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  Future<List<Reminder>> getPendingReminders() async {
    try {
      final db = await database;
      final maps = await db.query(
        AppConstants.remindersTable,
        where: 'isDone = 0 AND dateTime > ?',
        whereArgs: [DateTime.now().toIso8601String()],
        orderBy: 'dateTime ASC',
      );

      return maps.map((map) => Reminder.fromMap(map)).toList();
    } catch (e, stackTrace) {
      LogService.error('Get pending reminders failed', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  Future<List<Reminder>> getOverdueReminders() async {
    try {
      final db = await database;
      final maps = await db.query(
        AppConstants.remindersTable,
        where: 'isDone = 0 AND dateTime <= ?',
        whereArgs: [DateTime.now().toIso8601String()],
        orderBy: 'dateTime DESC',
      );

      return maps.map((map) => Reminder.fromMap(map)).toList();
    } catch (e, stackTrace) {
      LogService.error('Get overdue reminders failed', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  Future<List<Reminder>> getTodayReminders() async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day).toIso8601String();
      final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59).toIso8601String();

      final db = await database;
      final maps = await db.query(
        AppConstants.remindersTable,
        where: 'dateTime BETWEEN ? AND ? AND isDone = 0',
        whereArgs: [startOfDay, endOfDay],
        orderBy: 'dateTime ASC',
      );

      return maps.map((map) => Reminder.fromMap(map)).toList();
    } catch (e, stackTrace) {
      LogService.error('Get today reminders failed', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  Future<List<Reminder>> getRemindersByPriority(int priority) async {
    try {
      final db = await database;
      final maps = await db.query(
        AppConstants.remindersTable,
        where: 'priority = ? AND isDone = 0',
        whereArgs: [priority],
        orderBy: 'dateTime ASC',
      );

      return maps.map((map) => Reminder.fromMap(map)).toList();
    } catch (e, stackTrace) {
      LogService.error('Get reminders by priority failed', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  Future<List<Reminder>> getRemindersByCategory(String category) async {
    try {
      final db = await database;
      final maps = await db.query(
        AppConstants.remindersTable,
        where: 'category = ? AND isDone = 0',
        whereArgs: [category],
        orderBy: 'dateTime ASC',
      );

      return maps.map((map) => Reminder.fromMap(map)).toList();
    } catch (e, stackTrace) {
      LogService.error('Get reminders by category failed', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  Future<List<String>> getAllCategories() async {
    try {
      final db = await database;
      final maps = await db.rawQuery(
          'SELECT DISTINCT category FROM ${AppConstants.remindersTable} WHERE category IS NOT NULL ORDER BY category'
      );

      return maps
          .map((map) => map['category'] as String)
          .where((category) => category.isNotEmpty)
          .toList();
    } catch (e, stackTrace) {
      LogService.error('Get categories failed', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  Future<List<Reminder>> searchReminders(String query) async {
    try {
      if (query.length < AppConstants.searchMinCharacters) {
        return [];
      }

      final db = await database;
      final maps = await db.query(
        AppConstants.remindersTable,
        where: 'title LIKE ? OR description LIKE ?',
        whereArgs: ['%$query%', '%$query%'],
        orderBy: 'dateTime DESC',
        limit: AppConstants.maxSearchResults,
      );

      final results = maps.map((map) => Reminder.fromMap(map)).toList();
      LogService.debug('Search returned ${results.length} results', data: query);
      return results;
    } catch (e, stackTrace) {
      LogService.error('Search failed', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  Future<int> updateReminder(Reminder reminder) async {
    try {
      if (reminder.id == null) {
        throw Exception('Reminder ID required for update');
      }
      if (!AppConstants.isValidReminderTitle(reminder.title)) {
        throw Exception(AppConstants.emptyTitle);
      }

      final db = await database;

      // Automatically update the updatedAt timestamp
      final reminderWithUpdatedTime = reminder.copyWith(
        updatedAt: DateTime.now(),
      );

      final rows = await db.update(
        AppConstants.remindersTable,
        reminderWithUpdatedTime.toMap(),
        where: 'id = ?',
        whereArgs: [reminder.id],
      );

      LogService.debug('Updated reminder', data: reminder.id);
      return rows;
    } catch (e, stackTrace) {
      LogService.error('Update reminder failed', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<int> toggleReminderStatus(int id) async {
    try {
      final db = await database;
      final reminder = await getReminderById(id);

      if (reminder == null) {
        throw Exception('Reminder not found');
      }

      final updatedReminder = reminder.copyWith(
        isDone: !reminder.isDone,
        updatedAt: DateTime.now(),
      );

      final rows = await db.update(
        AppConstants.remindersTable,
        updatedReminder.toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );

      LogService.debug('Toggled reminder status', data: {'id': id, 'isDone': updatedReminder.isDone});
      return rows;
    } catch (e, stackTrace) {
      LogService.error('Toggle reminder status failed', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<int> deleteReminder(int id) async {
    try {
      final db = await database;
      final rows = await db.delete(
        AppConstants.remindersTable,
        where: 'id = ?',
        whereArgs: [id],
      );

      LogService.debug('Deleted reminder', data: id);
      return rows;
    } catch (e, stackTrace) {
      LogService.error('Delete reminder failed', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<int> deleteCompletedReminders() async {
    try {
      final db = await database;
      final rows = await db.delete(
        AppConstants.remindersTable,
        where: 'isDone = 1',
      );

      LogService.debug('Deleted $rows completed reminders');
      return rows;
    } catch (e, stackTrace) {
      LogService.error('Delete completed reminders failed', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<int> deleteAllReminders() async {
    try {
      final db = await database;
      final rows = await db.delete(AppConstants.remindersTable);

      LogService.debug('Deleted all reminders');
      return rows;
    } catch (e, stackTrace) {
      LogService.error('Delete all failed', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<Map<String, int>> getStatistics() async {
    try {
      final db = await database;
      final now = DateTime.now().toIso8601String();

      // Optimized: Use a single query with aggregation
      final result = await db.rawQuery('''
        SELECT 
          COUNT(*) as total,
          SUM(CASE WHEN isDone = 1 THEN 1 ELSE 0 END) as completed,
          SUM(CASE WHEN isDone = 0 AND dateTime > ? THEN 1 ELSE 0 END) as pending,
          SUM(CASE WHEN isDone = 0 AND dateTime <= ? THEN 1 ELSE 0 END) as overdue
        FROM ${AppConstants.remindersTable}
      ''', [now, now]);

      if (result.isEmpty) {
        return {'total': 0, 'completed': 0, 'pending': 0, 'overdue': 0};
      }

      final stats = result.first;
      return {
        'total': (stats['total'] as int?) ?? 0,
        'completed': (stats['completed'] as int?) ?? 0,
        'pending': (stats['pending'] as int?) ?? 0,
        'overdue': (stats['overdue'] as int?) ?? 0,
      };
    } catch (e, stackTrace) {
      LogService.error('Get statistics failed', error: e, stackTrace: stackTrace);
      return {'total': 0, 'completed': 0, 'pending': 0, 'overdue': 0};
    }
  }

  Future<int> getReminderCount() async {
    try {
      final stats = await getStatistics();
      return stats['total'] ?? 0;
    } catch (e) {
      LogService.error('Get reminder count failed', error: e);
      return 0;
    }
  }

  Future<int> getCompletedCount() async {
    try {
      final stats = await getStatistics();
      return stats['completed'] ?? 0;
    } catch (e) {
      LogService.error('Get completed count failed', error: e);
      return 0;
    }
  }

  Future<int> getPendingCount() async {
    try {
      final stats = await getStatistics();
      return stats['pending'] ?? 0;
    } catch (e) {
      LogService.error('Get pending count failed', error: e);
      return 0;
    }
  }

  Future<int> getOverdueCount() async {
    try {
      final stats = await getStatistics();
      return stats['overdue'] ?? 0;
    } catch (e) {
      LogService.error('Get overdue count failed', error: e);
      return 0;
    }
  }

  Future<void> batchInsertReminders(List<Reminder> reminders) async {
    try {
      final db = await database;
      final batch = db.batch();

      for (final reminder in reminders) {
        if (!AppConstants.isValidReminderTitle(reminder.title)) {
          continue;
        }

        final now = DateTime.now();
        final reminderWithTimestamps = reminder.copyWith(
          createdAt: reminder.createdAt ?? now,
          updatedAt: now,
        );

        batch.insert(
          AppConstants.remindersTable,
          reminderWithTimestamps.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await batch.commit(noResult: true);
      LogService.debug('Batch inserted ${reminders.length} reminders');
    } catch (e, stackTrace) {
      LogService.error('Batch insert failed', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<void> close() async {
    try {
      final db = await database;
      await db.close();
      _database = null;
      _isInitialized = false;
      LogService.debug('Database closed');
    } catch (e, stackTrace) {
      LogService.error('Close database failed', error: e, stackTrace: stackTrace);
    }
  }

  Future<void> resetDatabase() async {
    try {
      await close();
      final databasesPath = await getDatabasesPath();
      final path = join(databasesPath, AppConstants.databaseName);
      await deleteDatabase(path);
      LogService.success('Database reset successfully');
    } catch (e, stackTrace) {
      LogService.error('Reset database failed', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }
}