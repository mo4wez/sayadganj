class SubDefinitionEntry {
  final String title;
  final String body;

  const SubDefinitionEntry({required this.title, required this.body});
}

class ParsedDefinition {
  final String rawText;
  final String? phoneticSpelling;
  final String primaryMeaning;
  final List<SubDefinitionEntry> subEntries;
  final List<String> narrativeParagraphs;

  const ParsedDefinition({
    required this.rawText,
    this.phoneticSpelling,
    required this.primaryMeaning,
    this.subEntries = const [],
    this.narrativeParagraphs = const [],
  });

  bool get isStructured =>
      subEntries.isNotEmpty || narrativeParagraphs.length > 1;
}

class DefinitionParser {
  DefinitionParser._();

  static final RegExp _leadingPhoneticRegex = RegExp(
    r'^\(\s*([^\(\)]{2,45})\s*\)\s*',
  );

  static final RegExp _seeAlsoStartRegex = RegExp(
    r'^ب[\u064B-\u065F\u0670]*چار\b',
  );

  // Non-capturing lookahead so String.split() never injects extra fragments
  static final RegExp _inlineSubHeadingSplitRegex = RegExp(
    r'(?:(?<=[.۔؟!،,])|\s{2,})(?=[^\n.۔؟!:：\(\)\[\]"]{2,55}:(?!\s*["«”]))',
  );

  static ParsedDefinition parse({
    required String headword,
    required String definition,
  }) {
    final trimmed = definition.trim();
    if (trimmed.isEmpty) {
      return ParsedDefinition(rawText: definition, primaryMeaning: '');
    }

    String working = trimmed;

    // 1. Strip redundant leading "headword:" prefix if present
    final firstColon = _findTopLevelColon(working);
    if (firstColon > 0 && firstColon <= 35) {
      final prefix = working.substring(0, firstColon).trim();
      if (_matchesHeadword(prefix, headword)) {
        working = working.substring(firstColon + 1).trim();
      }
    }

    // 2. Extract leading letter-by-letter vocalization e.g. "(بَنْ. دَگْ)"
    String? phonetic;
    final phoneticMatch = _leadingPhoneticRegex.firstMatch(working);
    if (phoneticMatch != null) {
      final candidate = phoneticMatch.group(1)?.trim() ?? '';
      if (candidate.contains('.') || candidate.contains('۔')) {
        phonetic = candidate;
        working = working.substring(phoneticMatch.end).trim();
      }
    }

    // 3. Split into candidate segments
    final segments = _splitSegments(working);

    final primaryBuffer = <String>[];
    final subEntries = <SubDefinitionEntry>[];
    String? currentTitle;
    final currentBody = <String>[];

    void flushSubEntry() {
      if (currentTitle != null) {
        subEntries.add(
          SubDefinitionEntry(
            title: currentTitle!,
            body: currentBody.join(' ').trim(),
          ),
        );
        currentTitle = null;
        currentBody.clear();
      }
    }

    for (final segment in segments) {
      final colonIdx = _findTopLevelColon(segment);

      if (colonIdx > 1 && colonIdx <= 80) {
        final candidateTitle = segment.substring(0, colonIdx).trim();
        final candidateBody = segment.substring(colonIdx + 1).trim();

        final isValidSubHeading =
            candidateBody.isNotEmpty &&
            !_seeAlsoStartRegex.hasMatch(candidateTitle) &&
            !candidateTitle.contains('؛') &&
            !candidateTitle.startsWith('”') &&
            !candidateTitle.startsWith('"') &&
            !candidateTitle.startsWith('بزاں') &&
            !candidateTitle.startsWith('بتل') &&
            candidateTitle.split(RegExp(r'\s+')).length <= 8;

        if (isValidSubHeading) {
          flushSubEntry();
          currentTitle = candidateTitle;
          currentBody.add(candidateBody);
          continue;
        }
      }

      if (currentTitle != null) {
        currentBody.add(segment);
      } else {
        primaryBuffer.add(segment);
      }
    }
    flushSubEntry();

    final primaryMeaning = primaryBuffer.join(' ').trim();

    // When sub-entries exist, only show genuine introductory meaning (never fall back to `working`)
    final effectivePrimary = subEntries.isNotEmpty
        ? (primaryMeaning.length > 220 ? '' : primaryMeaning)
        : (primaryMeaning.isNotEmpty ? primaryMeaning : working);

    // 4. For long entries without sub-entries, group into 2-sentence paragraphs
    final narrativeParagraphs = <String>[];
    if (subEntries.isEmpty && working.length >= 240 && segments.length >= 3) {
      for (int i = 0; i < segments.length; i += 2) {
        final end = (i + 2 < segments.length)
            ? i + 2
            : sentencesEnd(i, segments.length);
        narrativeParagraphs.add(segments.sublist(i, end).join(' ').trim());
      }
    }

    return ParsedDefinition(
      rawText: definition,
      phoneticSpelling: phonetic,
      primaryMeaning: effectivePrimary,
      subEntries: subEntries,
      narrativeParagraphs: narrativeParagraphs,
    );
  }

