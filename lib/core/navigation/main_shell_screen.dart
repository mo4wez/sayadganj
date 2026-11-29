import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/bookmarks/presentation/bookmarks_screen.dart';
import '../../features/dictionary/presentation/dictionary_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../theme/font_family_provider.dart';
import '../theme/theme_appearance_provider.dart';
import '../theme/theme_settings.dart';
import '../../l10n/app_localizations.dart';

class SelectedTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setTab(int index) {
    if (state == index) return;
    state = index;
  }
}

final selectedTabProvider = NotifierProvider<SelectedTabNotifier, int>(
  SelectedTabNotifier.new,
);

class MainShellScreen extends ConsumerWidget {
  const MainShellScreen({super.key});

  static const List<Widget> _screens = [
    DictionaryScreen(),
    BookmarksScreen(),
    SettingsScreen(),
  ];

  static const double _railBreakpoint = 800;
  static const double _extendedRailBreakpoint = 1120;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(selectedTabProvider);
    final selectedFont = ref.watch(fontFamilyProvider);
    final appearance = ref.watch(themeAppearanceProvider);
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isFloating = appearance.bottomBarStyle == BottomBarStyle.floating;

    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= _railBreakpoint;
    final isExtended = width >= _extendedRailBreakpoint;

    final content = IndexedStack(index: currentIndex, children: _screens);

    if (useRail) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              extended: isExtended,
              minWidth: 76,
              minExtendedWidth: 210,
              selectedIndex: currentIndex,
              onDestinationSelected: (index) =>
                  ref.read(selectedTabProvider.notifier).setTab(index),
              backgroundColor: colorScheme.surface,
              indicatorColor: colorScheme.secondary,
              indicatorShape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              labelType: isExtended
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.selected,
              selectedIconTheme: IconThemeData(
                color: colorScheme.primary,
                size: 22,
              ),
              unselectedIconTheme: IconThemeData(
                color: colorScheme.onSurfaceVariant,
                size: 21,
              ),
              selectedLabelTextStyle: TextStyle(
                fontFamily: selectedFont.fontFamily,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: colorScheme.primary,
              ),
              unselectedLabelTextStyle: TextStyle(
                fontFamily: selectedFont.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: colorScheme.onSurfaceVariant,
              ),
              leading: Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 20),
                child: isExtended
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: colorScheme.secondary,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              LucideIcons.bookOpen,
                              size: 20,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'سیدگنج',
                            style: TextStyle(
                              fontFamily: selectedFont.fontFamily,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ],
                      )
                    : Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colorScheme.secondary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          LucideIcons.bookOpen,
                          size: 20,
                          color: colorScheme.primary,
                        ),
                      ),
              ),
              destinations: [
                NavigationRailDestination(
                  icon: const Icon(LucideIcons.bookOpen),
                  label: Text(l10n.dictionaryTab),
                ),
                NavigationRailDestination(
                  icon: const Icon(LucideIcons.bookmark),
                  label: Text(l10n.bookmarksTab),
                ),
                NavigationRailDestination(
                  icon: const Icon(LucideIcons.settings),
                  label: Text(l10n.settingsTitle),
                ),
              ],
            ),
            VerticalDivider(thickness: 1, width: 1, color: colorScheme.outline),
            Expanded(child: content),
          ],
        ),
      );
    }

    final navBar = FittedBox(
      fit: BoxFit.scaleDown,
      child: GNav(
        selectedIndex: currentIndex,
        onTabChange: (index) =>
            ref.read(selectedTabProvider.notifier).setTab(index),
        gap: 6,
        iconSize: 21,
        padding: EdgeInsets.symmetric(
          horizontal: isFloating ? 16 : 18,
          vertical: isFloating ? 10 : 12,
        ),
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        color: colorScheme.onSurfaceVariant,
        activeColor: colorScheme.primary,
        tabBackgroundColor: colorScheme.secondary,
        tabBorderRadius: 100,
        textStyle: TextStyle(
          fontFamily: selectedFont.fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: colorScheme.primary,
        ),
        tabs: [
          GButton(icon: LucideIcons.bookOpen, text: l10n.dictionaryTab),
          GButton(icon: LucideIcons.bookmark, text: l10n.bookmarksTab),
          GButton(icon: LucideIcons.settings, text: l10n.settingsTitle),
        ],
      ),
    );

    return Scaffold(
      extendBody: isFloating,
      body: content,
      bottomNavigationBar: isFloating
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                          color: colorScheme.outline,
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.12),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: navBar,
                    ),
                  ),
                ),
              ),
            )
          : Container(
              decoration: BoxDecoration(
                color: colorScheme.surface,
                border: Border(
                  top: BorderSide(color: colorScheme.outline, width: 1),
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: navBar,
                ),
              ),
            ),
    );
  }
}
