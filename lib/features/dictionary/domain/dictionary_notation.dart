import '../../../l10n/app_localizations.dart'; // adjust relative path if needed

enum NotationCategory {
  language,
  abbreviation,
  source,
  symbol;

  String localizedLabel(AppLocalizations l10n) => switch (this) {
    NotationCategory.language => l10n.notationCategoryLanguage,
    NotationCategory.abbreviation => l10n.notationCategoryAbbreviation,
    NotationCategory.source => l10n.notationCategorySource,
    NotationCategory.symbol => l10n.notationCategorySymbol,
  };
}

enum NotationKey {
  langEnglish,
  langPersian,
  langPahlavi,
  langAvestan,
  langSanskrit,
  langSindhi,
  langGilaki,
  langOldPersian,
  langHindi,
  abbrLike,
  abbrBc,
  abbrCm,
  abbrProverb,
  sourceBorhanQate,
  sourceSogdian,
  sourceShirazi,
  sourceTabari,
  symbolAddedWordEnd,
  symbolAddedMeaningStart,
  symbolUndefinedBySayad,
}

class DictionaryNotation {
  final String num;
  final String short;
  final NotationKey key;
  final NotationCategory category;

  /// True when [short] can also appear as an ordinary Balochi word or syllable
  /// (e.g. "بَت", "سند", "پا") and should only match in notation contexts.
  final bool requiresNotationContext;

  const DictionaryNotation({
    required this.num,
    required this.short,
    required this.key,
    required this.category,
    this.requiresNotationContext = false,
  });

  bool get isSymbol => category == NotationCategory.symbol;

  String localizedLong(AppLocalizations l10n) => switch (key) {
    NotationKey.langEnglish => l10n.notationLangEnglish,
    NotationKey.langPersian => l10n.notationLangPersian,
    NotationKey.langPahlavi => l10n.notationLangPahlavi,
    NotationKey.langAvestan => l10n.notationLangAvestan,
    NotationKey.langSanskrit => l10n.notationLangSanskrit,
    NotationKey.langSindhi => l10n.notationLangSindhi,
    NotationKey.langGilaki => l10n.notationLangGilaki,
    NotationKey.langOldPersian => l10n.notationLangOldPersian,
    NotationKey.langHindi => l10n.notationLangHindi,
    NotationKey.abbrLike => l10n.notationAbbrLike,
    NotationKey.abbrBc => l10n.notationAbbrBc,
    NotationKey.abbrCm => l10n.notationAbbrCm,
    NotationKey.abbrProverb => l10n.notationAbbrProverb,
    NotationKey.sourceBorhanQate => l10n.notationSourceBorhanQate,
    NotationKey.sourceSogdian => l10n.notationSourceSogdian,
    NotationKey.sourceShirazi => l10n.notationSourceShirazi,
    NotationKey.sourceTabari => l10n.notationSourceTabari,
    NotationKey.symbolAddedWordEnd => l10n.notationSymbolAddedWordEnd,
    NotationKey.symbolAddedMeaningStart => l10n.notationSymbolAddedMeaningStart,
    NotationKey.symbolUndefinedBySayad => l10n.notationSymbolUndefinedBySayad,
  };
}

class DictionaryNotationRegistry {
  DictionaryNotationRegistry._();

