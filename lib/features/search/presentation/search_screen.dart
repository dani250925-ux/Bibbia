import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../l10n/app_localizations.dart';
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
  List<BibleVerse>? _results;
  bool _isSearching = false;
  String? _errorMessage;
  int _requestId = 0;

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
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
      final results =
          await ref.read(bibleRepositoryProvider).search(translationId, query);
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
            return Center(child: Text(l10n.noTranslations));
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

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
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
                          _results = null;
                          _errorMessage = null;
                          _isSearching = false;
                          _requestId++;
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
                    Text(
                      l10n.searchInstructions,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _buildResults(context, l10n),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildResults(BuildContext context, AppLocalizations l10n) {
    if (_isSearching) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage case final message?) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('${l10n.error}: $message', textAlign: TextAlign.center),
        ),
      );
    }
    final results = _results;
    if (results == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            l10n.searchInstructions,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (results.isEmpty) {
      return Center(child: Text(l10n.searchNoResults));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: results.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final verse = results[index];
        return Card(
          child: ListTile(
            title: Text(verse.reference),
            subtitle: Text(verse.text),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => _openVerse(verse),
          ),
        );
      },
    );
  }
}
