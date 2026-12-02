import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../bible/domain/bible_book.dart';
import '../../bible/domain/bible_reference.dart';
import '../../bible/domain/bible_repository.dart';
import '../../bible/domain/bible_translation.dart';
import '../../bible/domain/bible_verse.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _queryController = TextEditingController();
  String? _translationId;
  String? _bookId;
  String? _booksStreamTranslationId;
  Stream<List<BibleBook>>? _booksStream;
  List<BibleVerse>? _results;
  bool _isSearching = false;
  bool _exactPhrase = false;
  String? _errorMessage;
  int _requestId = 0;

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  Stream<List<BibleBook>> _watchBooks(String translationId) {
    if (_booksStreamTranslationId != translationId) {
      _booksStreamTranslationId = translationId;
      _booksStream = ref.read(bibleRepositoryProvider).watchBooks(translationId);
    }
    return _booksStream!;
  }

  Future<void> _search(String translationId) async {
    final query = _queryController.text.trim();
    if (query.isEmpty) return;
    final requestId = ++_requestId;
    setState(() {
      _isSearching = true;
      _errorMessage = null;
      _results = null;
    });
    try {
      final repository = ref.read(bibleRepositoryProvider);
      final references = BibleReferenceParser.parse(query);
      final results = BibleReferenceParser.containsOnlyReferences(
        query,
        references,
      )
          ? await _resolveReferences(
              repository,
              translationId,
              references,
            )
          : await repository.search(
              translationId,
              query,
              bookId: _bookId,
              exactPhrase: _exactPhrase,
            );
      if (!mounted || requestId != _requestId) return;
      setState(() => _results = results);
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted && requestId == _requestId) {
        setState(() => _isSearching = false);
      }
    }
  }

  Future<List<BibleVerse>> _resolveReferences(
    BibleRepository repository,
    String translationId,
    List<BibleReference> references,
  ) async {
    final verses = <BibleVerse>[];
    final seen = <String>{};
    for (final reference in references) {
      if (_bookId != null && reference.bookId != _bookId) continue;
      final resolved = await BibleReferenceResolver.resolve(
        repository: repository,
        translationId: translationId,
        reference: reference,
      );
      for (final verse in resolved ?? const <BibleVerse>[]) {
        if (seen.add(verse.id)) verses.add(verse);
      }
    }
    return verses;
  }

  void _openVerse(BibleVerse verse) {
    final translationId = _translationId;
    if (translationId == null) return;
    context.go(
      Uri(
        path: '/bible',
        queryParameters: {
          'translation': translationId,
          'book': verse.bookId,
          'chapter': '${verse.chapter}',
          'verse': '${verse.number}',
        },
      ).toString(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final repository = ref.watch(bibleRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.search)),
      body: StreamBuilder<List<BibleTranslation>>(
        stream: repository.watchTranslations(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('${l10n.error}: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final translations = snapshot.data!;
          if (translations.isEmpty) {
            return _SearchState(
              icon: Icons.menu_book_outlined,
              message: l10n.noTranslations,
            );
          }
          final selected = translations.where(
            (translation) => translation.id == _translationId,
          );
          final translationId =
              selected.isEmpty ? translations.first.id : selected.first.id;
          if (_translationId != translationId) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _translationId != translationId) {
                setState(() {
                  _translationId = translationId;
                  _results = null;
                  _errorMessage = null;
                });
              }
            });
          }

          return StreamBuilder<List<BibleBook>>(
            stream: _watchBooks(translationId),
            builder: (context, booksSnapshot) {
              if (booksSnapshot.hasError) {
                return Center(
                  child: Text('${l10n.error}: ${booksSnapshot.error}'),
                );
              }
              if (!booksSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final books = booksSnapshot.data!;
              final selectedBook = books.any((book) => book.id == _bookId)
                  ? _bookId
                  : null;
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            DropdownButtonFormField<String>(
                              key: ValueKey(translationId),
                              initialValue: translationId,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: l10n.translationVersion,
                              ),
                              items: [
                                for (final translation in translations)
                                  DropdownMenuItem(
                                    value: translation.id,
                                    child: Text(
                                      translation.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (id) {
                                if (id == null) return;
                                setState(() {
                                  _translationId = id;
                                  _bookId = null;
                                  _results = null;
                                  _errorMessage = null;
                                  _isSearching = false;
                                  _requestId++;
                                });
                              },
                            ),
                            const SizedBox(height: 10),
                            DropdownButtonFormField<String?>(
                              key: ValueKey('book-$translationId'),
                              initialValue: selectedBook,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: l10n.filterBook,
                              ),
                              items: [
                                DropdownMenuItem<String?>(
                                  child: Text(l10n.allBooks),
                                ),
                                for (final book in books)
                                  DropdownMenuItem<String?>(
                                    value: book.id,
                                    child: Text(book.name),
                                  ),
                              ],
                              onChanged: (id) {
                                setState(() {
                                  _bookId = id;
                                  _results = null;
                                });
                              },
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _queryController,
                              textInputAction: TextInputAction.search,
                              onSubmitted: (_) => _search(translationId),
                              decoration: InputDecoration(
                                hintText: l10n.searchHint,
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: IconButton(
                                  tooltip: l10n.search,
                                  onPressed: _isSearching
                                      ? null
                                      : () => _search(translationId),
                                  icon: const Icon(Icons.arrow_forward),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SegmentedButton<bool>(
                              segments: [
                                ButtonSegment(
                                  value: false,
                                  label: Text(l10n.searchWords),
                                  icon: const Icon(Icons.notes_outlined),
                                ),
                                ButtonSegment(
                                  value: true,
                                  label: Text(l10n.exactPhrase),
                                  icon: const Icon(Icons.format_quote_rounded),
                                ),
                              ],
                              selected: {_exactPhrase},
                              onSelectionChanged: (selection) {
                                setState(() {
                                  _exactPhrase = selection.single;
                                });
                              },
                            ),
                            const SizedBox(height: 8),
                            Text(
                              l10n.searchInstructions,
                              style:
                                  Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(child: _buildResults(context, l10n)),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildResults(BuildContext context, AppLocalizations l10n) {
    if (_isSearching) {
      return const Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      );
    }
    if (_errorMessage case final message?) {
      return _SearchState(
        icon: Icons.error_outline,
        message: '${l10n.error}: $message',
      );
    }
    final results = _results;
    if (results == null) {
      return _SearchState(
        icon: Icons.manage_search_outlined,
        message: l10n.searchInstructions,
      );
    }
    if (results.isEmpty) {
      return _SearchState(
        icon: Icons.search_off_outlined,
        message: l10n.searchNoResults,
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
      itemCount: results.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final verse = results[index];
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => _openVerse(verse),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.menu_book_outlined,
                      size: 19,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          verse.reference,
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          verse.text,
                          style: AppTheme.bibleSerif(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 18,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SearchState extends StatelessWidget {
  const _SearchState({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Icon(
                      icon,
                      size: 28,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
