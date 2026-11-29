import 'dart:ui';

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(selectedTabProvider);
    final selectedFont = ref.watch(fontFamilyProvider);
    final appearance = ref.watch(themeAppearanceProvider);
    final l10n = AppLocalizations.of(context);
    final isFloating = appearance.bottomBarStyle == BottomBarStyle.floating;

    final items = [
      _NavTabItem(icon: LucideIcons.bookOpen, label: l10n.dictionaryTab),
      _NavTabItem(icon: LucideIcons.bookmark, label: l10n.bookmarksTab),
      _NavTabItem(icon: LucideIcons.settings, label: l10n.settingsTitle),
    ];

    return Scaffold(
      extendBody: isFloating,
      body: Stack(
        fit: StackFit.expand,
        children: List.generate(_screens.length, (index) {
          final isActive = index == currentIndex;
          return _AnimatedKeepAliveTab(
            isActive: isActive,
            child: _screens[index],
          );
        }),
      ),
      bottomNavigationBar: _LiquidSpringNavBar(
        items: items,
        currentIndex: currentIndex,
        isFloating: isFloating,
        fontFamily: selectedFont.fontFamily,
        onSelected: (index) {
          if (index == currentIndex) return;
          HapticFeedback.selectionClick();
          ref.read(selectedTabProvider.notifier).setTab(index);
        },
      ),
    );
  }
}

class _AnimatedKeepAliveTab extends StatelessWidget {
  final bool isActive;
  final Widget child;

  const _AnimatedKeepAliveTab({required this.isActive, required this.child});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !isActive,
      child: AnimatedOpacity(
        opacity: isActive ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        child: AnimatedScale(
          scale: isActive ? 1.0 : 0.985,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          child: TickerMode(enabled: isActive, child: child),
        ),
      ),
    );
  }
}

class _NavTabItem {
  final IconData icon;
  final String label;

  const _NavTabItem({required this.icon, required this.label});
}

class _LiquidSpringNavBar extends StatefulWidget {
  final List<_NavTabItem> items;
  final int currentIndex;
  final bool isFloating;
  final String? fontFamily;
  final ValueChanged<int> onSelected;

  const _LiquidSpringNavBar({
    required this.items,
    required this.currentIndex,
    required this.isFloating,
    required this.fontFamily,
    required this.onSelected,
  });

  @override
  State<_LiquidSpringNavBar> createState() => _LiquidSpringNavBarState();
}

