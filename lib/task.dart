import 'package:cloud_firestore/cloud_firestore.dart';

class Task {
  const Task({
    required this.id,
    required this.title,
    required this.completed,
    required this.createdAt,
  });

  factory Task.fromMap(String id, Map<String, dynamic> data) {
    final createdAt = data['createdAt'];
    // Safe defaults stop one malformed document from breaking the whole list.
    return Task(
      id: id,
      title: (data['title'] as String? ?? '').trim(),
      completed: data['completed'] == true,
      createdAt: createdAt is Timestamp
          ? createdAt.toDate()
          : DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  final String id;
  final String title;
  final bool completed;
  final DateTime createdAt;
}
