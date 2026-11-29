import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/widgets/responsive_center.dart';
import '../../bookmarks/providers/bookmarks_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../providers/dictionary_providers.dart';
import '../../../l10n/app_localizations.dart';
import './widgets/cross_reference_section.dart';
import 'widgets/notations/entry_notations_section.dart';
import 'widgets/activity/record_word_view_tracker.dart';
import 'widgets/definition/structured_definition_card.dart';

class WordDetailScreen extends ConsumerStatefulWidget {
  final int wordId;

  const WordDetailScreen({super.key, required this.wordId});

  @override
  ConsumerState<WordDetailScreen> createState() => _WordDetailScreenState();
}

class _WordDetailScreenState extends ConsumerState<WordDetailScreen> {
  final ScrollController _scrollController = ScrollController();
  final FocusNode _screenFocusNode = FocusNode();
  bool _showScrollToTop = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final shouldShow =
        _scrollController.hasClients && _scrollController.offset > 300;
    if (shouldShow != _showScrollToTop) {
      setState(() => _showScrollToTop = shouldShow);
    }
  }

  void _handleEscape() {
    final primaryFocus = FocusManager.instance.primaryFocus;
    if (primaryFocus != null && primaryFocus != _screenFocusNode) {
      primaryFocus.unfocus();
      _screenFocusNode.requestFocus();
      return;
    }
    Navigator.of(context).maybePop();
  }

  void _showSnack(BuildContext context, String message, bool isWide) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        width: isWide ? 360 : null,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _screenFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wordAsync = ref.watch(wordDetailProvider(widget.wordId));
    final isSaved = ref.watch(isBookmarkedProvider(widget.wordId));
    final fontScale = ref.watch(fontScaleProvider);
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isWide = MediaQuery.sizeOf(context).width >= 800;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): _handleEscape,
      },
      child: Focus(
        focusNode: _screenFocusNode,
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            title: Text(l10n.wordDetailTitle),
            actions: [
              wordAsync.maybeWhen(
                data: (word) => word == null
                    ? const SizedBox.shrink()
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: isSaved
                                ? l10n.removeBookmarkTooltip
                                : l10n.addBookmarkTooltip,
                            icon: Icon(
                              isSaved
                                  ? LucideIcons.bookmarkCheck
                                  : LucideIcons.bookmark,
                              size: 21,
                              color: isSaved ? colorScheme.primary : null,
                            ),
                            onPressed: () async {
                              final added = await ref
                                  .read(bookmarkControllerProvider.notifier)
                                  .toggle(word);
                              if (!context.mounted) return;
                              _showSnack(
                                context,
                                added
                                    ? l10n.wordBookmarkedSnack
                                    : l10n.wordUnbookmarkedSnack,
                                isWide,
                              );
                            },
                          ),
                          IconButton(
                            tooltip: l10n.copyTooltip,
                            icon: const Icon(LucideIcons.copy, size: 20),
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(
                                  text:
                                      '${word.fullWordWithSymbols}\n${word.definition}',
                                ),
                              );
                              _showSnack(
                                context,
                                l10n.wordAndMeaningCopiedSnack,
                                isWide,
                              );
                            },
                          ),
                          IconButton(
                            tooltip: l10n.shareTooltip,
                            icon: const Icon(LucideIcons.share2, size: 20),
                            onPressed: () {
                              final headword =
                                  word.fullWordWithSymbols.isNotEmpty
                                  ? word.fullWordWithSymbols
                                  : word.fullWord;
                              SharePlus.instance.share(
                                ShareParams(
                                  text:
                                      '$headword\n\n${word.definition}\n\n${l10n.shareFooterSignature}',
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                orElse: () => const SizedBox.shrink(),
              ),
              const SizedBox(width: 8),
            ],
          ),
          floatingActionButton: _showScrollToTop
              ? FloatingActionButton.small(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    _scrollController.animateTo(
                      0,
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOutCubic,
                    );
                  },
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  child: const Icon(LucideIcons.arrowUp, size: 18),
                )
              : null,
          body: wordAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) =>
                Center(child: Text(l10n.errorOccurredWithDetail('$err'))),
            data: (word) {
              if (word == null) {
                return Center(child: Text(l10n.wordNotFoundTitle));
              }

              final hasSymbols =
                  word.fullWordWithSymbols.isNotEmpty &&
                  word.fullWordWithSymbols != word.fullWord;

              return RecordWordViewTracker(
                word: word,
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 24 : 16,
                    vertical: isWide ? 20 : 16,
                  ),
                  child: ResponsiveCenter(
                    maxWidth: 840,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  word.fullWordWithSymbols.isNotEmpty
                                      ? word.fullWordWithSymbols
                                      : word.fullWord,
                                  style: theme.textTheme.headlineMedium
                                      ?.copyWith(color: colorScheme.primary),
                                ),
                                if (hasSymbols) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colorScheme.secondary,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      l10n.plainSpellingLabel(word.fullWord),
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: colorScheme.primary,
                                          ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        StructuredDefinitionCard(
                          headword: word.fullWord,
                          definition: word.definition,
                          fontScale: fontScale,
                        ),
                        CrossReferenceSection(definition: word.definition),
                        EntryNotationsSection(
                          headword: word.fullWordWithSymbols.isNotEmpty
                              ? word.fullWordWithSymbols
                              : word.fullWord,
                          definition: word.definition,
                        ),
                        const SizedBox(height: 48),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
