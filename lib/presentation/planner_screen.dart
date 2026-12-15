import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_strings.dart';
import '../models/task.dart';
import '../repositories/task_repository.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({required this.user, this.repository, super.key});
  final User user;
  final TaskRepository? repository;

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final _repository =
      widget.repository ?? TaskRepository(userId: widget.user.uid);

  @override
  Widget build(BuildContext context) => NavigatorPopHandler<void>(
    onPopWithResult: (_) => _navigatorKey.currentState!.pop(),
    child: Navigator(
      key: _navigatorKey,
      onGenerateRoute: (settings) {
        if (settings.name == '/planner/day') {
          final date = settings.arguments;
          if (date is DateTime) {
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) =>
                  _PlannerDayScreen(repository: _repository, date: date),
            );
          }
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => _PlannerListScreen(repository: _repository),
        );
      },
    ),
  );
}

class _PlannerListScreen extends StatelessWidget {
  const _PlannerListScreen({required this.repository});
  final TaskRepository repository;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.tr('planner')),
      leading: BackButton(
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ),
    body: StreamBuilder<List<Task>>(
      stream: repository.watchTasks(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(context.tr('errorGeneric')));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final tasks =
            snapshot.data!.where((task) => task.dueAt != null).toList()
              ..sort((a, b) => a.dueAt!.compareTo(b.dueAt!));
        if (tasks.isEmpty) {
          return Center(child: Text(context.tr('noPlannedTasks')));
        }
        final days = <DateTime>{
          for (final task in tasks) DateUtils.dateOnly(task.dueAt!),
        }.toList()..sort();
        return ListView.builder(
          itemCount: days.length,
          itemBuilder: (context, index) {
            final date = days[index];
            final dayTasks = tasks
                .where((task) => DateUtils.isSameDay(task.dueAt, date))
                .length;
            return ListTile(
              leading: const Icon(Icons.event_note_outlined),
              title: Text(
                DateFormat.yMMMMEEEEd(
                  Localizations.localeOf(context).toString(),
                ).format(date),
              ),
              subtitle: Text(
                context.tr('plannedTaskCount', {'count': '$dayTasks'}),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () =>
                  Navigator.of(context)
                      .pushNamed('/planner/day', arguments: date),
            );
          },
        );
      },
    ),
  );
}

class _PlannerDayScreen extends StatelessWidget {
  const _PlannerDayScreen({required this.repository, required this.date});
  final TaskRepository repository;
  final DateTime date;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        DateFormat.yMMMd(Localizations.localeOf(context).toString())
            .format(date),
      ),
    ),
    body: StreamBuilder<List<Task>>(
      stream: repository.watchTasks(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(context.tr('errorGeneric')));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final tasks = snapshot.data!
            .where((task) => DateUtils.isSameDay(task.dueAt, date))
            .toList();
        if (tasks.isEmpty) {
          return Center(child: Text(context.tr('noPlannedTasks')));
        }
        return ListView.builder(
          itemCount: tasks.length,
          itemBuilder: (context, index) {
            final task = tasks[index];
            return ListTile(
              leading: Icon(
                task.status == TaskStatus.done
                    ? Icons.check_circle
                    : Icons.task_alt,
              ),
              title: Text(task.title),
              subtitle: Text(task.description),
            );
          },
        );
      },
    ),
  );
}
