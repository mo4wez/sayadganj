import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../domain/discovery_category.dart';
import '../../discovery_collection_screen.dart';
import '../../../../../l10n/app_localizations.dart';
import 'discovery_category_card.dart';

class EditorialDiscoveryGrid extends StatelessWidget {
  const EditorialDiscoveryGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(LucideIcons.compass, size: 16, color: colorScheme.primary),
            const SizedBox(width: 6),
            Text(
              AppLocalizations.of(context).curatedWords,
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 720;
            return GridView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: DiscoveryCategory.values.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: isWide ? 4 : 2,
                mainAxisSpacing: isWide ? 12 : 10,
                crossAxisSpacing: isWide ? 12 : 10,
                mainAxisExtent: isWide ? 132 : 124,
              ),
              itemBuilder: (context, index) {
                final category = DiscoveryCategory.values[index];
                return DiscoveryCategoryCard(
                  category: category,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            DiscoveryCollectionScreen(category: category),
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ],
    ).animate().fadeIn(duration: 240.ms).slideY(begin: 0.03, end: 0);
  }
}
