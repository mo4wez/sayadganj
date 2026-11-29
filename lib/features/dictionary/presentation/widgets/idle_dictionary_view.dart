import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'activity/reading_streak_card.dart';
import 'discovery/editorial_discovery_grid.dart';
import 'flashcards/flashcard_deck_section.dart';
import 'quiz/daily_quiz_card.dart';
import 'word_of_the_day_card.dart';
import '../../../../l10n/app_localizations.dart';

class IdleDictionaryView extends StatelessWidget {
  final AsyncValue<List<String>> recentAsync;
  final ValueChanged<String> onSelectTerm;
  final ValueChanged<String> onRemoveTerm;
  final VoidCallback onClearAll;

  const IdleDictionaryView({
    super.key,
    required this.recentAsync,
    required this.onSelectTerm,
    required this.onRemoveTerm,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final recents = recentAsync.maybeWhen(
      data: (list) => list,
      orElse: () => const <String>[],
    );
    final isDesktop = MediaQuery.sizeOf(context).width >= 800;
    final horizontalPad = isDesktop ? 24.0 : 16.0;
    final bottomPad = isDesktop ? 32.0 : 24.0 + bottomInset;

    return CustomScrollView(
      slivers: [
        SliverOverlapInjector(
          handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            horizontalPad,
            isDesktop ? 8 : 4,
            horizontalPad,
            bottomPad,
          ),
          sliver: SliverList.list(
            children: [
              const WordOfTheDayCard(),
              const SizedBox(height: 16),
              const ReadingStreakCard(),
              const SizedBox(height: 18),
              const EditorialDiscoveryGrid(),
              const SizedBox(height: 18),
              const FlashcardDeckSection(),
              if (recents.isNotEmpty) ...[
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          LucideIcons.history,
                          size: 16,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          l10n.recentSearchesTitle,
                          style: theme.textTheme.labelMedium,
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: onClearAll,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: colorScheme.primary,
                      ),
                      child: Text(l10n.clearHistoryShort),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: recents.map((term) {
                    return InputChip(
                      label: Text(term),
                      onPressed: () => onSelectTerm(term),
                      onDeleted: () => onRemoveTerm(term),
                      deleteIcon: const Icon(LucideIcons.x, size: 14),
                      backgroundColor: colorScheme.surface,
                      side: BorderSide(color: colorScheme.outline),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(100),
                      ),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 18),
              const DailyQuizCard(),
            ],
          ),
        ),
      ],
    );
  }
}
