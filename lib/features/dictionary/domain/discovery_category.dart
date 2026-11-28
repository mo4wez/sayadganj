import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:sayadganj/l10n/app_localizations.dart';

enum DiscoveryCategory {
  richDefinitions(icon: LucideIcons.scrollText, supportsRefresh: false),
  vocalizedWords(icon: LucideIcons.sparkles, supportsRefresh: true),
  proverbsAndSources(icon: LucideIcons.feather, supportsRefresh: false),
  pastWeekWords(icon: LucideIcons.calendarDays, supportsRefresh: false);

  final IconData icon;
  final bool supportsRefresh;

  const DiscoveryCategory({required this.icon, required this.supportsRefresh});

  String title(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return switch (this) {
      DiscoveryCategory.richDefinitions => l10n.discoveryRichDefinitionsTitle,
      DiscoveryCategory.vocalizedWords => l10n.discoveryVocalizedWordsTitle,
      DiscoveryCategory.proverbsAndSources =>
        l10n.discoveryProverbsAndSourcesTitle,
      DiscoveryCategory.pastWeekWords => l10n.discoveryPastWeekWordsTitle,
    };
  }

  String subtitle(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return switch (this) {
      DiscoveryCategory.richDefinitions =>
        l10n.discoveryRichDefinitionsSubtitle,
      DiscoveryCategory.vocalizedWords => l10n.discoveryVocalizedWordsSubtitle,
      DiscoveryCategory.proverbsAndSources =>
        l10n.discoveryProverbsAndSourcesSubtitle,
      DiscoveryCategory.pastWeekWords => l10n.discoveryPastWeekWordsSubtitle,
    };
  }
}
