import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'l10n/app_strings.dart';
import 'presentation/auth_gate.dart';
import 'presentation/auth_screen.dart';
import 'presentation/task_details_screen.dart';
import 'providers/app_preferences.dart';
import 'services/reminder_service.dart';
import 'services/push_notification_service.dart';
import 'services/ad_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait([
    initializeDateFormatting('en'),
    initializeDateFormatting('fr'),
    initializeDateFormatting('ar'),
  ]);
  if (kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    if (!kIsWeb) {
      FirebaseMessaging.onBackgroundMessage(
        firebaseMessagingBackgroundHandler,
      );
    }
  }
  await ReminderService.instance.initialize();
  await AdService.instance.initialize();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppPreferences()..load(),
      child: const TaskFlowApp(),
    ),
  );
}

class TaskFlowApp extends StatelessWidget {
  const TaskFlowApp({super.key});

  @override
  Widget build(BuildContext context) => Consumer<AppPreferences>(
    builder: (context, preferences, _) => MaterialApp(
      title: 'TaskFlow',
      debugShowCheckedModeBanner: false,
      locale: preferences.locale,
      supportedLocales: AppStrings.supportedLocales,
      localizationsDelegates: const [
        AppStringsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: preferences.themeMode,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF536DFE)),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8C9EFF),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      routes: {'/forgot-password': (_) => const ForgotPasswordScreen()},
      onGenerateRoute: (settings) {
        if (settings.name == TaskDetailsScreen.routeName) {
          final arguments = settings.arguments;
          if (arguments is TaskDetailsArguments) {
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => TaskDetailsScreen(arguments: arguments),
            );
          }
        }
        return null;
      },
      home: Firebase.apps.isNotEmpty
          ? const AuthGate()
          : const _UnsupportedPlatformPage(),
    ),
  );
}

class _UnsupportedPlatformPage extends StatelessWidget {
  const _UnsupportedPlatformPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          context.tr('unsupportedPlatform'),
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );
}
