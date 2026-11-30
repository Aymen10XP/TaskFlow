import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_strings.dart';
import '../models/task.dart';
import '../repositories/task_repository.dart';

class PlannerScreen extends StatelessWidget {
  const PlannerScreen({required this.user, super.key});
  final User user;

  @override
  Widget build(BuildContext context) => Navigator(
    onGenerateRoute: (settings) {
      if (settings.name == '/planner/day') {
        final date = settings.arguments;
        if (date is DateTime) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => _PlannerDayScreen(user: user, date: date),
          );
        }
      }
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => _PlannerListScreen(user: user),
      );
    },
  );
}

class _PlannerListScreen extends StatelessWidget {
  const _PlannerListScreen({required this.user});
  final User user;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr('planner'))),
    body: StreamBuilder<List<Task>>(
      stream: TaskRepository(userId: user.uid).watchTasks(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text(context.tr('errorGeneric')));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final tasks = snapshot.data!.where((task) => task.dueAt != null).toList()
          ..sort((a, b) => a.dueAt!.compareTo(b.dueAt!));
        if (tasks.isEmpty) return Center(child: Text(context.tr('noPlannedTasks')));
        final days = <DateTime>{for (final task in tasks) DateUtils.dateOnly(task.dueAt!)}.toList()..sort();
        return ListView.builder(
          itemCount: days.length,
          itemBuilder: (context, index) {
            final date = days[index];
            final dayTasks = tasks.where((task) => DateUtils.isSameDay(task.dueAt, date)).length;
            return ListTile(
              leading: const Icon(Icons.event_note_outlined),
              title: Text(DateFormat.yMMMMEEEEd(Localizations.localeOf(context).toString()).format(date)),
              subtitle: Text(context.tr('plannedTaskCount', {'count': '$dayTasks'})),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).pushNamed('/planner/day', arguments: date),
            );
          },
        );
      },
    ),
  );
}

class _PlannerDayScreen extends StatelessWidget {
  const _PlannerDayScreen({required this.user, required this.date});
  final User user;
  final DateTime date;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(date))),
    body: StreamBuilder<List<Task>>(
      stream: TaskRepository(userId: user.uid).watchTasks(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text(context.tr('errorGeneric')));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final tasks = snapshot.data!.where((task) => DateUtils.isSameDay(task.dueAt, date)).toList();
        if (tasks.isEmpty) return Center(child: Text(context.tr('noPlannedTasks')));
        return ListView.builder(
          itemCount: tasks.length,
          itemBuilder: (context, index) {
            final task = tasks[index];
            return ListTile(
              leading: Icon(task.status == TaskStatus.done ? Icons.check_circle : Icons.task_alt),
              title: Text(task.title),
              subtitle: Text(task.description),
            );
          },
        );
      },
    ),
  );
}