  static const List<DictionaryNotation> table1Languages = [
    DictionaryNotation(
      num: '۱',
      short: 'انگ',
      key: NotationKey.langEnglish,
      category: NotationCategory.language,
    ),
    DictionaryNotation(
      num: '۲',
      short: 'پا',
      key: NotationKey.langPersian,
      category: NotationCategory.language,
      requiresNotationContext: true,
    ),
    DictionaryNotation(
      num: '۳',
      short: 'پھ',
      key: NotationKey.langPahlavi,
      category: NotationCategory.language,
    ),
    DictionaryNotation(
      num: '۴',
      short: 'ستا',
      key: NotationKey.langAvestan,
      category: NotationCategory.language,
    ),
    DictionaryNotation(
      num: '۵',
      short: 'سن',
      key: NotationKey.langSanskrit,
      category: NotationCategory.language,
      requiresNotationContext: true,
    ),
    DictionaryNotation(
      num: '۶',
      short: 'سند',
      key: NotationKey.langSindhi,
      category: NotationCategory.language,
      requiresNotationContext: true,
    ),
    DictionaryNotation(
      num: '۷',
      short: 'گیل',
      key: NotationKey.langGilaki,
      category: NotationCategory.language,
    ),
    DictionaryNotation(
      num: '۸',
      short: 'فب',
      key: NotationKey.langOldPersian,
      category: NotationCategory.language,
    ),
    DictionaryNotation(
      num: '۹',
      short: 'ھن',
      key: NotationKey.langHindi,
      category: NotationCategory.language,
    ),
  ];

  static const List<DictionaryNotation> table2General = [
    DictionaryNotation(
      num: '۱',
      short: 'اک',
      key: NotationKey.abbrLike,
      category: NotationCategory.abbreviation,
    ),
    DictionaryNotation(
      num: '۲',
      short: 'پ ک',
      key: NotationKey.abbrBc,
      category: NotationCategory.abbreviation,
    ),
    DictionaryNotation(
      num: '۳',
      short: 'س م',
      key: NotationKey.abbrCm,
      category: NotationCategory.abbreviation,
    ),
    DictionaryNotation(
      num: '۴',
      short: 'بَت',
      key: NotationKey.abbrProverb,
      category: NotationCategory.abbreviation,
      requiresNotationContext: true,
    ),
  ];

  static const List<DictionaryNotation> table3Sources = [
    DictionaryNotation(
      num: '۱',
      short: 'ب۔ق',
      key: NotationKey.sourceBorhanQate,
      category: NotationCategory.source,
    ),
    DictionaryNotation(
      num: '۲',
      short: 'سغ',
      key: NotationKey.sourceSogdian,
      category: NotationCategory.source,
    ),
    DictionaryNotation(
      num: '۳',
      short: 'شیرازی',
      key: NotationKey.sourceShirazi,
      category: NotationCategory.source,
    ),
    DictionaryNotation(
      num: '۴',
      short: 'طب',
      key: NotationKey.sourceTabari,
      category: NotationCategory.source,
      requiresNotationContext: true,
    ),
  ];

  static const List<DictionaryNotation> table4Symbols = [
    DictionaryNotation(
      num: '۱',
      short: '★',
      key: NotationKey.symbolAddedWordEnd,
      category: NotationCategory.symbol,
    ),
    DictionaryNotation(
      num: '۲',
      short: '✷',
      key: NotationKey.symbolAddedMeaningStart,
      category: NotationCategory.symbol,
    ),
    DictionaryNotation(
      num: '۳',
      short: '✪',
      key: NotationKey.symbolUndefinedBySayad,
      category: NotationCategory.symbol,
    ),
  ];

  static final List<DictionaryNotation> all = [
    ...table3Sources,
    ...table1Languages,
    ...table2General,
    ...table4Symbols,
  ];

  static final RegExp _diacriticsRegex = RegExp(r'[\u064B-\u065F\u0670]');

