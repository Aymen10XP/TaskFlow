import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:taskflow/models/task.dart';
import 'package:taskflow/repositories/task_local_store.dart';

void main() {
  sqfliteFfiInit();

  late SqliteTaskLocalStore store;

  setUp(() {
    store = SqliteTaskLocalStore(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
  });

  tearDown(() => store.close());

  test('SQLite stores tasks per user and returns newest first', () async {
    await store.upsert('alice', _task('old', DateTime(2026, 1, 1)));
    await store.upsert('alice', _task('new', DateTime(2026, 2, 1)));
    await store.upsert('bob', _task('bob-task', DateTime(2026, 3, 1)));

    expect((await store.readTasks('alice')).map((task) => task.id), [
      'new',
      'old',
    ]);
    expect((await store.readTasks('bob')).map((task) => task.id), ['bob-task']);
  });

  test('pending offline upserts survive a remote cache refresh', () async {
    final offline = _task('offline', DateTime(2026, 4, 1));
    await store.upsert(
      'alice',
      offline,
      pendingOperation: PendingTaskOperation.upsert,
    );
    await store.upsert('alice', _task('stale', DateTime(2026, 1, 1)));

    await store.replaceFromRemote('alice', [
      _task('cloud', DateTime(2026, 3, 1)),
    ]);

    expect((await store.readTasks('alice')).map((task) => task.id), [
      'offline',
      'cloud',
    ]);
    final pending = await store.pendingChanges('alice');
    expect(pending, hasLength(1));
    expect(pending.single.task.id, 'offline');
    expect(pending.single.operation, PendingTaskOperation.upsert);
  });

  test('cache-only cloud snapshots do not erase local SQLite rows', () async {
    await store.upsert('alice', _task('local', DateTime(2026, 4, 1)));

    await store.mergeFromRemote('alice', [
      _task('firestore-cache', DateTime(2026, 3, 1)),
    ]);

    expect((await store.readTasks('alice')).map((task) => task.id), [
      'local',
      'firestore-cache',
    ]);
  });

  test('offline deletions are hidden and remain queued', () async {
    final task = _task('delete-me', DateTime(2026, 5, 1));
    await store.upsert('alice', task);
    await store.markDeleted('alice', task);

    expect(await store.readTask('alice', task.id), isNull);
    expect(await store.readTasks('alice'), isEmpty);
    final pending = await store.pendingChanges('alice');
    expect(pending.single.operation, PendingTaskOperation.delete);
  });

  test('clearing a synchronized operation keeps its cached task', () async {
    final task = _task('queued', DateTime(2026, 6, 1));
    await store.upsert(
      'alice',
      task,
      pendingOperation: PendingTaskOperation.upsert,
    );

    await store.clearPending('alice', task.id);

    expect(await store.pendingChanges('alice'), isEmpty);
    expect((await store.readTask('alice', task.id))?.title, task.title);
  });
}

Task _task(String id, DateTime createdAt) => Task(
  id: id,
  title: 'Task $id',
  description: 'Cached locally',
  status: TaskStatus.todo,
  priority: TaskPriority.normal,
  createdAt: createdAt,
);
