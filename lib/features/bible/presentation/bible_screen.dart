import 'dart:async';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/providers.dart';
import '../../../core/services/audio_bible_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/bible_book.dart';
import '../domain/bible_location.dart';
import '../domain/bible_translation.dart';
import '../domain/bible_verse.dart';
import '../domain/reader_preferences.dart';
import '../domain/verse_selection.dart';

class BibleScreen extends ConsumerStatefulWidget {
  const BibleScreen({super.key});

  @override
  ConsumerState<BibleScreen> createState() => _BibleScreenState();
}

class _BibleScreenState extends ConsumerState<BibleScreen> {
  static const _highlightColors = [
    '#E7C768',
    '#F2A7A7',
    '#A8C7FA',
    '#B5E5C0',
    '#D8B4FE',
  ];

  final _searchController = TextEditingController();
  final _verseKeys = <String, GlobalKey>{};
  String? _translationId;
  String? _bookId;
  String? _pendingBookId;
  int? _pendingChapter;
  int? _pendingVerseNumber;
  int _chapter = 1;
  Future<List<BibleVerse>>? _verses;
  Future<List<BibleVerse>>? _comparisonVerses;
  List<BibleVerse>? _searchResults;
  String? _booksStreamTranslationId;
  Stream<List<BibleBook>>? _booksStream;
  late final Stream<List<BibleTranslation>> _translationsStream;
  String? _selectionAnchorId;
  Set<String> _selectedVerseIds = {};
  ReaderPreferences _preferences = ReaderPreferences.defaults;
  bool _isSearching = false;
  bool _restoreStarted = false;
  bool _didScrollToRequestedVerse = false;
  bool _audioBusy = false;
  double _playbackSpeed = 1;
  String? _offlineAudioPath;
  String? _audioError;
  late final AudioPlayer _audioPlayer;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
    _translationsStream = ref.read(bibleRepositoryProvider).watchTranslations();
    unawaited(_loadPreferences());
  }

  @override
  void dispose() {
    _searchController.dispose();
    unawaited(_audioPlayer.dispose());
    super.dispose();
  }

  Future<void> _loadPreferences() async {
    try {
      final preferences =
          await ref.read(readerPreferencesRepositoryProvider).load();
      if (!mounted) return;
      setState(() => _preferences = preferences);
      final compareId = preferences.comparisonTranslationId;
      if (_bookId != null && compareId != null && compareId != _translationId) {
        _comparisonVerses = ref
            .read(bibleRepositoryProvider)
            .getChapter(compareId, _bookId!, _chapter);
      }
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _savePreferences(ReaderPreferences preferences) async {
    setState(() => _preferences = preferences);
    try {
      await ref.read(readerPreferencesRepositoryProvider).save(preferences);
    } catch (error) {
      _showError(error);
    }
  }

  Stream<List<BibleBook>> _watchBooks(String translationId) {
    if (_booksStreamTranslationId != translationId) {
      _booksStreamTranslationId = translationId;
      _booksStream =
          ref.read(bibleRepositoryProvider).watchBooks(translationId);
    }
    return _booksStream!;
  }

  Future<void> _restoreLocation(
    List<BibleTranslation> translations,
    Map<String, String> query,
  ) async {
    Map<String, Object?>? savedPosition;
    final hasPassage =
        query.containsKey('book') || query.containsKey('chapter');
    if (!hasPassage) {
      try {
        savedPosition =
            await ref.read(userDataRepositoryProvider).getReadingPosition();
      } catch (error) {
        if (mounted) _showError(error);
      }
    }
    if (!mounted || translations.isEmpty) return;

    final requestedTranslation = query['translation'];
    final savedTranslation = savedPosition?['translationId'] as String?;
    final preferredTranslation =
        requestedTranslation ?? savedTranslation ?? translations.first.id;
    final matches = translations.where(
      (translation) => translation.id == preferredTranslation,
    );
    final translationId =
        matches.isEmpty ? translations.first.id : matches.first.id;
    final savedMatchesTranslation = savedTranslation == translationId;
    final requestedBook = query['book'];
    final savedBook = savedPosition?['bookId'] as String?;
    final requestedChapter = int.tryParse(query['chapter'] ?? '');
    final savedChapter = (savedPosition?['chapter'] as num?)?.toInt();
    setState(() {
      _translationId = translationId;
      _pendingBookId =
          requestedBook ?? (savedMatchesTranslation ? savedBook : null);
      _pendingChapter =
          requestedChapter ?? (savedMatchesTranslation ? savedChapter : null);
      _pendingVerseNumber = int.tryParse(query['verse'] ?? '');
    });
  }

  void _openChapter(
    BibleBook book,
    int chapter, {
    bool preservePendingVerse = false,
  }) {
    final translationId = _translationId;
    if (translationId == null) return;
    final repository = ref.read(bibleRepositoryProvider);
    final comparisonId = _preferences.comparisonTranslationId;
    setState(() {
      _bookId = book.id;
      _pendingBookId = null;
      _chapter = chapter;
      _pendingChapter = null;
      if (!preservePendingVerse) _pendingVerseNumber = null;
      _isSearching = false;
      _searchResults = null;
      _selectionAnchorId = null;
      _selectedVerseIds = {};
      _didScrollToRequestedVerse = false;
      _verseKeys.clear();
      _offlineAudioPath = null;
      _verses = repository.getChapter(translationId, book.id, chapter);
      _comparisonVerses = comparisonId == null || comparisonId == translationId
          ? null
          : repository.getChapter(comparisonId, book.id, chapter);
    });
    unawaited(_saveReadingPosition(book.id, chapter, translationId));
  }

  Future<void> _saveReadingPosition(
    String bookId,
    int chapter,
    String translationId,
  ) async {
    try {
      await ref.read(userDataRepositoryProvider).saveReadingPosition(
            bookId,
            chapter,
            translationId: translationId,
          );
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _search() async {
    final query = _searchController.text.trim();
    final translationId = _translationId;
    if (query.isEmpty || translationId == null) return;
    setState(() {
      _isSearching = true;
      _searchResults = null;
      _selectionAnchorId = null;
      _selectedVerseIds = {};
    });
    try {
      final results =
          await ref.read(bibleRepositoryProvider).search(translationId, query);
      if (mounted) setState(() => _searchResults = results);
    } catch (error) {
      _showError(error);
    }
  }

  void _beginSelection(List<BibleVerse> verses, BibleVerse verse) {
    setState(() {
      _selectionAnchorId = verse.id;
      _selectedVerseIds = {verse.id};
    });
  }

  void _extendSelection(List<BibleVerse> verses, BibleVerse verse) {
    final anchor = _selectionAnchorId;
    if (anchor == null) {
      _beginSelection(verses, verse);
      return;
    }
    final range = contiguousVerseRange(verses, anchor, verse.id);
    if (range.isEmpty) {
      _beginSelection(verses, verse);
      return;
    }
    setState(() {
      _selectedVerseIds = range.map((item) => item.id).toSet();
    });
  }

  List<BibleVerse> _selectedVerses(List<BibleVerse> verses) =>
      verses.where((verse) => _selectedVerseIds.contains(verse.id)).toList();

  Future<void> _saveSelectedBookmarks(List<BibleVerse> verses) async {
    try {
      for (final verse in _selectedVerses(verses)) {
        await ref.read(userDataRepositoryProvider).toggleSavedVerse(verse);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).savedVerses)),
        );
      }
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _toggleBookmark(BibleVerse verse) async {
    try {
      await ref.read(userDataRepositoryProvider).toggleSavedVerse(verse);
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _chooseHighlightColor(
    List<BibleVerse> verses, {
    BibleVerse? onlyVerse,
  }) async {
    final l10n = AppLocalizations.of(context);
    final color = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.highlightColor,
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 20,
                children: [
                  for (final value in _highlightColors)
                    IconButton(
                      tooltip: value,
                      onPressed: () => Navigator.pop(context, value),
                      icon: CircleAvatar(
                        backgroundColor: _colorFromHex(value),
                        child: const Icon(Icons.check, color: Colors.black87),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (color == null || !mounted) return;
    final targets = onlyVerse == null ? _selectedVerses(verses) : [onlyVerse];
    try {
      for (final verse in targets) {
        await ref.read(userDataRepositoryProvider).saveHighlight(verse, color);
      }
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _saveNote(List<BibleVerse> verses,
      {BibleVerse? onlyVerse}) async {
    final selected = onlyVerse == null ? _selectedVerses(verses) : [onlyVerse];
    if (selected.isEmpty) return;
    final controller = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(selected.length == 1
            ? selected.single.reference
            : '${selected.first.reference}–${selected.last.reference}'),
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
    if (note == null || !mounted) return;
    if (note.trim().isEmpty) {
      _showError(StateError(AppLocalizations.of(context).noteHint));
      return;
    }
    try {
      for (final verse in selected) {
        await ref.read(userDataRepositoryProvider).saveNote(verse, note);
      }
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _copySelected(List<BibleVerse> verses) async {
    final passage = formatVerseSelection(_selectedVerses(verses));
    if (passage.isEmpty) return;
    try {
      await Clipboard.setData(ClipboardData(text: passage));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).verseCopied)),
        );
      }
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _shareSelected(List<BibleVerse> verses) async {
    final selected = _selectedVerses(verses);
    final passage = formatVerseSelection(selected);
    if (passage.isEmpty) return;
    try {
      await Share.share(passage, subject: selected.first.reference);
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _copyVerse(BibleVerse verse) async {
    try {
      await Clipboard.setData(
        ClipboardData(text: formatVerseSelection([verse])),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).verseCopied)),
        );
      }
    } catch (error) {
      _showError(error);
    }
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(error.toString())));
  }

  Future<void> _openReaderSettings() async {
    var draft = _preferences;
    final l10n = AppLocalizations.of(context);
    final updated = await showModalBottomSheet<ReaderPreferences>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              24,
              24,
              MediaQuery.viewInsetsOf(context).bottom + 24,
            ),
            child: ListView(
              shrinkWrap: true,
              children: [
                Text(l10n.readerSettings,
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                _ReaderSlider(
                  label: l10n.readerFontSize,
                  value: draft.fontSize,
                  min: 14,
                  max: 36,
                  divisions: 22,
                  onChanged: (value) => setSheetState(
                    () => draft = draft.copyWith(fontSize: value),
                  ),
                ),
                _ReaderSlider(
                  label: l10n.readerLineHeight,
                  value: draft.lineHeight,
                  min: 1.2,
                  max: 2.2,
                  divisions: 10,
                  onChanged: (value) => setSheetState(
                    () => draft = draft.copyWith(lineHeight: value),
                  ),
                ),
                _ReaderSlider(
                  label: l10n.readerMargins,
                  value: draft.horizontalMargin,
                  min: 8,
                  max: 40,
                  divisions: 16,
                  onChanged: (value) => setSheetState(
                    () => draft = draft.copyWith(horizontalMargin: value),
                  ),
                ),
                SwitchListTile(
                  title: Text(l10n.readerNightMode),
                  value: draft.nightMode,
                  onChanged: (value) => setSheetState(
                    () => draft = draft.copyWith(nightMode: value),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => Navigator.pop(sheetContext, draft),
                  child:
                      Text(MaterialLocalizations.of(context).saveButtonLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (updated != null && mounted) await _savePreferences(updated);
  }

  Future<void> _toggleComparison(
    List<BibleTranslation> translations,
  ) async {
    final current = _preferences.comparisonTranslationId;
    if (current != null) {
      await _savePreferences(
        _preferences.copyWith(clearComparisonTranslation: true),
      );
      setState(() => _comparisonVerses = null);
      return;
    }
    final translationId = _translationId;
    final alternatives = translations
        .where((translation) => translation.id != translationId)
        .toList();
    if (alternatives.isEmpty) {
      _showError(StateError(
        AppLocalizations.of(context).noComparisonTranslation,
      ));
      return;
    }
    await _setComparisonTranslation(alternatives.first.id);
  }

  Future<void> _setComparisonTranslation(String? translationId) async {
    final currentTranslation = _translationId;
    final selected = translationId == currentTranslation ? null : translationId;
    final preferences = selected == null
        ? _preferences.copyWith(clearComparisonTranslation: true)
        : _preferences.copyWith(comparisonTranslationId: selected);
    await _savePreferences(preferences);
    final bookId = _bookId;
    if (!mounted || bookId == null || selected == null) {
      if (mounted) setState(() => _comparisonVerses = null);
      return;
    }
    setState(() {
      _comparisonVerses = ref
          .read(bibleRepositoryProvider)
          .getChapter(selected, bookId, _chapter);
    });
  }

  void _changeChapter(List<BibleBook> books, BibleBook selected, int delta) {
    final location = adjacentChapter(books, selected.id, _chapter, delta);
    final book = books.firstWhere((item) => item.id == location.bookId);
    if (location.bookId != selected.id || location.chapter != _chapter) {
      _openChapter(book, location.chapter);
    }
  }

  Future<void> _downloadAudio(String url) async {
    setState(() {
      _audioBusy = true;
      _audioError = null;
    });
    try {
      final safeName = '${_bookId ?? 'chapter'}_$_chapter.mp3';
      final filePath =
          await _createAudioService().downloadForOffline(url, safeName);
      _offlineAudioPath = filePath;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved for offline listening: $filePath')),
        );
      }
    } catch (error) {
      if (mounted) setState(() => _audioError = error.toString());
    } finally {
      if (mounted) setState(() => _audioBusy = false);
    }
  }

  Future<void> _playAudio(String url) async {
    final service = _createAudioService();
    final offlinePath = _offlineAudioPath;
    if (offlinePath == null) {
      await service.play(url);
    } else {
      await service.playOffline(offlinePath);
    }
  }

  AudioBibleService _createAudioService() {
    if (!ref.read(firebaseAvailableProvider)) {
      throw StateError(
        'Audio requires configured Firebase Storage. Bible text and personal '
        'study data remain available offline.',
      );
    }
    return AudioBibleService(FirebaseStorage.instance, _audioPlayer);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final globalTheme = Theme.of(context);
    final background = _preferences.nightMode
        ? const Color(0xFF292A2E)
        : globalTheme.colorScheme.surface;
    final foreground = _preferences.nightMode
        ? const Color(0xFFF2EFE9)
        : globalTheme.colorScheme.onSurface;
    final readerTheme = globalTheme.copyWith(
      scaffoldBackgroundColor: background,
      colorScheme: globalTheme.colorScheme.copyWith(
        surface: background,
        onSurface: foreground,
      ),
    );
    return Theme(
      data: readerTheme,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.bible),
          actions: [
            IconButton(
              tooltip: l10n.readerSettings,
              onPressed: _openReaderSettings,
              icon: const Icon(Icons.text_fields),
            ),
          ],
        ),
        body: StreamBuilder<List<BibleTranslation>>(
          stream: _translationsStream,
          builder: (context, translationSnapshot) {
            if (translationSnapshot.hasError) {
              return Center(
                child: Text('${l10n.error}: ${translationSnapshot.error}'),
              );
            }
            if (!translationSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final translations = translationSnapshot.data!;
            if (translations.isEmpty) {
              return Center(child: Text(l10n.noTranslations));
            }
            final query = GoRouterState.of(context).uri.queryParameters;
            if (_translationId == null && !_restoreStarted) {
              _restoreStarted = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  unawaited(_restoreLocation(translations, query));
                }
              });
              return const Center(child: CircularProgressIndicator());
            }
            final selectedTranslation = translations.where(
              (translation) => translation.id == _translationId,
            );
            if (selectedTranslation.isEmpty) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                setState(() {
                  _translationId = translations.first.id;
                  _bookId = null;
                  _verses = null;
                });
              });
              return const Center(child: CircularProgressIndicator());
            }
            final translationId = selectedTranslation.first.id;
            final booksStream = _watchBooks(translationId);
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                key: ValueKey('translation:$translationId'),
                                initialValue: translationId,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: l10n.translationVersion,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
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
                                  if (id == null || id == translationId) return;
                                  setState(() {
                                    _translationId = id;
                                    _bookId = null;
                                    _pendingBookId = null;
                                    _verses = null;
                                    _selectionAnchorId = null;
                                    _selectedVerseIds = {};
                                    if (id ==
                                        _preferences.comparisonTranslationId) {
                                      _comparisonVerses = null;
                                    }
                                  });
                                  if (id ==
                                      _preferences.comparisonTranslationId) {
                                    unawaited(_savePreferences(
                                      _preferences.copyWith(
                                        clearComparisonTranslation: true,
                                      ),
                                    ));
                                  }
                                },
                              ),
                            ),
                            IconButton(
                              tooltip: l10n.compareTranslations,
                              onPressed: () => _toggleComparison(translations),
                              icon: Icon(
                                _preferences.comparisonTranslationId == null
                                    ? Icons.compare_arrows
                                    : Icons.compare_arrows_rounded,
                                color:
                                    _preferences.comparisonTranslationId == null
                                        ? null
                                        : Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                        if (_preferences.comparisonTranslationId != null) ...[
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            key: ValueKey(
                              'comparison:${_preferences.comparisonTranslationId}',
                            ),
                            initialValue: translations.any(
                              (translation) =>
                                  translation.id ==
                                  _preferences.comparisonTranslationId,
                            )
                                ? _preferences.comparisonTranslationId
                                : null,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: l10n.comparisonTranslation,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            items: [
                              for (final translation in translations)
                                if (translation.id != translationId)
                                  DropdownMenuItem(
                                    value: translation.id,
                                    child: Text(translation.name),
                                  ),
                            ],
                            onChanged: _setComparisonTranslation,
                          ),
                        ],
                        const SizedBox(height: 8),
                        TextField(
                          controller: _searchController,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => _search(),
                          decoration: InputDecoration(
                            hintText: l10n.searchBible,
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: IconButton(
                              tooltip: l10n.search,
                              onPressed: _search,
                              icon: const Icon(Icons.arrow_forward),
                            ),
                          ),
                        ),
                        if (!_isSearching)
                          StreamBuilder<List<BibleBook>>(
                            stream: booksStream,
                            builder: (context, bookSnapshot) {
                              if (bookSnapshot.hasError) {
                                return Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text(
                                    '${l10n.error}: ${bookSnapshot.error}',
                                  ),
                                );
                              }
                              if (!bookSnapshot.hasData) {
                                return const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: LinearProgressIndicator(),
                                );
                              }
                              final books = bookSnapshot.data!;
                              if (books.isEmpty) {
                                return Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text(l10n.noVerses),
                                );
                              }
                              if (_bookId == null) {
                                WidgetsBinding.instance
                                    .addPostFrameCallback((_) {
                                  if (!mounted ||
                                      _translationId != translationId ||
                                      _bookId != null) {
                                    return;
                                  }
                                  final pendingBook = books.where(
                                    (book) => book.id == _pendingBookId,
                                  );
                                  final book = pendingBook.isEmpty
                                      ? books.first
                                      : pendingBook.first;
                                  final requestedChapter = _pendingChapter ?? 1;
                                  _openChapter(
                                    book,
                                    requestedChapter
                                        .clamp(1, book.chapterCount)
                                        .toInt(),
                                    preservePendingVerse: true,
                                  );
                                });
                                return const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: LinearProgressIndicator(),
                                );
                              }
                              final selectedBook = books.firstWhere(
                                (book) => book.id == _bookId,
                                orElse: () => books.first,
                              );
                              final bookIndex = books.indexOf(selectedBook);
                              final atStart = bookIndex == 0 && _chapter == 1;
                              final atEnd = bookIndex == books.length - 1 &&
                                  _chapter == selectedBook.chapterCount;
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: DropdownButtonFormField<String>(
                                        key:
                                            ValueKey('book:${selectedBook.id}'),
                                        initialValue: selectedBook.id,
                                        isExpanded: true,
                                        decoration: InputDecoration(
                                          labelText: l10n.books,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                        ),
                                        items: [
                                          for (final book in books)
                                            DropdownMenuItem(
                                              value: book.id,
                                              child: Text(
                                                book.name,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                        ],
                                        onChanged: (id) {
                                          if (id == null) return;
                                          final book = books.firstWhere(
                                            (item) => item.id == id,
                                          );
                                          _openChapter(book, 1);
                                        },
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: MaterialLocalizations.of(context)
                                          .previousPageTooltip,
                                      onPressed: atStart
                                          ? null
                                          : () => _changeChapter(
                                                books,
                                                selectedBook,
                                                -1,
                                              ),
                                      icon: const Icon(Icons.chevron_left),
                                    ),
                                    SizedBox(
                                      width: 82,
                                      child: DropdownButtonFormField<int>(
                                        key: ValueKey(
                                          'chapter:${selectedBook.id}:$_chapter',
                                        ),
                                        initialValue: _chapter
                                            .clamp(1, selectedBook.chapterCount)
                                            .toInt(),
                                        decoration: const InputDecoration(
                                          labelText: 'Chapter',
                                          contentPadding: EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 8,
                                          ),
                                        ),
                                        items: [
                                          for (var index = 1;
                                              index <=
                                                  selectedBook.chapterCount;
                                              index++)
                                            DropdownMenuItem(
                                              value: index,
                                              child: Text('$index'),
                                            ),
                                        ],
                                        onChanged: (chapter) {
                                          if (chapter != null) {
                                            _openChapter(selectedBook, chapter);
                                          }
                                        },
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: MaterialLocalizations.of(context)
                                          .nextPageTooltip,
                                      onPressed: atEnd
                                          ? null
                                          : () => _changeChapter(
                                                books,
                                                selectedBook,
                                                1,
                                              ),
                                      icon: const Icon(Icons.chevron_right),
                                    ),
                                  ],
                                ),
                              );
                            },
                          )
                        else
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () => setState(() {
                                _isSearching = false;
                                _searchResults = null;
                                _selectedVerseIds = {};
                                _selectionAnchorId = null;
                              }),
                              icon: const Icon(Icons.arrow_back),
                              label: Text(l10n.bible),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: _isSearching
                      ? _searchResults == null
                          ? const Center(child: CircularProgressIndicator())
                          : _verseList(_searchResults!, l10n)
                      : _chapterContent(l10n, translations),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _chapterContent(
    AppLocalizations l10n,
    List<BibleTranslation> translations,
  ) {
    final future = _verses;
    if (future == null) {
      return Center(child: Text(l10n.loading));
    }
    return FutureBuilder<List<BibleVerse>>(
      future: future,
      builder: (context, verseSnapshot) {
        if (verseSnapshot.hasError) {
          return Center(child: Text('${l10n.error}: ${verseSnapshot.error}'));
        }
        if (!verseSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final verses = verseSnapshot.data!;
        final comparisonFuture = _comparisonVerses;
        if (comparisonFuture == null) return _chapterView(verses, l10n);
        return FutureBuilder<List<BibleVerse>>(
          future: comparisonFuture,
          builder: (context, comparisonSnapshot) {
            if (comparisonSnapshot.hasError) {
              return Center(
                child: Text('${l10n.error}: ${comparisonSnapshot.error}'),
              );
            }
            if (!comparisonSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final compareId = _preferences.comparisonTranslationId;
            final compareTranslation = translations.where(
              (translation) => translation.id == compareId,
            );
            final compareName = compareTranslation.isEmpty
                ? compareId ?? ''
                : compareTranslation.first.name;
            final byVerseNumber = alignVersesByNumber(comparisonSnapshot.data!);
            return _chapterView(
              verses,
              l10n,
              comparisonByNumber: byVerseNumber,
              comparisonName: compareName,
            );
          },
        );
      },
    );
  }

  Widget _chapterView(
    List<BibleVerse> verses,
    AppLocalizations l10n, {
    Map<int, BibleVerse> comparisonByNumber = const {},
    String comparisonName = '',
  }) {
    final audioUrl = verses.isEmpty ? null : verses.first.audioUrl;
    final list = _verseList(
      verses,
      l10n,
      comparisonByNumber: comparisonByNumber,
      comparisonName: comparisonName,
    );
    if (audioUrl == null) return list;
    return Column(
      children: [
        _AudioControls(
          player: _audioPlayer,
          isBusy: _audioBusy,
          speed: _playbackSpeed,
          error: _audioError,
          onPlay: () => _playAudio(audioUrl),
          onDownload: () => _downloadAudio(audioUrl),
          onSpeedChanged: (speed) async {
            try {
              await _createAudioService().setSpeed(speed);
              if (mounted) setState(() => _playbackSpeed = speed);
            } catch (error) {
              if (mounted) setState(() => _audioError = error.toString());
            }
          },
        ),
        Expanded(child: list),
      ],
    );
  }

  Widget _verseList(
    List<BibleVerse> verses,
    AppLocalizations l10n, {
    Map<int, BibleVerse> comparisonByNumber = const {},
    String comparisonName = '',
  }) {
    if (verses.isEmpty) return Center(child: Text(l10n.noVerses));
    final selected = _selectedVerses(verses);
    return Column(
      children: [
        if (selected.isNotEmpty)
          Material(
            color: Theme.of(context).colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text('${selected.length}'),
                  ),
                  IconButton(
                    tooltip: l10n.highlightColor,
                    onPressed: () => _chooseHighlightColor(verses),
                    icon: const Icon(Icons.format_color_fill_outlined),
                  ),
                  IconButton(
                    tooltip: l10n.bookmark,
                    onPressed: () => _saveSelectedBookmarks(verses),
                    icon: const Icon(Icons.bookmark_add_outlined),
                  ),
                  IconButton(
                    tooltip: l10n.noteHint,
                    onPressed: () => _saveNote(verses),
                    icon: const Icon(Icons.sticky_note_2_outlined),
                  ),
                  IconButton(
                    tooltip: l10n.copy,
                    onPressed: () => _copySelected(verses),
                    icon: const Icon(Icons.copy),
                  ),
                  IconButton(
                    tooltip: l10n.share,
                    onPressed: () => _shareSelected(verses),
                    icon: const Icon(Icons.share_outlined),
                  ),
                  IconButton(
                    tooltip:
                        MaterialLocalizations.of(context).closeButtonTooltip,
                    onPressed: () => setState(() {
                      _selectionAnchorId = null;
                      _selectedVerseIds = {};
                    }),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
          ),
        if (_preferences.comparisonTranslationId != null &&
            comparisonByNumber.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${l10n.comparisonTranslation}: $comparisonName',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          ),
        Expanded(
          child: ListView.separated(
            padding: EdgeInsets.fromLTRB(
              _preferences.horizontalMargin,
              8,
              _preferences.horizontalMargin,
              24,
            ),
            itemCount: verses.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final verse = verses[index];
              final isSelected = _selectedVerseIds.contains(verse.id);
              final key = _verseKeys.putIfAbsent(verse.id, GlobalKey.new);
              if (_pendingVerseNumber == verse.number &&
                  !_didScrollToRequestedVerse) {
                _didScrollToRequestedVerse = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  final target = key.currentContext;
                  if (target != null) {
                    unawaited(Scrollable.ensureVisible(
                      target,
                      duration: const Duration(milliseconds: 250),
                      alignment: 0.2,
                    ));
                  }
                  _pendingVerseNumber = null;
                });
              }
              final comparison = comparisonByNumber[verse.number];
              final colorScheme = Theme.of(context).colorScheme;
              return Material(
                key: key,
                color: isSelected
                    ? colorScheme.secondaryContainer.withValues(alpha: 0.62)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _selectionAnchorId == null
                      ? _beginSelection(verses, verse)
                      : _extendSelection(verses, verse),
                  onLongPress: () => _beginSelection(verses, verse),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 3, right: 12),
                          child: Column(
                            children: [
                              if (_selectionAnchorId != null)
                                Icon(
                                  isSelected
                                      ? Icons.check_circle
                                      : Icons.circle_outlined,
                                  size: 18,
                                  color: Theme.of(context).colorScheme.primary,
                                )
                              else
                                Text(
                                  '${verse.number}',
                                  style: TextStyle(
                                    color:
                                        Theme.of(context).colorScheme.secondary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                verse.text,
                                style: AppTheme.bibleSerif(
                                  color: colorScheme.onSurface,
                                ).copyWith(
                                  fontSize: _preferences.fontSize,
                                  height: _preferences.lineHeight,
                                ),
                              ),
                              if (comparison != null) ...[
                                const SizedBox(height: 10),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: colorScheme.surfaceContainerLow,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    comparison.text,
                                    style: AppTheme.bibleSerif(
                                      color: colorScheme.onSurface,
                                    ).copyWith(
                                      fontSize: _preferences.fontSize,
                                      height: _preferences.lineHeight,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 4),
                              Text(
                                verse.reference,
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          tooltip:
                              MaterialLocalizations.of(context).showMenuTooltip,
                          onSelected: (action) {
                            switch (action) {
                              case 'bookmark':
                                unawaited(_toggleBookmark(verse));
                                break;
                              case 'highlight':
                                unawaited(_chooseHighlightColor(
                                  verses,
                                  onlyVerse: verse,
                                ));
                                break;
                              case 'note':
                                unawaited(_saveNote(
                                  verses,
                                  onlyVerse: verse,
                                ));
                                break;
                              case 'copy':
                                unawaited(_copyVerse(verse));
                                break;
                            }
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 'bookmark',
                              child: Text(l10n.bookmark),
                            ),
                            PopupMenuItem(
                              value: 'highlight',
                              child: Text(l10n.highlightColor),
                            ),
                            PopupMenuItem(
                              value: 'note',
                              child: Text(l10n.noteHint),
                            ),
                            PopupMenuItem(
                              value: 'copy',
                              child: Text(l10n.copy),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ReaderSlider extends StatelessWidget {
  const _ReaderSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label · ${value.toStringAsFixed(1)}'),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          label: value.toStringAsFixed(1),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

Color _colorFromHex(String hex) =>
    Color(int.parse(hex.substring(1), radix: 16) | 0xFF000000);

class _AudioControls extends StatelessWidget {
  const _AudioControls({
    required this.player,
    required this.isBusy,
    required this.speed,
    required this.error,
    required this.onPlay,
    required this.onDownload,
    required this.onSpeedChanged,
  });

  final AudioPlayer player;
  final bool isBusy;
  final double speed;
  final String? error;
  final Future<void> Function() onPlay;
  final Future<void> Function() onDownload;
  final Future<void> Function(double) onSpeedChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          children: [
            StreamBuilder<PlayerState>(
              stream: player.playerStateStream,
              builder: (context, snapshot) {
                final playing = snapshot.data?.playing ?? false;
                return IconButton(
                  tooltip: playing ? 'Pause' : 'Play',
                  onPressed: () async {
                    if (playing) {
                      await player.pause();
                    } else {
                      await onPlay();
                    }
                  },
                  icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                );
              },
            ),
            const Text('Audio Bible'),
            const Spacer(),
            DropdownButton<double>(
              value: speed,
              underline: const SizedBox.shrink(),
              items: const [
                DropdownMenuItem(value: 0.75, child: Text('0.75×')),
                DropdownMenuItem(value: 1, child: Text('1×')),
                DropdownMenuItem(value: 1.25, child: Text('1.25×')),
                DropdownMenuItem(value: 1.5, child: Text('1.5×')),
              ],
              onChanged: (value) async {
                if (value != null) await onSpeedChanged(value);
              },
            ),
            IconButton(
              tooltip: 'Download for offline',
              onPressed: isBusy ? null : onDownload,
              icon: isBusy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.download_outlined),
            ),
            if (error != null)
              Tooltip(message: error!, child: const Icon(Icons.error_outline)),
          ],
        ),
      ),
    );
  }
}
