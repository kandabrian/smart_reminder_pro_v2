import 'package:flutter/foundation.dart';

@immutable
class Reminder {
  final int? id;
  final String title;
  final String? description;
  final DateTime dateTime;
  final int priority;
  final bool isDone;
  final String? category;
  final int repeatType;
  final int repeatInterval;
  final double? latitude;
  final double? longitude;
  final String? locationName;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Reminder({
    this.id,
    required this.title,
    this.description,
    required this.dateTime,
    this.priority = 1,
    this.isDone = false,
    this.category,
    this.repeatType = 0,
    this.repeatInterval = 1,
    this.latitude,
    this.longitude,
    this.locationName,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'dateTime': dateTime.toIso8601String(),
      'priority': priority,
      'isDone': isDone ? 1 : 0,
      'category': category,
      'repeatType': repeatType,
      'repeatInterval': repeatInterval,
      'latitude': latitude,
      'longitude': longitude,
      'locationName': locationName,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
    };
  }

  static Reminder fromMap(Map<String, dynamic> map) {
    return Reminder(
      id: map['id'] as int?,
      title: map['title'] as String? ?? 'Untitled',
      description: map['description'] as String?,
      // ✅ Safe parsing of dateTime
      dateTime: map['dateTime'] != null
          ? DateTime.tryParse(map['dateTime'] as String) ?? DateTime.now()
          : DateTime.now(),
      priority: map['priority'] as int? ?? 1,
      isDone: (map['isDone'] as int?) == 1,
      category: map['category'] as String?,
      repeatType: map['repeatType'] as int? ?? 0,
      repeatInterval: map['repeatInterval'] as int? ?? 1,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      locationName: map['locationName'] as String?,
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'] as String)
          : null,
      updatedAt: map['updatedAt'] != null
          ? DateTime.tryParse(map['updatedAt'] as String)
          : null,
    );
  }

  Reminder copyWith({
    int? id,
    String? title,
    String? description,
    DateTime? dateTime,
    int? priority,
    bool? isDone,
    String? category,
    int? repeatType,
    int? repeatInterval,
    double? latitude,
    double? longitude,
    String? locationName,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Reminder(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dateTime: dateTime ?? this.dateTime,
      priority: priority ?? this.priority,
      isDone: isDone ?? this.isDone,
      category: category ?? this.category,
      repeatType: repeatType ?? this.repeatType,
      repeatInterval: repeatInterval ?? this.repeatInterval,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationName: locationName ?? this.locationName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Reminder &&
        other.id == id &&
        other.title == title &&
        other.description == description &&
        other.dateTime == dateTime &&
        other.priority == priority &&
        other.isDone == isDone &&
        other.category == category &&
        other.repeatType == repeatType &&
        other.repeatInterval == repeatInterval &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.locationName == locationName;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      title,
      description,
      dateTime,
      priority,
      isDone,
      category,
      repeatType,
      repeatInterval,
      latitude,
      longitude,
      locationName,
    );
  }

  @override
  String toString() {
    return 'Reminder(id: $id, title: $title, dateTime: $dateTime, isDone: $isDone, priority: $priority)';
  }
}

enum RepeatType {
  none(0),
  daily(1),
  weekly(2),
  monthly(3),
  yearly(4),
  custom(5);

  final int value;
  const RepeatType(this.value);

  static RepeatType fromValue(int value) {
    return RepeatType.values.firstWhere(
          (type) => type.value == value,
      orElse: () => RepeatType.none,
    );
  }
}
