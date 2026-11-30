import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/task.dart';
import '../repositories/task_repository.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({required this.user, super.key});
  final User user;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr('insights'))),
    body: StreamBuilder<List<Task>>(
      stream: TaskRepository(userId: user.uid).watchTasks(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text(context.tr('errorGeneric')));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final tasks = snapshot.data!;
        final completed = tasks.where((t) => t.status == TaskStatus.done).length;
        final highPriority = tasks.where((t) => t.priority == TaskPriority.high && t.status != TaskStatus.done).length;
        final rate = tasks.isEmpty ? 0.0 : completed / tasks.length;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(context.tr('insightsIntro'), style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 20),
            _InsightCard(label: context.tr('completionRate'), value: '${(rate * 100).round()}%', icon: Icons.pie_chart_outline),
            _InsightCard(label: context.tr('openTasks'), value: '${tasks.length - completed}', icon: Icons.pending_actions),
            _InsightCard(label: context.tr('highPriorityOpen'), value: '$highPriority', icon: Icons.priority_high),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: rate, minHeight: 10),
          ],
        );
      },
    ),
  );
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(leading: Icon(icon), title: Text(label), trailing: Text(value, style: Theme.of(context).textTheme.titleLarge)),
  );
}
