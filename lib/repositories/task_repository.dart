import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/task.dart';
import 'task_local_store.dart';

class TaskRepository {
  TaskRepository({
    required this.userId,
    FirebaseFirestore? firestore,
    TaskLocalStore? localStore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _localStore = localStore ?? TaskLocalStore.instance;

  final String userId;
  final FirebaseFirestore _firestore;
  final TaskLocalStore _localStore;
  bool _synchronizing = false;

  CollectionReference<Map<String, dynamic>> get _tasks =>
      _firestore.collection('users').doc(userId).collection('tasks');

  Stream<List<Task>> watchTasks() {
    late StreamController<List<Task>> controller;
    StreamSubscription<List<Task>>? localSubscription;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? remoteSubscription;

    controller = StreamController<List<Task>>(
      onListen: () {
        localSubscription = _localStore
            .watchTasks(userId)
            .listen(controller.add, onError: controller.addError);
        remoteSubscription = _tasks
            .orderBy('createdAt', descending: true)
            .snapshots()
            .listen(
              (snapshot) async {
                final remoteTasks = snapshot.docs
                    .map(Task.fromDocument)
                    .toList();
                if (snapshot.metadata.isFromCache) {
                  await _localStore.mergeFromRemote(userId, remoteTasks);
                } else {
                  await _localStore.replaceFromRemote(userId, remoteTasks);
                }
                await synchronize();
              },
              // The SQLite stream remains available while Firestore is offline.
              onError: (_) {},
            );
      },
      onCancel: () async {
        await localSubscription?.cancel();
        await remoteSubscription?.cancel();
      },
    );
    return controller.stream;
  }

  Stream<Task?> watchTask(String taskId) => watchTasks().map((tasks) {
    for (final task in tasks) {
      if (task.id == taskId) return task;
    }
    return null;
  }).distinct();

  Future<String> createTask({
    required String title,
    required String description,
    required TaskStatus status,
    required TaskPriority priority,
    DateTime? dueAt,
    String? categoryId,
    DateTime? reminderAt,
  }) async {
    final reference = _tasks.doc();
    final task = Task(
      id: reference.id,
      title: title.trim(),
      description: description.trim(),
      status: status,
      priority: priority,
      createdAt: DateTime.now(),
      dueAt: dueAt,
      categoryId: categoryId,
      reminderAt: reminderAt,
    );
    await _localStore.upsert(
      userId,
      task,
      pendingOperation: PendingTaskOperation.upsert,
    );
    await _tryPushUpsert(task);
    return reference.id;
  }

  Future<void> updateTask({
    required Task task,
    required String title,
    required String description,
    required TaskStatus status,
    required TaskPriority priority,
    DateTime? dueAt,
    String? categoryId,
    DateTime? reminderAt,
  }) async {
    final updated = task.copyWith(
      title: title.trim(),
      description: description.trim(),
      status: status,
      priority: priority,
      dueAt: dueAt,
      categoryId: categoryId,
      reminderAt: reminderAt,
      clearDueAt: dueAt == null,
      clearCategoryId: categoryId == null,
      clearReminderAt: reminderAt == null,
    );
    await _localStore.upsert(
      userId,
      updated,
      pendingOperation: PendingTaskOperation.upsert,
    );
    await _tryPushUpsert(updated);
  }

  Future<void> setStatus(Task task, TaskStatus status) async {
    final updated = task.copyWith(status: status);
    await _localStore.upsert(
      userId,
      updated,
      pendingOperation: PendingTaskOperation.upsert,
    );
    await _tryPushUpsert(updated);
  }

  Future<void> deleteTask(String taskId) async {
    final cached = await _localStore.readTask(userId, taskId);
    final tombstone =
        cached ??
        Task(
          id: taskId,
          title: '',
          description: '',
          status: TaskStatus.todo,
          priority: TaskPriority.normal,
          createdAt: DateTime.now(),
        );
    await _localStore.markDeleted(userId, tombstone);
    try {
      await _tasks.doc(taskId).delete();
      await _localStore.remove(userId, taskId);
    } on FirebaseException {
      // The deletion remains queued in SQLite for the next synchronization.
    }
  }

  Future<void> synchronize() async {
    if (_synchronizing) return;
    _synchronizing = true;
    try {
      for (final change in await _localStore.pendingChanges(userId)) {
        try {
          switch (change.operation) {
            case PendingTaskOperation.upsert:
              await _tasks
                  .doc(change.task.id)
                  .set(_firestoreData(change.task), SetOptions(merge: true));
              await _localStore.clearPending(userId, change.task.id);
              break;
            case PendingTaskOperation.delete:
              await _tasks.doc(change.task.id).delete();
              await _localStore.remove(userId, change.task.id);
              break;
          }
        } on FirebaseException {
          // Stop in order and retry when Firestore emits after reconnection.
          break;
        }
      }
    } finally {
      _synchronizing = false;
    }
  }

  Future<void> _tryPushUpsert(Task task) async {
    try {
      await _tasks
          .doc(task.id)
          .set(_firestoreData(task), SetOptions(merge: true));
      await _localStore.clearPending(userId, task.id);
    } on FirebaseException {
      // The upsert remains queued in SQLite for the next synchronization.
    }
  }
}

Map<String, Object?> _firestoreData(Task task) => {
  'title': task.title,
  'description': task.description,
  'status': task.status.name,
  'priority': task.priority.name,
  'dueAt': task.dueAt == null ? null : Timestamp.fromDate(task.dueAt!),
  'categoryId': task.categoryId,
  'reminderAt': task.reminderAt == null
      ? null
      : Timestamp.fromDate(task.reminderAt!),
  'createdAt': Timestamp.fromDate(task.createdAt),
  'updatedAt': FieldValue.serverTimestamp(),
  'completedAt': task.status == TaskStatus.done
      ? FieldValue.serverTimestamp()
      : null,
};
