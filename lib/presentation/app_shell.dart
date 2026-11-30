import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/auth_service.dart';
import 'categories_screen.dart';
import 'dashboard_screen.dart';
import 'settings_screen.dart';
import 'task_details_screen.dart';
import 'tasks_screen.dart';
import 'advice_screen.dart';
import 'insights_screen.dart';
import 'planner_screen.dart';
import 'profile_screen.dart';
import '../services/reminder_service.dart';
import '../services/push_notification_service.dart';

class AppShell extends StatefulWidget {
  const AppShell({required this.user, super.key});

  final User user;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _registerReminderTapHandler();
    PushNotificationService.instance
        .initializeForUser(widget.user.uid)
        .catchError((_) {});
  }

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.uid != widget.user.uid) _registerReminderTapHandler();
    if (oldWidget.user.uid != widget.user.uid) {
      PushNotificationService.instance
          .initializeForUser(widget.user.uid)
          .catchError((_) {});
    }
  }

  void _registerReminderTapHandler() {
    void openTask(String userId, String taskId) {
      if (!mounted || userId != widget.user.uid) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || userId != widget.user.uid) return;
        Navigator.of(context).pushNamed(
          TaskDetailsScreen.routeName,
          arguments: TaskDetailsArguments(userId: userId, taskId: taskId),
        );
      });
    }

    ReminderService.instance.setOnReminderTap(openTask);
    PushNotificationService.instance.setTapHandler(openTask);
  }

  @override
  void dispose() {
    ReminderService.instance.clearOnReminderTap();
    PushNotificationService.instance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(user: widget.user),
      TasksScreen(user: widget.user),
      SettingsScreen(user: widget.user),
    ];
    final titles = ['dashboard', 'tasks', 'settings'];

    return Scaffold(
      appBar: AppBar(title: Text(context.tr(titles[_index]))),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              UserAccountsDrawerHeader(
                accountName: Text(
                  widget.user.displayName ?? context.tr('account'),
                ),
                accountEmail: Text(widget.user.email ?? ''),
                currentAccountPicture: CircleAvatar(
                  backgroundImage: widget.user.photoURL == null
                      ? null
                      : NetworkImage(widget.user.photoURL!),
                  child: widget.user.photoURL == null
                      ? const Icon(Icons.person_outline)
                      : null,
                ),
              ),
              for (var i = 0; i < titles.length; i++)
                ListTile(
                  selected: _index == i,
                  leading: Icon(
                    [
                      Icons.dashboard_outlined,
                      Icons.task_alt,
                      Icons.settings_outlined,
                    ][i],
                  ),
                  title: Text(context.tr(titles[i])),
                  onTap: () {
                    setState(() => _index = i);
                    Navigator.pop(context);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.category_outlined),
                title: Text(context.tr('categories')),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => CategoriesScreen(user: widget.user),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(context.tr('profile')),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute<void>(
                    builder: (_) => ProfileScreen(user: widget.user),
                  ));
                },
              ),
              ListTile(
                leading: const Icon(Icons.calendar_month_outlined),
                title: Text(context.tr('planner')),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute<void>(
                    builder: (_) => PlannerScreen(user: widget.user),
                  ));
                },
              ),
              ListTile(
                leading: const Icon(Icons.insights_outlined),
                title: Text(context.tr('insights')),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute<void>(
                    builder: (_) => InsightsScreen(user: widget.user),
                  ));
                },
              ),
              ListTile(
                leading: const Icon(Icons.lightbulb_outline),
                title: Text(context.tr('productivityTips')),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute<void>(
                    builder: (_) => const AdviceScreen(),
                  ));
                },
              ),
              const Spacer(),
              ListTile(
                leading: const Icon(Icons.logout),
                title: Text(context.tr('signOut')),
                onTap: AuthService.instance.signOut,
              ),
            ],
          ),
        ),
      ),
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (value) => setState(() => _index = value),
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.dashboard_outlined),
            activeIcon: const Icon(Icons.dashboard),
            label: context.tr('dashboard'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.task_alt_outlined),
            activeIcon: const Icon(Icons.task_alt),
            label: context.tr('tasks'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.settings_outlined),
            activeIcon: const Icon(Icons.settings),
            label: context.tr('settings'),
          ),
        ],
      ),
    );
  }
}
