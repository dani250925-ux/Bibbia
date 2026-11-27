import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../l10n/app_localizations.dart';

class SavedVersesScreen extends ConsumerWidget {
  const SavedVersesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (FirebaseAuth.instance.currentUser == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.savedVerses)),
        body: Center(
          child: FilledButton(
            onPressed: () => context.go('/login'),
            child: Text(l10n.signIn),
          ),
        ),
      );
    }

    final repository = ref.read(userDataRepositoryProvider);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.savedVerses),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.savedVerses),
              Tab(text: l10n.highlights),
              Tab(text: l10n.notes),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _StudyEntryList(
              stream: repository.watchSavedVerses(),
              emptyMessage: l10n.noVerses,
            ),
            _StudyEntryList(
              stream: repository.watchHighlights(),
              emptyMessage: l10n.noVerses,
            ),
            _StudyEntryList(
              stream: repository.watchNotes(),
              emptyMessage: l10n.noVerses,
              showNote: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _StudyEntryList extends StatelessWidget {
  const _StudyEntryList({
    required this.stream,
    required this.emptyMessage,
    this.showNote = false,
  });

  final Stream<List<Map<String, Object?>>> stream;
  final String emptyMessage;
  final bool showNote;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StreamBuilder<List<Map<String, Object?>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('${l10n.error}: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final entries = snapshot.data!;
        if (entries.isEmpty) return Center(child: Text(emptyMessage));
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: entries.length,
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final entry = entries[index];
            final text = entry['text'] as String? ?? '';
            final note = entry['note'] as String?;
            return Card(
              child: ListTile(
                title: Text(entry['reference'] as String? ?? ''),
                subtitle: Text(
                  showNote && note != null ? '$text\n\n$note' : text,
                ),
                leading: Icon(
                  showNote ? Icons.sticky_note_2_outlined : Icons.bookmark,
                ),
                isThreeLine: showNote,
              ),
            );
          },
        );
      },
    );
  }
}
