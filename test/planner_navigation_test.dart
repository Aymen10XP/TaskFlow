import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/l10n/app_strings.dart';
import 'package:taskflow/models/task.dart';
import 'package:taskflow/presentation/planner_screen.dart';
import 'package:taskflow/repositories/task_repository.dart';

class _User extends Fake implements User {}

class _Repository extends Fake implements TaskRepository {
  @override
  Stream<List<Task>> watchTasks() => Stream.value([
    Task(
      id: '1',
      title: 'Present TaskFlow',
      description: 'Professor demo',
      status: TaskStatus.todo,
      priority: TaskPriority.high,
      createdAt: DateTime(2026, 12, 15),
      dueAt: DateTime(2026, 12, 16, 10),
    ),
    Task(
      id: '2',
      title: 'Another day',
      description: '',
      status: TaskStatus.todo,
      priority: TaskPriority.normal,
      createdAt: DateTime(2026, 12, 15),
      dueAt: DateTime(2026, 12, 17, 10),
    ),
  ]);
}

void main() {
  testWidgets(
    'planner passes the date and system back pops the inner route first',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [AppStringsDelegate()],
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        PlannerScreen(user: _User(), repository: _Repository()),
                  ),
                ),
                child: const Text('Open planner'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open planner'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.event_note_outlined), findsNWidgets(2));
      await tester.tap(find.byIcon(Icons.event_note_outlined).first);
      await tester.pumpAndSettle();
      expect(find.text('Present TaskFlow'), findsOneWidget);
      expect(find.text('Another day'), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.event_note_outlined), findsNWidgets(2));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Open planner'), findsOneWidget);

      await tester.tap(find.text('Open planner'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Open planner'), findsOneWidget);
    },
  );
}
