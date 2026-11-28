import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../domain/definition_parser.dart';
import '../../../../../l10n/app_localizations.dart';
import '../notations/notation_rich_text.dart';
import 'sub_definition_tile.dart';

class StructuredDefinitionCard extends StatefulWidget {
  final String headword;
  final String definition;
  final double fontScale;

  const StructuredDefinitionCard({
    super.key,
    required this.headword,
    required this.definition,
    required this.fontScale,
  });

  @override
  State<StructuredDefinitionCard> createState() =>
      _StructuredDefinitionCardState();
}

class _StructuredDefinitionCardState extends State<StructuredDefinitionCard> {
  bool _showRawText = false;
  bool _isExpandedAll = false;
  int? _selectedSubIndex;
  final TextEditingController _filterController = TextEditingController();
  final ScrollController _chipScrollController = ScrollController();
  String _filterQuery = '';
  bool _fadeLeft = false;
  bool _fadeRight = false;

  static const int _initialVisibleCount = 5;
  static const double _horizontalPadding = 18.0;

  @override
  void initState() {
    super.initState();
    _chipScrollController.addListener(_updateChipFades);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateChipFades());
  }

  void _updateChipFades() {
    if (!mounted || !_chipScrollController.hasClients) return;
    final pos = _chipScrollController.position;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final hasStartOverflow = pos.pixels > 2.0;
    final hasEndOverflow = pos.pixels < pos.maxScrollExtent - 2.0;

    final nextLeft = isRtl ? hasEndOverflow : hasStartOverflow;
    final nextRight = isRtl ? hasStartOverflow : hasEndOverflow;

    if (nextLeft != _fadeLeft || nextRight != _fadeRight) {
      setState(() {
        _fadeLeft = nextLeft;
        _fadeRight = nextRight;
      });
    }
  }

  @override
  void dispose() {
    _filterController.dispose();
    _chipScrollController.removeListener(_updateChipFades);
    _chipScrollController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant StructuredDefinitionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.definition != widget.definition) {
      _showRawText = false;
      _isExpandedAll = false;
      _selectedSubIndex = null;
      _filterQuery = '';
      _filterController.clear();
      _fadeLeft = false;
      _fadeRight = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _updateChipFades());
    }
  }

  Widget _padded(Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _horizontalPadding),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final parsed = DefinitionParser.parse(
      headword: widget.headword,
      definition: widget.definition,
    );
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bodyStyle = theme.textTheme.bodyLarge?.copyWith(
      fontSize: 16 * widget.fontScale,
      height: 1.85,
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header row + Structured/Raw view toggle
            _padded(
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.definitionHeaderTitle,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.primary,
                    ),
                  ),
                  if (parsed.isStructured)
                    InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _showRawText = !_showRawText;
                          if (!_showRawText) {
                            WidgetsBinding.instance.addPostFrameCallback(
                              (_) => _updateChipFades(),
                            );
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(100),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.secondary,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _showRawText
                                  ? LucideIcons.layoutList
                                  : LucideIcons.alignRight,
                              size: 13,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _showRawText
                                  ? l10n.structuredViewLabel
                                  : l10n.rawTextViewLabel,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontSize: 11.5,
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _padded(const Divider()),
            const SizedBox(height: 12),

            // Raw continuous text fallback or short entries
            if (_showRawText || !parsed.isStructured)
              _padded(
                NotationRichText(text: widget.definition, style: bodyStyle),
              )
            else ...[
              // 1. Phonetic / letter-by-letter vocalization pill
              if (parsed.phoneticSpelling != null) ...[
                _padded(
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.secondary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        l10n.letterSequenceLabel(parsed.phoneticSpelling!),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // 2. Core Meaning (بُنی بزانت)
              if (parsed.primaryMeaning.isNotEmpty) ...[
                _padded(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (parsed.subEntries.isNotEmpty) ...[
                        Text(
                          l10n.coreMeaningLabel,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontSize: 11.5,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],
                      if (parsed.narrativeParagraphs.isNotEmpty)
                        ...List.generate(parsed.narrativeParagraphs.length, (
                          i,
                        ) {
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: i == parsed.narrativeParagraphs.length - 1
                                  ? 0
                                  : 12,
                            ),
                            child: NotationRichText(
                              text: parsed.narrativeParagraphs[i],
                              style: bodyStyle,
                            ),
                          );
                        })
                      else
                        Container(
                          padding: parsed.subEntries.isNotEmpty
                              ? const EdgeInsets.all(14)
                              : EdgeInsets.zero,
                          decoration: parsed.subEntries.isNotEmpty
                              ? BoxDecoration(
                                  color: colorScheme.secondary.withValues(
                                    alpha: 0.45,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                )
                              : null,
                          child: NotationRichText(
                            text: parsed.primaryMeaning,
                            style: bodyStyle,
                          ),
                        ),
                    ],
                  ),
                ),
              ],

              // 3. Compound Idioms & Sub-entries (گالرد ءُ بن‌تہر)
              if (parsed.subEntries.isNotEmpty) ...[
                if (parsed.primaryMeaning.isNotEmpty)
                  const SizedBox(height: 18),
                _padded(
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.listTree,
                            size: 15,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.compoundsAndSubEntriesCount(
                              parsed.subEntries.length,
                            ),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      if (parsed.subEntries.length > _initialVisibleCount &&
                          _selectedSubIndex == null &&
                          _filterQuery.isEmpty)
                        InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _isExpandedAll = !_isExpandedAll);
                          },
                          borderRadius: BorderRadius.circular(100),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.secondary,
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _isExpandedAll
                                      ? LucideIcons.chevronsUp
                                      : LucideIcons.chevronsDown,
                                  size: 13,
                                  color: colorScheme.primary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _isExpandedAll
                                      ? '$_initialVisibleCount / ${parsed.subEntries.length}'
                                      : l10n.allItemsCount(
                                          parsed.subEntries.length,
                                        ),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontSize: 11.5,
                                    color: colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Inline filter search box for long entries (6+ compounds)
                if (parsed.subEntries.length >= 6) ...[
                  const SizedBox(height: 10),
                  _padded(
                    TextField(
                      controller: _filterController,
                      onChanged: (val) {
                        setState(() {
                          _filterQuery = val.trim();
                          if (_filterQuery.isNotEmpty) {
                            _selectedSubIndex = null;
                          }
                        });
                        if (_filterQuery.isEmpty) {
                          WidgetsBinding.instance.addPostFrameCallback(
                            (_) => _updateChipFades(),
                          );
                        }
                      },
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.searchHint,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        prefixIcon: const Icon(LucideIcons.search, size: 16),
                        suffixIcon: _filterQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(LucideIcons.x, size: 16),
                                onPressed: () {
                                  _filterController.clear();
                                  setState(() => _filterQuery = '');
                                  WidgetsBinding.instance.addPostFrameCallback(
                                    (_) => _updateChipFades(),
                                  );
                                },
                              )
                            : null,
                      ),
                    ),
                  ),
                ],

                // Edge-to-edge horizontal quick filter chips with scroll-aware edge fade
                if (parsed.subEntries.length >= 4 && _filterQuery.isEmpty) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 36,
                    child: ShaderMask(
                      shaderCallback: (Rect bounds) {
                        final fadeFraction = (_horizontalPadding / bounds.width)
                            .clamp(0.02, 0.12);
                        return LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            _fadeLeft ? Colors.transparent : Colors.white,
                            Colors.white,
                            Colors.white,
                            _fadeRight ? Colors.transparent : Colors.white,
                          ],
                          stops: [0.0, fadeFraction, 1.0 - fadeFraction, 1.0],
                        ).createShader(bounds);
                      },
                      blendMode: BlendMode.dstIn,
                      child: ListView.separated(
                        controller: _chipScrollController,
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: _horizontalPadding,
                        ),
                        itemCount: parsed.subEntries.length + 1,
                        separatorBuilder: (_, __) => const SizedBox(width: 6),
                        itemBuilder: (context, idx) {
                          final isAll = idx == 0;
                          final subIdx = idx - 1;
                          final isSelected = isAll
                              ? _selectedSubIndex == null
                              : _selectedSubIndex == subIdx;

                          return ChoiceChip(
                            label: Text(
                              isAll
                                  ? l10n.allItemsCount(parsed.subEntries.length)
                                  : parsed.subEntries[subIdx].title,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? colorScheme.onPrimary
                                    : colorScheme.onSurface,
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: colorScheme.primary,
                            backgroundColor: theme.scaffoldBackgroundColor,
                            side: BorderSide(
                              color: isSelected
                                  ? colorScheme.primary
                                  : colorScheme.outline,
                            ),
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _selectedSubIndex = isAll ? null : subIdx;
                              });
                            },
                          );
                        },
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                _padded(
                  Builder(
                    builder: (context) {
                      final indexedEntries = List.generate(
                        parsed.subEntries.length,
                        (i) => (index: i, entry: parsed.subEntries[i]),
                      );

                      final filtered = indexedEntries.where((item) {
                        if (_selectedSubIndex != null) {
                          return item.index == _selectedSubIndex;
                        }
                        if (_filterQuery.isNotEmpty) {
                          return item.entry.title.contains(_filterQuery) ||
                              item.entry.body.contains(_filterQuery);
                        }
                        return true;
                      }).toList();

                      final isCollapsed =
                          !_isExpandedAll &&
                          _selectedSubIndex == null &&
                          _filterQuery.isEmpty &&
                          filtered.length > _initialVisibleCount;

                      final visible = isCollapsed
                          ? filtered.take(_initialVisibleCount).toList()
                          : filtered;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ...visible.map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: SubDefinitionTile(
                                entry: item.entry,
                                index: item.index,
                                fontScale: widget.fontScale,
                              ),
                            ),
                          ),
                          if (isCollapsed)
                            OutlinedButton.icon(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                setState(() => _isExpandedAll = true);
                              },
                              icon: const Icon(
                                LucideIcons.chevronsDown,
                                size: 16,
                              ),
                              label: Text(
                                l10n.allItemsCount(parsed.subEntries.length),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