  static int sentencesEnd(int i, int total) => (i + 2 < total) ? i + 2 : total;

  static bool _matchesHeadword(String prefix, String headword) {
    final cleanPrefix = prefix
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670★✷✪]'), '')
        .trim();
    final cleanHeadword = headword
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670★✷✪]'), '')
        .trim();
    return cleanPrefix == cleanHeadword;
  }

  /// Finds the first ':' or '：' outside parentheses or braces.
  static int _findTopLevelColon(String text) {
    int parenDepth = 0;
    int braceDepth = 0;

    for (int i = 0; i < text.length; i++) {
      final ch = text[i];
      if (ch == '(' || ch == '[') {
        parenDepth++;
      } else if (ch == ')' || ch == ']') {
        if (parenDepth > 0) parenDepth--;
      } else if (ch == '{') {
        braceDepth++;
      } else if (ch == '}') {
        if (braceDepth > 0) braceDepth--;
      } else if ((ch == ':' || ch == '：') &&
          parenDepth == 0 &&
          braceDepth == 0) {
        return i;
      }
    }
    return -1;
  }

  /// Splits text at sentence terminators AND before inline "SubHeading:" blocks.
  static List<String> _splitSegments(String text) {
    final sentences = <String>[];
    final buffer = StringBuffer();
    int parenDepth = 0;
    int braceDepth = 0;

    for (int i = 0; i < text.length; i++) {
      final ch = text[i];
      buffer.write(ch);

      if (ch == '(' || ch == '[') {
        parenDepth++;
      } else if (ch == ')' || ch == ']') {
        if (parenDepth > 0) parenDepth--;
      } else if (ch == '{') {
        braceDepth++;
      } else if (ch == '}') {
        if (braceDepth > 0) braceDepth--;
      }

      final isTerminator = ch == '.' || ch == '۔' || ch == '؟' || ch == '!';
      if (isTerminator && parenDepth == 0 && braceDepth == 0) {
        while (i + 1 < text.length &&
            (text[i + 1] == '“' ||
                text[i + 1] == '”' ||
                text[i + 1] == '"' ||
                text[i + 1] == '»')) {
          i++;
          buffer.write(text[i]);
        }

        final sentence = buffer.toString().trim();
        if (sentence.isNotEmpty) {
          sentences.add(sentence);
        }
        buffer.clear();
      }
    }

    final remainder = buffer.toString().trim();
    if (remainder.isNotEmpty) {
      sentences.add(remainder);
    }

    final results = <String>[];
    for (final sentence in sentences) {
      final parts = sentence.split(_inlineSubHeadingSplitRegex);
      for (final part in parts) {
        final cleaned = part.trim();
        if (cleaned.isNotEmpty) {
          results.add(cleaned);
        }
      }
    }

    return results;
  }
}
