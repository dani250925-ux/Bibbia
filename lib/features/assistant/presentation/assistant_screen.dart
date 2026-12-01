import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../core/providers.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/assistant_conversation.dart';

class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _questionController = TextEditingController();
  final _speech = SpeechToText();
  bool _isSending = false;
  bool _isListening = false;

  @override
  void dispose() {
    _questionController.dispose();
    unawaited(_speech.stop());
    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
      return;
    }
    try {
      final localeId = Localizations.localeOf(context).toLanguageTag();
      final available = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' && mounted) {
            setState(() => _isListening = false);
          }
        },
        onError: (error) {
          if (mounted) {
            setState(() => _isListening = false);
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(error.errorMsg)));
          }
        },
      );
      if (!available) {
        throw StateError('Speech recognition is not available on this device.');
      }
      await _speech.listen(
        listenOptions: SpeechListenOptions(localeId: localeId),
        onResult: (result) {
          _questionController.text = result.recognizedWords;
          _questionController.selection = TextSelection.collapsed(
            offset: _questionController.text.length,
          );
        },
      );
      if (mounted) setState(() => _isListening = true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _send() async {
    final question = _questionController.text.trim();
    if (question.isEmpty || _isSending) return;
    if (FirebaseAuth.instance.currentUser == null) {
      context.go('/login');
      return;
    }
    setState(() => _isSending = true);
    _questionController.clear();
    try {
      await ref.read(assistantRepositoryProvider).ask(
            question,
            Localizations.localeOf(context).languageCode,
          );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authStateChangesProvider).valueOrNull;
    final historyStream = ref.watch(assistantRepositoryProvider).watchHistory();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.assistant)),
      body: Column(
        children: [
          Expanded(
            child: user == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome,
                              size: 44,
                              color: Theme.of(context).colorScheme.secondary),
                          const SizedBox(height: 16),
                          Text(l10n.askAnything,
                              style: Theme.of(context).textTheme.titleLarge,
                              textAlign: TextAlign.center),
                          const SizedBox(height: 8),
                          Text(l10n.welcome, textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: () => context.go('/login'),
                            child: Text(l10n.signIn),
                          ),
                        ],
                      ),
                    ),
                  )
                : StreamBuilder<List<AssistantConversation>>(
                    stream: historyStream,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(
                          child: Text('${l10n.error}: ${snapshot.error}'),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final entries =
                          snapshot.data!.reversed.toList(growable: false);
                      if (entries.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Text(l10n.askAnything,
                                textAlign: TextAlign.center),
                          ),
                        );
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: entries.length,
                        itemBuilder: (context, index) =>
                            _MessageBubble(entry: entries[index]),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton.filledTonal(
                    tooltip: 'Voice question',
                    onPressed: _toggleListening,
                    icon: Icon(_isListening ? Icons.mic : Icons.mic_none),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _questionController,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(hintText: l10n.questionHint),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _isSending ? null : _send,
                    icon: _isSending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                    tooltip: l10n.sendQuestion,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.entry});

  final AssistantConversation entry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 320),
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              entry.question,
              style: TextStyle(color: colors.onPrimary),
            ),
          ),
        ),
        if (entry.status == 'completed' && entry.answer != null)
          Card(
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.answer!),
                  if (entry.citations.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final citation in entry.citations)
                          Chip(
                            avatar: const Icon(Icons.menu_book, size: 16),
                            label: Text(citation),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          )
        else if (entry.status == 'failed')
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              entry.error ?? 'The assistant could not answer this question.',
              style: TextStyle(color: colors.error),
            ),
          )
        else
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: LinearProgressIndicator(),
          ),
      ],
    );
  }
}
