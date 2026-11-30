import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/auth_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({required this.user, super.key});
  final User user;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr('profile'))),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        CircleAvatar(
          radius: 42,
          backgroundImage: user.photoURL == null ? null : NetworkImage(user.photoURL!),
          child: user.photoURL == null ? const Icon(Icons.person_outline, size: 42) : null,
        ),
        const SizedBox(height: 20),
        Center(child: Text(user.displayName ?? context.tr('account'), style: Theme.of(context).textTheme.titleLarge)),
        const SizedBox(height: 20),
        Card(child: ListTile(leading: const Icon(Icons.email_outlined), title: Text(context.tr('email')), subtitle: Text(user.email ?? ''))),
        Card(child: ListTile(leading: const Icon(Icons.verified_user_outlined), title: Text(context.tr('accountId'), maxLines: 1), subtitle: SelectableText(user.uid))),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: AuthService.instance.signOut,
          icon: const Icon(Icons.logout),
          label: Text(context.tr('signOut')),
        ),
      ],
    ),
  );
}
