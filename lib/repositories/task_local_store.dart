import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../models/task.dart';

enum PendingTaskOperation { upsert, delete }

class PendingTaskChange {
  const PendingTaskChange({required this.task, required this.operation});

  final Task task;
  final PendingTaskOperation operation;
}

abstract interface class TaskLocalStore {
  static final TaskLocalStore instance = _createDefaultStore();

  Stream<List<Task>> watchTasks(String userId);
  Future<List<Task>> readTasks(String userId);
  Future<Task?> readTask(String userId, String taskId);
  Future<void> upsert(
    String userId,
    Task task, {
    PendingTaskOperation? pendingOperation,
  });
  Future<void> markDeleted(String userId, Task task);
  Future<void> remove(String userId, String taskId);
  Future<void> clearPending(String userId, String taskId);
  Future<List<PendingTaskChange>> pendingChanges(String userId);
  Future<void> mergeFromRemote(String userId, List<Task> tasks);
  Future<void> replaceFromRemote(String userId, List<Task> tasks);
  Future<void> close();
}

TaskLocalStore _createDefaultStore() {
  if (kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS &&
          defaultTargetPlatform != TargetPlatform.macOS)) {
    return MemoryTaskLocalStore();
  }
  return SqliteTaskLocalStore();
}

class SqliteTaskLocalStore implements TaskLocalStore {
  SqliteTaskLocalStore({DatabaseFactory? factory, this.databasePath})
    : _factory = factory ?? databaseFactory;

  final DatabaseFactory _factory;
  final String? databasePath;
  final Map<String, StreamController<void>> _changes = {};
  Database? _database;