class _LiquidSpringNavBarState extends State<_LiquidSpringNavBar>
    with TickerProviderStateMixin {
  late final AnimationController _slideController;
  late final AnimationController _pressController;
  bool _isDragging = false;
  int _lastHapticSlot = 0;

  // Smooth, bouncy liquid spring
  static const _spring = SpringDescription(
    mass: 1.0,
    stiffness: 270.0,
    damping: 18.0,
  );

  @override
  void initState() {
    super.initState();
    _lastHapticSlot = widget.currentIndex;
    _slideController = AnimationController.unbounded(
      vsync: this,
      value: widget.currentIndex.toDouble(),
    );
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
  }

  @override
  void didUpdateWidget(covariant _LiquidSpringNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex && !_isDragging) {
      _animateToIndex(widget.currentIndex);
    }
  }

  void _animateToIndex(int targetIndex, {double velocity = 0.0}) {
    final simulation = SpringSimulation(
      _spring,
      _slideController.value,
      targetIndex.toDouble(),
      velocity,
    );
    _slideController.animateWith(simulation);
  }

  void _handleDragStart(DragStartDetails details) {
    setState(() => _isDragging = true);
    _pressController.forward();
    _slideController.stop();
  }

  void _handleDragUpdate(
    DragUpdateDetails details,
    double totalWidth,
    bool isRtl,
  ) {
    final count = widget.items.length;
    if (count <= 1 || totalWidth <= 0) return;

    final itemWidth = totalWidth / count;
    final visualPos = ((details.localPosition.dx / itemWidth) - 0.5).clamp(
      0.0,
      (count - 1).toDouble(),
    );
    final logicalPos = isRtl ? (count - 1) - visualPos : visualPos;

    _slideController.value = logicalPos;

    final nearest = logicalPos.round().clamp(0, count - 1);
    if (nearest != _lastHapticSlot) {
      _lastHapticSlot = nearest;
      HapticFeedback.selectionClick();
    }
  }

  void _handleDragEnd(DragEndDetails details, double totalWidth, bool isRtl) {
    final count = widget.items.length;
    final itemWidth = totalWidth / count;
    final targetIndex = _slideController.value.round().clamp(0, count - 1);

    final rawVx = details.primaryVelocity ?? 0.0;
    final velocityInSlots =
        (isRtl ? -rawVx : rawVx) / (itemWidth > 0 ? itemWidth : 100);

    setState(() => _isDragging = false);
    _pressController.reverse();

    _animateToIndex(targetIndex, velocity: velocityInSlots.clamp(-7.0, 7.0));
    widget.onSelected(targetIndex);
  }

  void _handleDragCancel() {
    setState(() => _isDragging = false);
    _pressController.reverse();
    _animateToIndex(widget.currentIndex);
  }

  @override
  void dispose() {
    _slideController.dispose();
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    // Lighter frosted tint for dark mode, clean airy pastel for light mode
    final darkBubbleTint = Color.lerp(colorScheme.primary, Colors.white, 0.45)!;

    final interactiveTrack = LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final count = widget.items.length;
        final itemWidth = totalWidth / count;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: _handleDragStart,
          onHorizontalDragUpdate: (d) =>
              _handleDragUpdate(d, totalWidth, isRtl),
          onHorizontalDragEnd: (d) => _handleDragEnd(d, totalWidth, isRtl),
          onHorizontalDragCancel: _handleDragCancel,
          child: SizedBox(
            height: 46,
            child: AnimatedBuilder(
              animation: Listenable.merge([_slideController, _pressController]),
              builder: (context, _) {
                final rawPos = _slideController.value;
                final pos = rawPos.clamp(0.0, (count - 1).toDouble());
                final overshoot = (rawPos - pos).abs();
                final pressT = Curves.easeOutCubic.transform(
                  _pressController.value,
                );

                // Subtle liquid stretch during fast glide & elastic squash at edges
                final velocityStretch =
                    (_slideController.velocity.abs() * 0.011).clamp(0.0, 0.085);
                final edgeSquash = (overshoot * 0.22).clamp(0.0, 0.075);

                final scaleX =
                    1.0 + (0.04 * pressT) + velocityStretch - edgeSquash;
                final scaleY =
                    1.0 +
                    (0.03 * pressT) -
                    (velocityStretch * 0.45) +
                    (edgeSquash * 0.5);

                final visualPos = isRtl ? (count - 1) - pos : pos;
                final pillLeft = visualPos * itemWidth;

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Sliding liquid-glass capsule indicator
                    Positioned(
                      left: pillLeft,
                      top: 0,
                      bottom: 0,
                      width: itemWidth,
                      child: Transform.scale(
                        scaleX: scaleX,
                        scaleY: scaleY,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(100),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: isDark
                                  ? [
                                      darkBubbleTint.withValues(
                                        alpha: 0.24 + (0.08 * pressT),
                                      ),
                                      darkBubbleTint.withValues(
                                        alpha: 0.13 + (0.05 * pressT),
                                      ),
                                    ]
                                  : [
                                      colorScheme.primary.withValues(
                                        alpha: 0.14 + (0.06 * pressT),
                                      ),
                                      colorScheme.primary.withValues(
                                        alpha: 0.08 + (0.04 * pressT),
                                      ),
                                    ],
                            ),
                            border: Border.all(
                              color: isDark
                                  ? Colors.white.withValues(
                                      alpha: 0.20 + (0.12 * pressT),
                                    )
                                  : colorScheme.primary.withValues(
                                      alpha: 0.22 + (0.12 * pressT),
                                    ),
                              width: 1,
                            ),
                            boxShadow: isDark
                                ? [
                                    BoxShadow(
                                      color: darkBubbleTint.withValues(
                                        alpha: 0.14 + (0.08 * pressT),
                                      ),
                                      blurRadius: 10 + (5 * pressT),
                                      spreadRadius: -2,
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                      ),
                    ),

                    // Tab icons + labels with proximity color morphing
                    Row(
                      children: List.generate(count, (index) {
                        final item = widget.items[index];
                        final proximity = (1.0 - (pos - index).abs()).clamp(
                          0.0,
                          1.0,
                        );
                        final activeColor = Color.lerp(
                          colorScheme.onSurfaceVariant,
                          colorScheme.primary,
                          proximity,
                        )!;

                        return Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(100),
                            splashColor: colorScheme.primary.withValues(
                              alpha: 0.08,
                            ),
                            highlightColor: Colors.transparent,
                            onTap: () {
                              _lastHapticSlot = index;
                              widget.onSelected(index);
                            },
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Transform.translate(
                                      offset: Offset(0, -1.0 * proximity),
                                      child: Transform.scale(
                                        scale: 1.0 + (0.08 * proximity),
                                        child: Icon(
                                          item.icon,
                                          size: 19,
                                          color: activeColor,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: widget.fontFamily,
                                        fontSize: 10.5,
                                        height: 1.15,
                                        fontWeight: proximity > 0.5
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: activeColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );

    if (widget.isFloating) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(100),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.38 : 0.09),
                  blurRadius: isDark ? 20 : 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(100),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(100),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isDark
                          ? [
                              colorScheme.surface.withValues(alpha: 0.84),
                              colorScheme.surface.withValues(alpha: 0.74),
                            ]
                          : [
                              Colors.white.withValues(alpha: 0.90),
                              Colors.white.withValues(alpha: 0.82),
                            ],
                    ),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.11)
                          : Colors.black.withValues(alpha: 0.08),
                      width: 1,
                    ),
                  ),
                  child: interactiveTrack,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: isDark ? colorScheme.surface : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark
                ? colorScheme.outline.withValues(alpha: 0.65)
                : Colors.black.withValues(alpha: 0.08),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: interactiveTrack,
        ),
      ),
    );
  }
}