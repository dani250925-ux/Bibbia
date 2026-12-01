import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../l10n/app_localizations.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  static const _languages = <String, String>{
    'it': 'Italiano',
    'en': 'English',
    'es': 'Español',
    'fr': 'Français',
    'de': 'Deutsch',
    'pt': 'Português',
    'ar': 'العربية',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authStateChangesProvider);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.profile)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: auth.when(
                data: (user) => Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      child: Text(_initialFor(user)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.displayName ?? user?.email ?? l10n.profile,
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          if (user == null) Text(l10n.welcome),
                        ],
                      ),
                    ),
                  ],
                ),
                loading: () => const LinearProgressIndicator(),
                error: (error, stack) => Text('${l10n.error}: $error'),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.local_fire_department_outlined),
              title: Text(l10n.profileStats),
              subtitle: auth.valueOrNull == null
                  ? Text('${l10n.streak}: 0')
                  : StreamBuilder(
                      stream: ref
                          .read(userDataRepositoryProvider)
                          .watchReadingStats(),
                      builder: (context, snapshot) {
                        final streak =
                            (snapshot.data?['streakDays'] as num?)?.toInt() ??
                                0;
                        final days =
                            (snapshot.data?['readingDays'] as num?)?.toInt() ??
                                0;
                        return Text('${l10n.streak}: $streak · $days');
                      },
                    ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.bookmark_border),
              title: Text(l10n.savedVerses),
              onTap: () => context.go('/saved'),
              trailing: auth.valueOrNull == null
                  ? const Text('0')
                  : StreamBuilder(
                      stream: ref
                          .read(userDataRepositoryProvider)
                          .watchSavedVerses(),
                      builder: (context, snapshot) =>
                          Text('${snapshot.data?.length ?? 0}'),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Text(l10n.language, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            key: ValueKey(Localizations.localeOf(context).languageCode),
            initialValue: Localizations.localeOf(context).languageCode,
            decoration: InputDecoration(labelText: l10n.language),
            items: [
              for (final entry in _languages.entries)
                DropdownMenuItem(
                  value: entry.key,
                  child: Text(entry.value),
                ),
            ],
            onChanged: (code) async {
              if (code != null) {
                try {
                  await ref
                      .read(localeProvider.notifier)
                      .setLocale(Locale(code));
                } catch (error) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(error.toString())),
                    );
                  }
                }
              }
            },
          ),
          const SizedBox(height: 24),
          if (auth.valueOrNull != null)
            OutlinedButton.icon(
              onPressed: () async {
                try {
                  await ref
                      .read(notificationServiceProvider)
                      .requestPermissionAndRegister();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.enableNotifications)),
                    );
                  }
                } catch (error) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(error.toString())),
                    );
                  }
                }
              },
              icon: const Icon(Icons.notifications_outlined),
              label: Text(l10n.enableNotifications),
            ),
          const SizedBox(height: 8),
          auth.valueOrNull == null
              ? OutlinedButton.icon(
                  onPressed: () => context.go('/login'),
                  icon: const Icon(Icons.login),
                  label: Text(l10n.signIn),
                )
              : OutlinedButton.icon(
                  onPressed: () async {
                    await ref.read(authRepositoryProvider).signOut();
                    if (context.mounted) context.go('/');
                  },
                  icon: const Icon(Icons.logout),
                  label: Text(l10n.signOut),
                ),
        ],
      ),
    );
  }

  String _initialFor(User? user) {
    final name = user?.displayName ?? user?.email ?? '?';
    return name.isEmpty ? '?' : name.characters.first.toUpperCase();
  }
}
