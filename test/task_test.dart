import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todolist/task.dart';

void main() {
  test('Task.fromMap reads stored fields', () {
    final task = Task.fromMap('abc', {
      'title': '  Buy groceries  ',
      'completed': true,
      'createdAt': Timestamp.fromDate(DateTime(2026, 12, 4)),
    });

    expect(task.id, 'abc');
    expect(task.title, 'Buy groceries');
    expect(task.completed, isTrue);
    expect(task.createdAt, DateTime(2026, 12, 4));
  });

  test('Task.fromMap tolerates missing fields', () {
    final task = Task.fromMap('abc', const {});

    expect(task.title, isEmpty);
    expect(task.completed, isFalse);
    expect(task.createdAt, DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));
  });
}
