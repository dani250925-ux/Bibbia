import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import '../../../core/providers.dart';
import '../../../core/services/audio_bible_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/bible_book.dart';
import '../domain/bible_translation.dart';
import '../domain/bible_verse.dart';

class BibleScreen extends ConsumerStatefulWidget {
  const BibleScreen({super.key});

  @override
  ConsumerState<BibleScreen> createState() => _BibleScreenState();
}

class _BibleScreenState extends ConsumerState<BibleScreen> {
  final _searchController = TextEditingController();
  late final AudioBibleService _audioService;
  String? _translationId;
  String? _bookId;
  int _chapter = 1;
  Future<List<BibleVerse>>? _verses;
  List<BibleVerse>? _searchResults;
  bool _isSearching = false;
  bool _audioBusy = false;
  double _playbackSpeed = 1;
  String? _offlineAudioPath;
  String? _audioError;

  @override
  void initState() {
    super.initState();
    _audioService = AudioBibleService(FirebaseStorage.instance, AudioPlayer());
  }

  @override
  void dispose() {
    _searchController.dispose();
    unawaited(_audioService.dispose());
    super.dispose();
  }

  void _openChapter(BibleBook book, int chapter) {
    final translationId = _translationId;
    if (translationId == null) return;
    setState(() {
      _bookId = book.id;
      _chapter = chapter;
      _isSearching = false;
      _searchResults = null;
      _offlineAudioPath = null;
      _verses = ref
          .read(bibleRepositoryProvider)
          .getChapter(translationId, book.id, chapter);
    });
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      unawaited(_saveReadingPosition(book.id, chapter));
    }
  }

  Future<void> _saveReadingPosition(String bookId, int chapter) async {
    try {
      await ref
          .read(userDataRepositoryProvider)
          .saveReadingPosition(bookId, chapter);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _search() async {
    final query = _searchController.text.trim();
    final translationId = _translationId;
    if (query.isEmpty || translationId == null) return;
    setState(() {
      _isSearching = true;
      _searchResults = null;
    });
    try {
      final results =
          await ref.read(bibleRepositoryProvider).search(translationId, query);
      if (mounted) setState(() => _searchResults = results);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    }
  }

  Future<void> _ensureSignedIn() async {
    if (FirebaseAuth.instance.currentUser != null) return;
    final shouldSignIn = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context).signIn),
        content: const Text('Sign in to save your personal Bible notes.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppLocalizations.of(context).signIn),
          ),
        ],
      ),
    );
    if (shouldSignIn == true && mounted) context.go('/login');
  }

  Future<void> _saveNote(BibleVerse verse) async {
    if (FirebaseAuth.instance.currentUser == null) {
      await _ensureSignedIn();
      return;
    }
    final controller = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(verse.reference),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 4,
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
    try {
      await ref.read(userDataRepositoryProvider).saveNote(verse, note);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _saveVerse(BibleVerse verse, {required bool highlight}) async {
    if (FirebaseAuth.instance.currentUser == null) {
      await _ensureSignedIn();
      return;
    }
    try {
      final repository = ref.read(userDataRepositoryProvider);
      if (highlight) {
        await repository.toggleHighlight(verse);
      } else {
        await repository.toggleSavedVerse(verse);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              highlight
                  ? 'Highlight updated'
                  : AppLocalizations.of(context).savedVerses,
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _downloadAudio(String url) async {
    setState(() {
      _audioBusy = true;
      _audioError = null;
    });
    try {
      final safeName = '${_bookId ?? 'chapter'}_$_chapter.mp3';
      final filePath = await _audioService.downloadForOffline(url, safeName);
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

  Future<void> _playAudio(String url) {
    final offlinePath = _offlineAudioPath;
    return offlinePath == null
        ? _audioService.play(url)
        : _audioService.playOffline(offlinePath);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final repository = ref.watch(bibleRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.bible)),
      body: StreamBuilder<List<BibleTranslation>>(
        stream: repository.watchTranslations(),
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
          final requestedTranslation =
              GoRouterState.of(context).uri.queryParameters['translation'];
          final translationId = _translationId;
          if (translationId == null ||
              !translations.any(
                (translation) => translation.id == translationId,
              )) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              final currentTranslationId = _translationId;
              if (currentTranslationId == null ||
                  !translations.any(
                    (translation) => translation.id == currentTranslationId,
                  )) {
                final requestedTranslations = translations.where(
                  (translation) => translation.id == requestedTranslation,
                );
                setState(() {
                  _translationId = requestedTranslations.isEmpty
                      ? translations.first.id
                      : requestedTranslations.first.id;
                  _bookId = null;
                  _chapter = 1;
                  _verses = null;
                  _isSearching = false;
                  _searchResults = null;
                });
              }
            });
            return const Center(child: CircularProgressIndicator());
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: DropdownButtonFormField<String>(
                  key: ValueKey(translationId),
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
                      _chapter = 1;
                      _verses = null;
                      _isSearching = false;
                      _searchResults = null;
                    });
                  },
                ),
              ),
              Expanded(
                child: StreamBuilder<List<BibleBook>>(
                  stream: repository.watchBooks(translationId),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                          child: Text('${l10n.error}: ${snapshot.error}'));
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final books = snapshot.data!;
                    if (books.isEmpty) {
                      return Center(child: Text(l10n.noVerses));
                    }
                    if (_bookId == null) {
                      final query =
                          GoRouterState.of(context).uri.queryParameters;
                      final requestedBook = query['book'];
                      final requestedChapter =
                          int.tryParse(query['chapter'] ?? '') ?? 1;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted &&
                            _translationId == translationId &&
                            _bookId == null) {
                          final matchingBooks =
                              books.where((book) => book.id == requestedBook);
                          final book = matchingBooks.isEmpty
                              ? books.first
                              : matchingBooks.first;
                          _openChapter(
                            book,
                            matchingBooks.isEmpty
                                ? 1
                                : requestedChapter
                                    .clamp(1, book.chapterCount)
                                    .toInt(),
                          );
                        }
                      });
                    }
                    final selectedBook = books.firstWhere(
                      (book) => book.id == _bookId,
                      orElse: () => books.first,
                    );
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                          child: Column(
                            children: [
                              TextField(
                                controller: _searchController,
                                textInputAction: TextInputAction.search,
                                onSubmitted: (_) => _search(),
                                decoration: InputDecoration(
                                  hintText: l10n.searchBible,
                                  prefixIcon: const Icon(Icons.search),
                                  suffixIcon: IconButton(
                                    onPressed: _search,
                                    icon: const Icon(Icons.arrow_forward),
                                  ),
                                ),
                              ),
                              if (!_isSearching) ...[
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: DropdownButtonFormField<String>(
                                        key: ValueKey(selectedBook.id),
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
                                              child: Text(book.name,
                                                  overflow:
                                                      TextOverflow.ellipsis),
                                            ),
                                        ],
                                        onChanged: (id) {
                                          if (id == null) return;
                                          final book = books.firstWhere(
                                              (item) => item.id == id);
                                          _openChapter(book, 1);
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    SizedBox(
                                      width: 110,
                                      child: DropdownButtonFormField<int>(
                                        key: ValueKey(
                                          '${selectedBook.id}-$_chapter',
                                        ),
                                        initialValue: _chapter
                                            .clamp(
                                              1,
                                              selectedBook.chapterCount,
                                            )
                                            .toInt(),
                                        decoration: const InputDecoration(
                                          labelText: 'Chapter',
                                          contentPadding: EdgeInsets.symmetric(
                                            horizontal: 12,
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
                                  ],
                                ),
                              ],
                              if (_isSearching)
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton.icon(
                                    onPressed: () => setState(() {
                                      _isSearching = false;
                                      _searchResults = null;
                                    }),
                                    icon: const Icon(Icons.arrow_back),
                                    label: Text(l10n.bible),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: _isSearching
                              ? _searchResults == null
                                  ? const Center(
                                      child: CircularProgressIndicator())
                                  : _verseList(_searchResults!, l10n)
                              : FutureBuilder<List<BibleVerse>>(
                                  future: _verses,
                                  builder: (context, verseSnapshot) {
                                    if (verseSnapshot.hasError) {
                                      return Center(
                                        child: Text(
                                            '${l10n.error}: ${verseSnapshot.error}'),
                                      );
                                    }
                                    if (!verseSnapshot.hasData) {
                                      return const Center(
                                          child: CircularProgressIndicator());
                                    }
                                    final verses = verseSnapshot.data!;
                                    return Column(
                                      children: [
                                        if (verses.isNotEmpty &&
                                            verses.first.audioUrl != null)
                                          _AudioControls(
                                            player: _audioService.player,
                                            isBusy: _audioBusy,
                                            error: _audioError,
                                            speed: _playbackSpeed,
                                            onPlay: () async {
                                              try {
                                                await _playAudio(
                                                    verses.first.audioUrl!);
                                              } catch (error) {
                                                if (mounted) {
                                                  setState(() => _audioError =
                                                      error.toString());
                                                }
                                              }
                                            },
                                            onDownload: () => _downloadAudio(
                                                verses.first.audioUrl!),
                                            onSpeedChanged: (speed) async {
                                              await _audioService
                                                  .setSpeed(speed);
                                              if (mounted) {
                                                setState(() =>
                                                    _playbackSpeed = speed);
                                              }
                                            },
                                          ),
                                        Expanded(
                                            child: _verseList(verses, l10n)),
                                      ],
                                    );
                                  },
                                ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _verseList(List<BibleVerse> verses, AppLocalizations l10n) {
    if (verses.isEmpty) return Center(child: Text(l10n.noVerses));
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: verses.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final verse = verses[index];
        return Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2, right: 12),
                  child: Text(
                    '${verse.number}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.secondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        verse.text,
                        style: AppTheme.bibleSerif(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        verse.reference,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: MaterialLocalizations.of(context).showMenuTooltip,
                  onSelected: (action) {
                    switch (action) {
                      case 'save':
                        unawaited(_saveVerse(verse, highlight: false));
                        break;
                      case 'highlight':
                        unawaited(_saveVerse(verse, highlight: true));
                        break;
                      case 'note':
                        unawaited(_saveNote(verse));
                        break;
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'save',
                      child: Text(l10n.savedVerses),
                    ),
                    const PopupMenuItem(
                      value: 'highlight',
                      child: Text('Highlight'),
                    ),
                    PopupMenuItem(
                      value: 'note',
                      child: Text(l10n.noteHint),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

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
              onPressed: isBusy ? null : () => onDownload(),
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
