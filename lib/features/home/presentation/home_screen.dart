import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../l10n/app_localizations.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final user = ref.watch(authStateChangesProvider).valueOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: l10n.profile,
            onPressed: () => context.go('/profile'),
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text(
            user == null
                ? l10n.welcome
                : user.displayName ?? user.email ?? l10n.welcome,
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 20),
          const _VerseOfDayCard(),
          const SizedBox(height: 16),
          _ContinueReadingCard(
            title: l10n.continueReading,
            fallback: l10n.books,
          ),
          const SizedBox(height: 16),
          _FeatureCard(
            icon: Icons.auto_awesome,
            title: l10n.askAnything,
            description: l10n.assistant,
            onTap: () => context.go('/assistant'),
          ),
          const SizedBox(height: 16),
          _FeatureCard(
            icon: Icons.calendar_month_outlined,
            title: l10n.readingPlans,
            description: l10n.days(7),
            onTap: () => context.go('/plans'),
          ),
        ],
      ),
    );
  }
}

class _ContinueReadingCard extends ConsumerWidget {
  const _ContinueReadingCard({required this.title, required this.fallback});

  final String title;
  final String fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return FutureBuilder(
      future: ref.read(userDataRepositoryProvider).getReadingPosition(),
      builder: (context, snapshot) {
        final position = snapshot.data;
        final bookId = position?['bookId'] as String?;
        final translationId = position?['translationId'] as String?;
        final chapter = (position?['chapter'] as num?)?.toInt();
        final description =
            bookId != null && chapter != null ? '$bookId $chapter' : fallback;
        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              final query = bookId == null || chapter == null
                  ? ''
                  : Uri(
                      queryParameters: {
                        if (translationId != null) 'translation': translationId,
                        'book': bookId,
                        'chapter': '$chapter',
                      },
                    ).toString();
              context.go('/bible$query');
            },
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: theme.colorScheme.secondaryContainer,
                    child: Icon(Icons.menu_book,
                        color: theme.colorScheme.onSecondaryContainer),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text(snapshot.hasError
                            ? snapshot.error.toString()
                            : description),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios, size: 16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _VerseOfDayCard extends ConsumerWidget {
  const _VerseOfDayCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return FutureBuilder(
      future: ref.read(bibleRepositoryProvider).getVerseOfTheDay(),
      builder: (context, snapshot) {
        final verse = snapshot.data;
        return Card(
          clipBehavior: Clip.antiAlias,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary,
                  theme.colorScheme.primary.withValues(alpha: 0.82),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.verseOfTheDay.toUpperCase(),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onPrimary.withValues(alpha: 0.75),
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 18),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const LinearProgressIndicator()
                else if (snapshot.hasError)
                  Text(
                    snapshot.error.toString(),
                    style: TextStyle(color: theme.colorScheme.onPrimary),
                  )
                else if (verse == null)
                  Text(
                    l10n.noVerses,
                    style: TextStyle(color: theme.colorScheme.onPrimary),
                  )
                else ...[
                  Text(
                    '“${verse.text}”',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.onPrimary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    verse.reference,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.secondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.secondaryContainer,
          child: Icon(icon, color: theme.colorScheme.onSecondaryContainer),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(description),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