  Future<Database> get _db async {
    final existing = _database;
    if (existing != null) return existing;
    final resolvedPath =
        databasePath ?? path.join(await getDatabasesPath(), 'taskflow.db');
    return _database = await _factory.openDatabase(
      resolvedPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE tasks (
              user_id TEXT NOT NULL,
              id TEXT NOT NULL,
              title TEXT NOT NULL,
              description TEXT NOT NULL,
              status TEXT NOT NULL,
              priority TEXT NOT NULL,
              created_at INTEGER NOT NULL,
              due_at INTEGER,
              category_id TEXT,
              reminder_at INTEGER,
              pending_operation TEXT,
              PRIMARY KEY (user_id, id)
            )
          ''');
          await db.execute(
            'CREATE INDEX task_user_created_at '
            'ON tasks(user_id, created_at DESC)',
          );
        },
      ),
    );
  }

  StreamController<void> _controller(String userId) =>
      _changes.putIfAbsent(userId, () => StreamController<void>.broadcast());

  void _notify(String userId) => _controller(userId).add(null);

  @override
  Stream<List<Task>> watchTasks(String userId) {
    late StreamController<List<Task>> output;
    StreamSubscription<void>? subscription;

    Future<void> emitTasks() async {
      try {
        final tasks = await readTasks(userId);
        if (!output.isClosed) output.add(tasks);
      } catch (error, stackTrace) {
        if (!output.isClosed) output.addError(error, stackTrace);
      }
    }

    output = StreamController<List<Task>>(
      onListen: () {
        subscription = _controller(userId).stream
            .listen((_) => unawaited(emitTasks()));
        unawaited(emitTasks());
      },
      onCancel: () => subscription?.cancel(),
    );
    return output.stream;
  }

  @override
  Future<List<Task>> readTasks(String userId) async {
    final rows = await (await _db).query(
      'tasks',
      where:
          'user_id = ? AND '
          '(pending_operation IS NULL OR pending_operation != ?)',
      whereArgs: [userId, PendingTaskOperation.delete.name],
      orderBy: 'created_at DESC',
    );
    return rows.map(_taskFromRow).toList(growable: false);
  }

  @override
  Future<Task?> readTask(String userId, String taskId) async {
    final rows = await (await _db).query(
      'tasks',
      where:
          'user_id = ? AND id = ? AND '
          '(pending_operation IS NULL OR pending_operation != ?)',
      whereArgs: [userId, taskId, PendingTaskOperation.delete.name],
      limit: 1,
    );
    return rows.isEmpty ? null : _taskFromRow(rows.single);
  }

  @override
  Future<void> upsert(
    String userId,
    Task task, {
    PendingTaskOperation? pendingOperation,
  }) async {
    await (await _db).insert(
      'tasks',
      _rowFromTask(userId, task, pendingOperation),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _notify(userId);
  }

  @override
  Future<void> markDeleted(String userId, Task task) =>
      upsert(userId, task, pendingOperation: PendingTaskOperation.delete);

  @override
  Future<void> remove(String userId, String taskId) async {
    await (await _db).delete(
      'tasks',
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, taskId],
    );
    _notify(userId);
  }

  @override
  Future<void> clearPending(String userId, String taskId) async {
    await (await _db).update(
      'tasks',
      {'pending_operation': null},
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, taskId],
    );
    _notify(userId);
  }

  @override
  Future<List<PendingTaskChange>> pendingChanges(String userId) async {
    final rows = await (await _db).query(
      'tasks',
      where: 'user_id = ? AND pending_operation IS NOT NULL',
      whereArgs: [userId],
      orderBy: 'created_at',
    );
    return rows
        .map(
          (row) => PendingTaskChange(
            task: _taskFromRow(row),
            operation: PendingTaskOperation.values.byName(
              row['pending_operation']! as String,
            ),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> mergeFromRemote(String userId, List<Task> tasks) async {
    final db = await _db;
    await db.transaction((transaction) async {
      final pendingRows = await transaction.query(
        'tasks',
        columns: ['id'],
        where: 'user_id = ? AND pending_operation IS NOT NULL',
        whereArgs: [userId],
      );
      final pendingIds = pendingRows.map((row) => row['id']! as String).toSet();
      for (final task in tasks) {
        if (pendingIds.contains(task.id)) continue;
        await transaction.insert(
          'tasks',
          _rowFromTask(userId, task, null),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
    _notify(userId);
  }

  @override
  Future<void> replaceFromRemote(String userId, List<Task> tasks) async {
    final db = await _db;
    await db.transaction((transaction) async {
      final pendingRows = await transaction.query(
        'tasks',
        columns: ['id'],
        where: 'user_id = ? AND pending_operation IS NOT NULL',
        whereArgs: [userId],
      );
      final pendingIds = pendingRows.map((row) => row['id']! as String).toSet();
      await transaction.delete(
        'tasks',
        where: 'user_id = ? AND pending_operation IS NULL',
        whereArgs: [userId],
      );
      for (final task in tasks) {
        if (pendingIds.contains(task.id)) continue;
        await transaction.insert(
          'tasks',
          _rowFromTask(userId, task, null),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
    _notify(userId);
  }

  @override
  Future<void> close() async {
    await _database?.close();
    _database = null;
    for (final controller in _changes.values) {
      await controller.close();
    }
    _changes.clear();
  }
}

class MemoryTaskLocalStore implements TaskLocalStore {
  final Map<String, Map<String, _MemoryTaskEntry>> _users = {};
  final Map<String, StreamController<void>> _changes = {};

  StreamController<void> _controller(String userId) =>
      _changes.putIfAbsent(userId, () => StreamController<void>.broadcast());

  Map<String, _MemoryTaskEntry> _entries(String userId) =>
      _users.putIfAbsent(userId, () => {});

  void _notify(String userId) => _controller(userId).add(null);

  @override
  Stream<List<Task>> watchTasks(String userId) {
    late StreamController<List<Task>> output;
    StreamSubscription<void>? subscription;

    Future<void> emitTasks() async {
      try {
        final tasks = await readTasks(userId);
        if (!output.isClosed) output.add(tasks);
      } catch (error, stackTrace) {
        if (!output.isClosed) output.addError(error, stackTrace);
      }
    }

    output = StreamController<List<Task>>(
      onListen: () {
        subscription = _controller(userId).stream
            .listen((_) => unawaited(emitTasks()));
        unawaited(emitTasks());
      },
      onCancel: () => subscription?.cancel(),
    );
    return output.stream;
  }

  @override
  Future<List<Task>> readTasks(String userId) async {
    final tasks =
        _entries(userId).values
            .where((entry) => entry.operation != PendingTaskOperation.delete)
            .map((entry) => entry.task)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return tasks;
  }

  @override
  Future<Task?> readTask(String userId, String taskId) async {
    final entry = _entries(userId)[taskId];
    return entry?.operation == PendingTaskOperation.delete ? null : entry?.task;
  }

  @override
  Future<void> upsert(
    String userId,
    Task task, {
    PendingTaskOperation? pendingOperation,
  }) async {
    _entries(userId)[task.id] = _MemoryTaskEntry(task, pendingOperation);
    _notify(userId);
  }

  @override
  Future<void> markDeleted(String userId, Task task) =>
      upsert(userId, task, pendingOperation: PendingTaskOperation.delete);

  @override
  Future<void> remove(String userId, String taskId) async {
    _entries(userId).remove(taskId);
    _notify(userId);
  }

  @override
  Future<void> clearPending(String userId, String taskId) async {
    final entry = _entries(userId)[taskId];
    if (entry != null) {
      _entries(userId)[taskId] = _MemoryTaskEntry(entry.task, null);
      _notify(userId);
    }
  }

  @override
  Future<List<PendingTaskChange>> pendingChanges(String userId) async =>
      _entries(userId).values
          .where((entry) => entry.operation != null)
          .map(
            (entry) => PendingTaskChange(
              task: entry.task,
              operation: entry.operation!,
            ),
          )
          .toList(growable: false);

  @override
  Future<void> mergeFromRemote(String userId, List<Task> tasks) async {
    final entries = _entries(userId);
    for (final task in tasks) {
      if (entries[task.id]?.operation != null) continue;
      entries[task.id] = _MemoryTaskEntry(task, null);
    }
    _notify(userId);
  }

  @override
  Future<void> replaceFromRemote(String userId, List<Task> tasks) async {
    final entries = _entries(userId);
    entries.removeWhere((_, entry) => entry.operation == null);
    for (final task in tasks) {
      if (entries[task.id]?.operation != null) continue;
      entries[task.id] = _MemoryTaskEntry(task, null);
    }
    _notify(userId);
  }

  @override
  Future<void> close() async {
    for (final controller in _changes.values) {
      await controller.close();
    }
    _changes.clear();
    _users.clear();
  }
}

class _MemoryTaskEntry {
  const _MemoryTaskEntry(this.task, this.operation);

  final Task task;
  final PendingTaskOperation? operation;
}

Map<String, Object?> _rowFromTask(
  String userId,
  Task task,
  PendingTaskOperation? operation,
) => {
  'user_id': userId,
  'id': task.id,
  'title': task.title,
  'description': task.description,
  'status': task.status.name,
  'priority': task.priority.name,
  'created_at': task.createdAt.millisecondsSinceEpoch,
  'due_at': task.dueAt?.millisecondsSinceEpoch,
  'category_id': task.categoryId,
  'reminder_at': task.reminderAt?.millisecondsSinceEpoch,
  'pending_operation': operation?.name,
};

Task _taskFromRow(Map<String, Object?> row) => Task(
  id: row['id']! as String,
  title: row['title']! as String,
  description: row['description']! as String,
  status: TaskStatus.values.byName(row['status']! as String),
  priority: TaskPriority.values.byName(row['priority']! as String),
  createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at']! as int),
  dueAt: _dateFromMilliseconds(row['due_at']),
  categoryId: row['category_id'] as String?,
  reminderAt: _dateFromMilliseconds(row['reminder_at']),
);

DateTime? _dateFromMilliseconds(Object? value) =>
    value == null ? null : DateTime.fromMillisecondsSinceEpoch(value as int);
