import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../features/bible/domain/bible_reference.dart';
import '../../../features/bible/domain/bible_verse.dart';
import '../../../l10n/app_localizations.dart';

class SavedVersesScreen extends ConsumerWidget {
  const SavedVersesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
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
              kind: _EntryKind.bookmark,
            ),
            _StudyEntryList(
              stream: repository.watchHighlights(),
              emptyMessage: l10n.noVerses,
              kind: _EntryKind.highlight,
            ),
            _StudyEntryList(
              stream: repository.watchNotes(),
              emptyMessage: l10n.noVerses,
              kind: _EntryKind.note,
            ),
          ],
        ),
      ),
    );
  }
}

enum _EntryKind { bookmark, highlight, note }

enum _EntryAction { edit, changeColor, delete }

class _StudyEntryList extends ConsumerWidget {
  const _StudyEntryList({
    required this.stream,
    required this.emptyMessage,
    required this.kind,
  });

  final Stream<List<Map<String, Object?>>> stream;
  final String emptyMessage;
  final _EntryKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
            final verse = _verseFromEntry(entry);
            final note = entry['note'] as String?;
            final color = entry['color'] as String?;
            final theme = Theme.of(context);
            return Card(
              child: ListTile(
                onTap: () => _openPassage(context, verse, l10n),
                title: Text(verse.reference),
                subtitle: kind == _EntryKind.note && note != null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            verse.text,
                            style: AppTheme.bibleSerif(
                              color: theme.colorScheme.onSurface,
                              fontSize: 16,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _ClickableReferences(
                            text: note,
                            onOpen: (reference) => _openNoteReference(
                              context,
                              ref,
                              verse,
                              reference,
                              l10n,
                            ),
                          ),
                        ],
                      )
                    : Text(
                        verse.text,
                        style: AppTheme.bibleSerif(
                          color: theme.colorScheme.onSurface,
                          fontSize: 16,
                          height: 1.45,
                        ),
                      ),
                leading: kind == _EntryKind.highlight
                    ? CircleAvatar(
                        backgroundColor: _colorFromHex(color),
                        child: const Icon(Icons.format_color_fill_outlined),
                      )
                    : Icon(
                        kind == _EntryKind.note
                            ? Icons.sticky_note_2_outlined
                            : Icons.bookmark,
                      ),
                isThreeLine: kind == _EntryKind.note,
                trailing: PopupMenuButton<_EntryAction>(
                  tooltip: MaterialLocalizations.of(context).showMenuTooltip,
                  onSelected: (action) =>
                      _handleAction(context, ref, verse, note, action),
                  itemBuilder: (context) => [
                    if (kind == _EntryKind.note)
                      PopupMenuItem(
                        value: _EntryAction.edit,
                        child: Text(l10n.edit),
                      ),
                    if (kind == _EntryKind.highlight)
                      PopupMenuItem(
                        value: _EntryAction.changeColor,
                        child: Text(l10n.changeColor),
                      ),
                    PopupMenuItem(
                      value: _EntryAction.delete,
                      child: Text(l10n.delete),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _handleAction(
    BuildContext context,
    WidgetRef ref,
    BibleVerse verse,
    String? note,
    _EntryAction action,
  ) async {
    final repository = ref.read(userDataRepositoryProvider);
    try {
      switch ((kind, action)) {
        case (_EntryKind.note, _EntryAction.edit):
          final updatedNote = await _editNote(context, verse, note ?? '');
          if (updatedNote == null || !context.mounted) return;
          if (updatedNote.trim().isEmpty) {
            await repository.deleteNote(verse);
          } else {
            await repository.saveNote(verse, updatedNote);
          }
        case (_EntryKind.highlight, _EntryAction.changeColor):
          final color = await _chooseColor(context);
          if (color == null || !context.mounted) return;
          await repository.saveHighlight(verse, color);
        case (_EntryKind.highlight, _EntryAction.delete):
          await repository.deleteHighlight(verse);
        case (_EntryKind.bookmark, _EntryAction.delete):
          await repository.deleteSavedVerse(verse);
        case _:
          return;
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }
}

Future<void> _openNoteReference(
  BuildContext context,
  WidgetRef ref,
  BibleVerse sourceVerse,
  BibleReference reference,
  AppLocalizations l10n,
) async {
  try {
    final verses = await BibleReferenceResolver.resolve(
      repository: ref.read(bibleRepositoryProvider),
      translationId: sourceVerse.translationId,
      reference: reference,
    );
    if (!context.mounted) return;
    if (verses == null || verses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.referenceUnavailable)),
      );
      return;
    }
    final first = verses.first;
    final location = Uri(
      path: '/bible',
      queryParameters: {
        'translation': first.translationId,
        'book': first.bookId,
        'chapter': '${first.chapter}',
        'verse': '${first.number}',
      },
    );
    context.go(location.toString());
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${l10n.error}: $error')));
    }
  }
}

class _ClickableReferences extends StatefulWidget {
  const _ClickableReferences({required this.text, required this.onOpen});

  final String text;
  final ValueChanged<BibleReference> onOpen;

  @override
  State<_ClickableReferences> createState() => _ClickableReferencesState();
}

class _ClickableReferencesState extends State<_ClickableReferences> {
  final _recognizers = <String, TapGestureRecognizer>{};

  @override
  void didUpdateWidget(covariant _ClickableReferences oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) _disposeRecognizers();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers.values) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  Widget build(BuildContext context) {
    final references = BibleReferenceParser.parse(widget.text);
    if (references.isEmpty) {
      return Text(
        widget.text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45),
      );
    }
    final children = <InlineSpan>[];
    var cursor = 0;
    for (final reference in references) {
      if (reference.startOffset > cursor) {
        children.add(
          TextSpan(text: widget.text.substring(cursor, reference.startOffset)),
        );
      }
      final label = reference.textIn(widget.text);
      final recognizer = _recognizers.putIfAbsent(
        label,
        () => TapGestureRecognizer()
          ..onTap = () => widget.onOpen(reference),
      );
      children.add(
        TextSpan(
          text: label,
          recognizer: recognizer,
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            decoration: TextDecoration.underline,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
      cursor = reference.endOffset;
    }
    if (cursor < widget.text.length) {
      children.add(TextSpan(text: widget.text.substring(cursor)));
    }
    return Text.rich(
      TextSpan(children: children),
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45),
    );
  }
}

BibleVerse _verseFromEntry(Map<String, Object?> entry) {
  final verseId = entry['verseId'] as String? ?? entry['id'] as String? ?? '';
  return BibleVerse(
    id: verseId,
    bookId: entry['bookId'] as String? ?? '',
    bookName: entry['bookName'] as String? ?? entry['bookId'] as String? ?? '',
    chapter: (entry['chapter'] as num?)?.toInt() ?? 1,
    number: (entry['number'] as num?)?.toInt() ?? 1,
    text: entry['text'] as String? ?? '',
    translationId: entry['translationId'] as String? ?? '',
  );
}

void _openPassage(
  BuildContext context,
  BibleVerse verse,
  AppLocalizations l10n,
) {
  if (verse.translationId.isEmpty || verse.bookId.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${l10n.error}: ${l10n.noVerses}')),
    );
    return;
  }
  final location = Uri(
    path: '/bible',
    queryParameters: {
      'translation': verse.translationId,
      'book': verse.bookId,
      'chapter': '${verse.chapter}',
      'verse': '${verse.number}',
    },
  );
  context.go(location.toString());
}

Future<String?> _editNote(
  BuildContext context,
  BibleVerse verse,
  String note,
) async {
  final controller = TextEditingController(text: note);
  final updated = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(verse.reference),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLines: 5,
        maxLength: 10000,
        decoration: InputDecoration(
          hintText: AppLocalizations.of(context).noteHint,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text),
          child: Text(MaterialLocalizations.of(context).saveButtonLabel),
        ),
      ],
    ),
  );
  controller.dispose();
  return updated;
}

Future<String?> _chooseColor(BuildContext context) => showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 20,
            runSpacing: 20,
            children: [
              for (final color in _highlightColors)
                IconButton(
                  tooltip: color,
                  onPressed: () => Navigator.pop(context, color),
                  icon: CircleAvatar(
                    backgroundColor: _colorFromHex(color),
                    child: const Icon(Icons.check, color: Colors.black87),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

const _highlightColors = [
  '#E7C768',
  '#F2A7A7',
  '#A8C7FA',
  '#B5E5C0',
  '#D8B4FE',
];

Color _colorFromHex(String? hex) {
  if (hex == null || !RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(hex)) {
    return const Color(0xFFE7C768);
  }
  return Color(int.parse(hex.substring(1), radix: 16) | 0xFF000000);
}
