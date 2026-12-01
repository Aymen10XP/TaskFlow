import 'package:cloud_firestore/cloud_firestore.dart';

enum TaskStatus { todo, inProgress, done }

enum TaskPriority { low, normal, high }

class Task {
  const Task({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    required this.createdAt,
    this.dueAt,
    this.categoryId,
    this.reminderAt,
  });

  final String id;
  final String title;
  final String description;
  final TaskStatus status;
  final TaskPriority priority;
  final DateTime createdAt;
  final DateTime? dueAt;
  final String? categoryId;
  final DateTime? reminderAt;

  Task copyWith({
    String? id,
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    DateTime? createdAt,
    DateTime? dueAt,
    String? categoryId,
    DateTime? reminderAt,
    bool clearDueAt = false,
    bool clearCategoryId = false,
    bool clearReminderAt = false,
  }) => Task(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    status: status ?? this.status,
    priority: priority ?? this.priority,
    createdAt: createdAt ?? this.createdAt,
    dueAt: clearDueAt ? null : dueAt ?? this.dueAt,
    categoryId: clearCategoryId ? null : categoryId ?? this.categoryId,
    reminderAt: clearReminderAt ? null : reminderAt ?? this.reminderAt,
  );

  factory Task.fromDocument(DocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data()!;
    return Task(
      id: document.id,
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      status: TaskStatus.values.firstWhere(
        (value) => value.name == data['status'],
        orElse: () => TaskStatus.todo,
      ),
      priority: TaskPriority.values.firstWhere(
        (value) => value.name == data['priority'],
        orElse: () => TaskPriority.normal,
      ),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      dueAt: (data['dueAt'] as Timestamp?)?.toDate(),
      categoryId: data['categoryId'] as String?,
      reminderAt: (data['reminderAt'] as Timestamp?)?.toDate(),
    );
  }
}