  /// Strips diacritics while preserving distinct Balochi letters (ھ vs ه/ہ).
  static String normalize(String input) {
    return input
        .replaceAll(_diacriticsRegex, '')
        .replaceAll('ي', 'ی')
        .replaceAll('ك', 'ک')
        .replaceAll('.', '۔')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static final Map<String, DictionaryNotation> _normalizedLookup = {
    for (final item in all) normalize(item.short): item,
  };

  /// Regex matching standalone word tokens (including "پ ک", "س م", "ب۔ق") or symbols.
  static final RegExp tokenPattern = RegExp(
    r'[★✷✪]|'
    r'(?<![\u0600-\u06FF])'
    r'(?:پ[\u064B-\u065F\u0670]*\s+ک[\u064B-\u065F\u0670]*|'
    r'س[\u064B-\u065F\u0670]*\s+م[\u064B-\u065F\u0670]*|'
    r'ب[\u064B-\u065F\u0670]*[۔.]ق[\u064B-\u065F\u0670]*|'
    r'[\u0621-\u06D3\u06D5-\u06FF\u064B-\u065F\u0670]+)'
    r'(?![\u0600-\u06FF])',
  );

  /// Returns true when the token sits inside a syllable/pronunciation breakdown
  /// such as "(اَلْ - بَتّ )" or "(اَل + بَت)".
  static bool _isInsideSyllableBreakdown(String fullText, int start, int end) {
    final before = fullText.substring(0, start).trimRight();
    final after = fullText.substring(end).trimLeft();

    if (before.endsWith('-') ||
        before.endsWith('–') ||
        before.endsWith('—') ||
        before.endsWith('+') ||
        after.startsWith('-') ||
        after.startsWith('–') ||
        after.startsWith('—') ||
        after.startsWith('+')) {
      return true;
    }

    final openParen = before.lastIndexOf('(');
    final closeParenBefore = before.lastIndexOf(')');
    if (openParen != -1 && openParen > closeParenBefore) {
      final closeParenAfter = after.indexOf(')');
      if (closeParenAfter != -1) {
        final insideParens =
            '${before.substring(openParen + 1)} ${after.substring(0, closeParenAfter)}';
        if (insideParens.contains('-') ||
            insideParens.contains('–') ||
            insideParens.contains('—') ||
            insideParens.contains('+')) {
          return true;
        }
      }
    }

    return false;
  }

  static bool _hasDelimitedNotationContext(
    String fullText,
    int start,
    int end,
  ) {
    if (_isInsideSyllableBreakdown(fullText, start, end)) {
      return false;
    }

    final before = fullText.substring(0, start).trimRight();
    final after = fullText.substring(end).trimLeft();

    final openedWithBracket =
        before.endsWith('(') ||
        before.endsWith('{') ||
        before.endsWith('[') ||
        before.endsWith('«');

    final closedWithNotationPunct =
        after.startsWith(')') ||
        after.startsWith('}') ||
        after.startsWith(']') ||
        after.startsWith('»') ||
        after.startsWith(':') ||
        after.startsWith('：') ||
        after.startsWith('۔') ||
        after.startsWith('.');

    return openedWithBracket || closedWithNotationPunct;
  }

  static DictionaryNotation? matchToken(
    String rawToken, {
    String? fullText,
    int? start,
    int? end,
  }) {
    final notation = _normalizedLookup[normalize(rawToken)];
    if (notation == null) return null;

    if (fullText != null &&
        start != null &&
        end != null &&
        !notation.isSymbol) {
      if (_isInsideSyllableBreakdown(fullText, start, end)) {
        return null;
      }

      if (notation.requiresNotationContext &&
          !_hasDelimitedNotationContext(fullText, start, end)) {
        return null;
      }
    }

    return notation;
  }

  /// Finds all unique notations present in a headword (symbols) and definition.
  static List<DictionaryNotation> findInEntry({
    required String headword,
    required String definition,
  }) {
    final found = <DictionaryNotation>[];
    final seenShorts = <String>{};

    // 1. Scan headword only for editorial symbols (★, ✷, ✪)
    for (final match in tokenPattern.allMatches(headword)) {
      final token = match.group(0);
      if (token == null) continue;
      final notation = matchToken(token);
      if (notation != null &&
          notation.isSymbol &&
          seenShorts.add(notation.short)) {
        found.add(notation);
      }
    }

    // 2. Scan definition for all notations with full positional context
    for (final match in tokenPattern.allMatches(definition)) {
      final token = match.group(0);
      if (token == null) continue;
      final notation = matchToken(
        token,
        fullText: definition,
        start: match.start,
        end: match.end,
      );
      if (notation != null && seenShorts.add(notation.short)) {
        found.add(notation);
      }
    }

    return found;
  }
}
