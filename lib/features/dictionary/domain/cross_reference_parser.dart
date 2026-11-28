class CrossReferenceParser {
  CrossReferenceParser._();

  // Includes standard quotes, guillemets, and CJK/math double-angle brackets (《》〈〉≫≪)
  static const String _quoteChars = r'''"'«»‹›《》〈〉≫≪⟫⟪“”„‟‘’‚‛′″''';

  // Invisible Unicode format/control chars, non-breaking space, and tatweel
  static final RegExp _invisibleCharsRegex = RegExp(
    r'[\u00A0\u061C\u0640\u200B-\u200F\uFEFF]',
  );

  static final RegExp _diacriticsRegex = RegExp(r'[\u064B-\u065F\u0670]');

  // Matches anything at the start/end that is NOT a Balochi/Arabic letter, diacritic, or digit
  static final RegExp _nonWordEdgeRegex = RegExp(
    r'^[^\u0621-\u06D3\u06D5-\u06FF\u064B-\u065F\u06700-9\u06F0-\u06F9]+|'
    r'[^\u0621-\u06D3\u06D5-\u06FF\u064B-\u065F\u06700-9\u06F0-\u06F9]+$',
  );

  // Splits multiple referenced words separated by commas, semicolons, slashes, or Balochi/Persian "and" (ءُ / و)
  static final RegExp _targetSplitRegex = RegExp(
    r'\s*(?:[،,;؛/\\|]|\s+ء[\u064B-\u065F\u0670]*\s+|\s+و\s+)\s*',
  );

  static final RegExp _seeAlsoRegex = RegExp(
    'ب[\\u064B-\\u065F\\u0670]*چار[\\s:：\\-–—]*(?:'
    // 1. Closed quotes/brackets (e.g. بچار "بانجی ، بانجیگ" or mismatched "جونگ》)
    '[$_quoteChars]([^$_quoteChars\\n]+)[$_quoteChars]|'
    // 2. Unclosed opening quote/bracket up to sentence end
    '[$_quoteChars]([^$_quoteChars.:.!؟\\(\\)\\[\\]\\n]+)|'
    // 3. Unquoted word or comma/conjunction-separated list up to sentence punctuation
    '([^$_quoteChars.:.!؟\\(\\)\\[\\]\\n]+)'
    ')',
  );

  /// Removes invisible Unicode marks and any leading/trailing quotes, brackets, or symbols.
  static String cleanTarget(String raw) {
    return raw
        .replaceAll(_invisibleCharsRegex, '')
        .replaceAll(_nonWordEdgeRegex, '')
        .trim();
  }

  /// Extracts unique referenced headwords from a definition string.
  static List<String> extractTargets(String definition) {
    final matches = _seeAlsoRegex.allMatches(definition);
    final results = <String>[];

    for (final match in matches) {
      final rawBlock = match.group(1) ?? match.group(2) ?? match.group(3) ?? '';

      // Split multi-word references (e.g. "بانجی ، بانجیگ" -> ["بانجی", "بانجیگ"])
      final parts = rawBlock.split(_targetSplitRegex);

      for (final part in parts) {
        final cleaned = cleanTarget(part);
        // Guard against long unquoted prose sentences accidentally captured
        if (cleaned.isNotEmpty &&
            cleaned.split(RegExp(r'\s+')).length <= 3 &&
            !results.contains(cleaned)) {
          results.add(cleaned);
        }
      }
    }

    return results;
  }

  /// Strips diacritics, invisible chars, edge symbols, and normalizes letter variants.
  static String normalizeHeadword(String input) {
    final stripped = cleanTarget(input).replaceAll(_diacriticsRegex, '');
    final buffer = StringBuffer();

    for (int i = 0; i < stripped.length; i++) {
      final ch = stripped[i];
      buffer.write(switch (ch) {
        'آ' || 'أ' || 'إ' => 'ا',
        'ي' || 'ى' || 'ې' => 'ی',
        'ك' || 'ڪ' => 'ک',
        'ہ' || 'ۀ' => 'ه',
        'ؤ' => 'و',
        'ئ' => 'ی',
        _ => ch,
      });
    }

    return buffer.toString();
  }
}
