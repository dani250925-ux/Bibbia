import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/sync/local_sync_coordinator.dart';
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
    final sync = ref.watch(syncStatusProvider);
    final pendingDeletions = ref.watch(pendingCloudDeletionCountProvider);
    final theme = Theme.of(context);
    final darkMode = ref.watch(themeModeProvider) == ThemeMode.dark;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.profile)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 32),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.cloud_sync_outlined),
                  title: Text(l10n.cloudSync),
                  subtitle: sync.when(
                    data: (status) => Text(
                      status.cloudLinked
                          ? '${l10n.syncSummary(status.pending, status.conflicts)}'
                              '${status.lastError == null ? '' : '\n${l10n.syncFailed}'}'
                          : l10n.cloudSyncLocalOnly,
                    ),
                    loading: () => Text(l10n.loading),
                    error: (error, stack) => Text(l10n.syncFailed),
                  ),
                  trailing: sync.valueOrNull?.cloudLinked == true
                      ? IconButton(
                          tooltip: l10n.retrySync,
                          onPressed: () async {
                            try {
                              await ref.read(syncCoordinatorProvider).runOnce();
                            } catch (_) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(l10n.syncFailed)),
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.sync),
                        )
                      : null,
                ),
                pendingDeletions.when(
                  data: (count) => count == 0
                      ? const SizedBox.shrink()
                      : ListTile(
                          leading: const Icon(Icons.pending_actions_outlined),
                          title: Text(l10n.cloudDeletionPending),
                        ),
                  loading: () => const SizedBox.shrink(),
                  error: (error, stack) =>
                      ListTile(title: Text(l10n.syncFailed)),
                ),
                StreamBuilder<List<SyncConflictSummary>>(
                  stream: ref.read(syncCoordinatorProvider).watchConflicts(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Column(
                      children: [
                        for (final conflict in snapshot.data!)
                          ListTile(
                            title: Text(l10n.resolveSyncConflict),
                            subtitle: Text(
                              '${conflict.entityType} · ${conflict.entityId}',
                            ),
                            isThreeLine: true,
                            trailing: Wrap(
                              spacing: 4,
                              children: [
                                IconButton(
                                  tooltip: l10n.keepLocalVersion,
                                  onPressed: () => _resolveConflict(
                                    context,
                                    ref,
                                    conflict.operationId,
                                    ConflictResolution.keepLocal,
                                    l10n,
                                  ),
                                  icon: const Icon(Icons.phone_android),
                                ),
                                IconButton(
                                  tooltip: l10n.useCloudVersion,
                                  onPressed: () => _resolveConflict(
                                    context,
                                    ref,
                                    conflict.operationId,
                                    ConflictResolution.keepRemote,
                                    l10n,
                                  ),
                                  icon:
                                      const Icon(Icons.cloud_download_outlined),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: auth.when(
                data: (user) => Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      foregroundColor: theme.colorScheme.onPrimaryContainer,
                      child: Text(
                        _initialFor(user),
                        style: theme.textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.displayName ?? user?.email ?? l10n.profile,
                            style: theme.textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user?.email ?? l10n.welcome,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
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
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.profileStats,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  StreamBuilder(
                    stream: ref
                        .read(userDataRepositoryProvider)
                        .watchReadingStats(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Text('${l10n.error}: ${snapshot.error}');
                      }
                      final streak =
                          (snapshot.data?['streakDays'] as num?)?.toInt() ?? 0;
                      final days =
                          (snapshot.data?['readingDays'] as num?)?.toInt() ?? 0;
                      return Row(
                        children: [
                          Expanded(
                            child: _ProfileMetric(
                              icon: Icons.local_fire_department_outlined,
                              label: l10n.streak,
                              value: '$streak',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _ProfileMetric(
                              icon: Icons.menu_book_outlined,
                              label: l10n.days(days),
                              value: '$days',
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.bookmark_border),
              title: Text(l10n.savedVerses),
              onTap: () => context.go('/saved'),
              trailing: StreamBuilder(
                stream: ref.read(userDataRepositoryProvider).watchSavedVerses(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Icon(Icons.error_outline);
                  }
                  return Text('${snapshot.data?.length ?? 0}');
                },
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            l10n.language,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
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
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    secondary: Icon(
                      darkMode
                          ? Icons.dark_mode_outlined
                          : Icons.light_mode_outlined,
                    ),
                    title: Text(l10n.darkMode),
                    value: darkMode,
                    onChanged: (enabled) async {
                      try {
                        await ref
                            .read(themeModeProvider.notifier)
                            .setDarkMode(enabled);
                      } catch (error) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(error.toString())),
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () async {
              try {
                final data = await ref
                    .read(localAccountDataRepositoryProvider)
                    .exportCurrentAccountJson();
                await Clipboard.setData(ClipboardData(text: data));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.exportCopied)),
                  );
                }
              } catch (error) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.error)),
                  );
                }
              }
            },
            icon: const Icon(Icons.download_outlined),
            label: Text(l10n.exportData),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
            ),
            onPressed: () =>
                _deletePrivateData(context, ref, auth.valueOrNull, l10n),
            icon: const Icon(Icons.delete_outline),
            label: Text(l10n.deleteData),
          ),
          const SizedBox(height: 8),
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

  Future<void> _resolveConflict(
    BuildContext context,
    WidgetRef ref,
    String operationId,
    ConflictResolution resolution,
    AppLocalizations l10n,
  ) async {
    try {
      await ref.read(syncCoordinatorProvider).resolveConflict(
            operationId,
            resolution,
          );
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.error)),
        );
      }
    }
  }

  Future<void> _deletePrivateData(
    BuildContext context,
    WidgetRef ref,
    User? user,
    AppLocalizations l10n,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteData),
        content: Text(l10n.deleteDataConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.deleteData),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    var message = l10n.localDataDeleted;
    try {
      final repository = ref.read(localAccountDataRepositoryProvider);
      final ownerId = await repository.requestCurrentAccountDeletion();
      var pending = await repository.hasPendingCloudDeletion(ownerId);
      if (pending) {
        await ref.read(syncCoordinatorProvider).runOnce();
        pending = await repository.hasPendingCloudDeletion(ownerId);
        message =
            pending ? l10n.cloudDeletionPending : l10n.cloudDeletionConfirmed;
        if (ref.read(firebaseAvailableProvider) && user != null) {
          await ref.read(authRepositoryProvider).signOut();
        }
      }
      ref.invalidate(syncStatusProvider);
      ref.invalidate(pendingCloudDeletionCountProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } catch (error) {
      ref.invalidate(syncStatusProvider);
      ref.invalidate(pendingCloudDeletionCountProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${l10n.error}: $error')),
        );
      }
    }
  }
}

class _ProfileMetric extends StatelessWidget {
  const _ProfileMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(height: 12),
          Text(
            value,
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
