import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_common_ffi.dart';

import '../../features/dictionary/domain/word_entry.dart';
import '../../features/dictionary/domain/quiz_question.dart';
import '../../features/dictionary/domain/search_scope.dart';
import '../../features/dictionary/domain/cross_reference_parser.dart';
import '../../features/dictionary/domain/discovery_category.dart';

class LetterBucket {
  final String letter;
  final int count;

  const LetterBucket({required this.letter, required this.count});
}

class DictionaryDbService {
  DictionaryDbService._();
  static final DictionaryDbService instance = DictionaryDbService._();

  static const String _dbFileName = "sayadganj.db";
  static const String _assetPath = 'assets/db/sayadganj.db';

  Database? _db;

  /// Lazily opens (and on first run, copies) the read-only dictionary DB.
  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    try {
      final dbDir = await getDatabasesPath();
      final dbPath = join(dbDir, _dbFileName);

      if (!await File(dbPath).exists()) {
        await _copyAssetTo(dbPath);
      }

      if (Platform.isWindows || Platform.isLinux) {
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfi;
      }
      return await openDatabase(dbPath, readOnly: true);
    } catch (e) {
      throw Exception('Could not open dictionary database: $e');
    }
  }

  Future<void> _copyAssetTo(String dbPath) async {
    // Ensure the target directory exists.
    await Directory(dirname(dbPath)).create(recursive: true);

    final ByteData data = await rootBundle.load(_assetPath);
    final Uint8List bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    await File(dbPath).writeAsBytes(bytes, flush: true);
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  Future<List<WordEntry>> searchWords(
    String query, {
    SearchScope scope = SearchScope.containsHeadword,
    int limit = 40,
    int offset = 0,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];

    final escaped = trimmed
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_')
        .replaceAll("'", "''");

    final db = await database;

    final (
      String whereClause,
      List<Object?> whereArgs,
      String orderBy,
    ) = switch (scope) {
      SearchScope.startsWith => (
        r"full_word LIKE ? ESCAPE '\' OR full_word_with_symbols LIKE ? ESCAPE '\'",
        ['$escaped\%', '$escaped%'],
        'full_word ASC',
      ),
      SearchScope.containsHeadword => (
        r"full_word LIKE ? ESCAPE '\' OR full_word_with_symbols LIKE ? ESCAPE '\'",
        ['%$escaped\%', '\%$escaped%'],
        'full_word ASC',
      ),
      SearchScope.inDefinitions => (
        r"SUBSTR(definition, INSTR(definition, ':') + 1) LIKE ? ESCAPE '\' "
            r"AND full_word NOT LIKE ? ESCAPE '\' "
            r"AND full_word_with_symbols NOT LIKE ? ESCAPE '\'",
        ['%$escaped%', '%$escaped\%', '\%$escaped%'],
        'full_word ASC',
      ),
    };

    final rows = await db.query(
      'sayadganj',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );

    return rows.map((row) => WordEntry.fromMap(row)).toList();
  }

  Future<WordEntry?> getWordById(int id) async {
    final db = await database;

    final rows = await db.query(
      'sayadganj',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    return WordEntry.fromMap(rows.first);
  }

  static const String _dailySeedKey = 'user_daily_word_seed';
  static const String _eligibleWordFilter =
      "TRIM(full_word) != '' AND LENGTH(TRIM(definition)) >= 12";

  int? _cachedUserSeed;

  /// Generates and persists a unique random seed once per app installation.
  Future<int> _getUserDailySeed() async {
    if (_cachedUserSeed != null) return _cachedUserSeed!;

    final prefs = await SharedPreferences.getInstance();
    var seed = prefs.getInt(_dailySeedKey);
    if (seed == null) {
      seed = Random.secure().nextInt(1 << 30) + 1;
      await prefs.setInt(_dailySeedKey, seed);
    }
    _cachedUserSeed = seed;
    return seed;
  }

  /// Picks a personalized, deterministic word for [date] unique to this user.
  Future<WordEntry?> getWordForDate(DateTime date) async {
    final db = await database;

    final countResult = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM sayadganj WHERE $_eligibleWordFilter',
    );
    final total = (countResult.first['total'] as num?)?.toInt() ?? 0;
    if (total == 0) return null;

    final userSeed = await _getUserDailySeed();
    final daysSinceEpoch =
        DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;

    // Mix user seed and day number so consecutive days jump across all letters
    final mixed =
        ((daysSinceEpoch * 2654435761) ^ (userSeed * 2246822519)) & 0x7fffffff;
    final offset = mixed % total;

    final rows = await db.query(
      'sayadganj',
      where: _eligibleWordFilter,
      orderBy: 'id ASC',
      limit: 1,
      offset: offset,
    );

    if (rows.isEmpty) return null;
    return WordEntry.fromMap(rows.first);
  }

  Future<WordEntry?> getWordOfTheDay() async {
    return getWordForDate(DateTime.now());
  }

  Future<int> getTotalWordCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) AS total FROM sayadganj');
    return (result.first['total'] as num?)?.toInt() ?? 0;
  }

  static const List<String> _balochiAlphabetOrder = [
    'ا',
    'ب',
    'پ',
    'ت',
    'ٹ',
    'ث',
    'ج',
    'چ',
    'ح',
    'خ',
    'د',
    'ڈ',
    'ذ',
    'ر',
    'ڑ',
    'ز',
    'ژ',
    'س',
    'ش',
    'ص',
    'ض',
    'ط',
    'ظ',
    'ع',
    'غ',
    'ف',
    'ق',
    'ک',
    'گ',
    'ل',
    'م',
    'ن',
    'و',
    'ھ',
    'ه',
    'ی',
    'ے',
  ];

  Future<List<LetterBucket>> getLetterBuckets() async {
    final db = await database;

    final rows = await db.rawQuery('''
      SELECT
        CASE SUBSTR(TRIM(full_word), 1, 1)
          WHEN 'آ' THEN 'ا'
          WHEN 'أ' THEN 'ا'
          WHEN 'إ' THEN 'ا'
          WHEN 'ي' THEN 'ی'
          WHEN 'ك' THEN 'ک'
          ELSE SUBSTR(TRIM(full_word), 1, 1)
        END AS first_char,
        COUNT(*) AS total
      FROM sayadganj
      WHERE TRIM(full_word) != ''
      GROUP BY first_char
    ''');

    final counts = <String, int>{};
    for (final row in rows) {
      final char = (row['first_char'] as String?) ?? '';
      final total = (row['total'] as num?)?.toInt() ?? 0;
      if (char.isNotEmpty && total > 0) {
        counts[char] = (counts[char] ?? 0) + total;
      }
    }

    // Keep strictly authentic Balochi alphabet letters in proper order
    final result = <LetterBucket>[];
    for (final letter in _balochiAlphabetOrder) {
      final count = counts[letter];
      if (count != null && count > 0) {
        result.add(LetterBucket(letter: letter, count: count));
      }
    }

    return result;
  }

  Future<List<WordEntry>> getWordsByLetter(
    String letter, {
    int limit = 40,
    int offset = 0,
  }) async {
    final db = await database;

    final List<String> variants = switch (letter) {
      'ا' => ['ا%', 'آ%', 'أ%', 'إ%'],
      'ی' => ['ی%', 'ي%'],
      'ک' => ['ک%', 'ك%'],
      _ => ['$letter%'],
    };

    final whereClause = List.filled(
      variants.length,
      'TRIM(full_word) LIKE ?',
    ).join(' OR ');

    final rows = await db.query(
      'sayadganj',
      where: whereClause,
      whereArgs: variants,
      orderBy: 'full_word ASC',
      limit: limit,
      offset: offset,
    );

    return rows.map((row) => WordEntry.fromMap(row)).toList();
  }

  Future<List<WordEntry>> getSampleWordsByLetter(
    String letter, {
    int limit = 3,
  }) async {
    return getWordsByLetter(letter, limit: limit);
  }

  Future<QuizQuestion?> getRandomQuizQuestion() async {
    final db = await database;

    final rows = await db.query(
      'sayadganj',
      where:
          "TRIM(full_word) != '' "
          'AND LENGTH(TRIM(definition)) >= 10 '
          "AND full_word_with_symbols NOT LIKE '%✪%'",
      orderBy: 'RANDOM()',
      limit: 24,
    );

    final eligible = rows
        .map((row) => WordEntry.fromMap(row))
        .where(QuizQuestion.isQuizEligible)
        .take(4)
        .toList();

    if (eligible.length < 4) return null;

    final target = eligible.first;
    final shuffledOptions = List<WordEntry>.of(eligible)..shuffle();

    return QuizQuestion(targetWord: target, options: shuffledOptions);
  }

  static String _escapeLike(String input) {
    return input
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
  }

  static String _stripSoftMarks(String input) {
    return input.replaceAll(RegExp(r'[\u0652\u200C★✷✪]'), '').trim();
  }

  Future<WordEntry?> findWordByHeadword(String target, {int? excludeId}) async {
    final cleaned = CrossReferenceParser.cleanTarget(target);
    if (cleaned.isEmpty) return null;

    final db = await database;
    final idExclusion = excludeId != null ? ' AND id != ?' : '';
    final idArgs = excludeId != null ? [excludeId] : <Object?>[];

    // 1. Exact match against vocalized or plain headword
    final exactRows = await db.query(
      'sayadganj',
      where:
          '(TRIM(full_word_with_symbols) = ? OR TRIM(full_word) = ?)$idExclusion',
      whereArgs: [cleaned, cleaned, ...idArgs],
      limit: 1,
    );
    if (exactRows.isNotEmpty) {
      return WordEntry.fromMap(exactRows.first);
    }

    // 2. Normalized match — fetch all homographs (e.g. زُرَت vs زُرت) and rank by diacritics
    final normalized = CrossReferenceParser.normalizeHeadword(cleaned);
    if (normalized.isEmpty) return null;

    final normalizedRows = await db.query(
      'sayadganj',
      where:
          "(REPLACE(TRIM(full_word), '\u200C', '') = ? "
          "OR REPLACE(TRIM(full_word_with_symbols), '\u200C', '') = ?)$idExclusion",
      whereArgs: [normalized, normalized, ...idArgs],
    );

    if (normalizedRows.isNotEmpty) {
      final candidates = normalizedRows.map(WordEntry.fromMap).toList();
      final targetSoft = _stripSoftMarks(cleaned);

      candidates.sort((a, b) {
        int score(WordEntry e) {
          final vocalized = _stripSoftMarks(e.fullWordWithSymbols);
          if (vocalized == targetSoft)
            return 0; // Exact vowel match (زُرَت == زُرَت)
          if (vocalized.contains(targetSoft)) return 1;
          return 2; // Different vowelization fallback (زُرت)
        }

        final diff = score(a).compareTo(score(b));
        return diff != 0 ? diff : a.id.compareTo(b.id);
      });

      return candidates.first;
    }

    final escaped = _escapeLike(normalized);

    // 3. Prefix match across both full_word and full_word_with_symbols
    final prefixRows = await db.query(
      'sayadganj',
      where:
          r"(REPLACE(TRIM(full_word), '\u200C', '') LIKE ? ESCAPE '\' "
          r"OR REPLACE(TRIM(full_word_with_symbols), '\u200C', '') LIKE ? ESCAPE '\')"
          '$idExclusion',
      whereArgs: ['$escaped%', '$escaped%', ...idArgs],
      orderBy: 'LENGTH(TRIM(full_word)) ASC',
      limit: 1,
    );
    if (prefixRows.isNotEmpty) {
      return WordEntry.fromMap(prefixRows.first);
    }

    // 4. Contains fallback (matches searchWords behavior when a symbol/mark precedes the headword)
    final containsRows = await db.query(
      'sayadganj',
      where:
          r"(REPLACE(full_word, '\u200C', '') LIKE ? ESCAPE '\' "
          r"OR REPLACE(full_word_with_symbols, '\u200C', '') LIKE ? ESCAPE '\')"
          '$idExclusion',
      whereArgs: ['%$escaped%', '%$escaped%', ...idArgs],
      orderBy: 'LENGTH(TRIM(full_word)) ASC',
      limit: 1,
    );
    if (containsRows.isNotEmpty) {
      return WordEntry.fromMap(containsRows.first);
    }

    return null;
  }

  Future<List<WordEntry>> getDiscoveryWords(
    DiscoveryCategory category, {
    int limit = 50,
  }) async {
    final db = await database;

    switch (category) {
      case DiscoveryCategory.richDefinitions:
        final rows = await db.query(
          'sayadganj',
          where: "TRIM(full_word) != '' AND LENGTH(TRIM(definition)) >= 140",
          orderBy: 'LENGTH(definition) DESC',
          limit: limit,
        );
        return rows.map((row) => WordEntry.fromMap(row)).toList();

      case DiscoveryCategory.vocalizedWords:
        final rows = await db.query(
          'sayadganj',
          where:
              "TRIM(full_word_with_symbols) != '' "
              'AND TRIM(full_word_with_symbols) != TRIM(full_word)',
          orderBy: 'RANDOM()',
          limit: limit,
        );
        return rows.map((row) => WordEntry.fromMap(row)).toList();

      case DiscoveryCategory.proverbsAndSources:
        final rows = await db.query(
          'sayadganj',
          where:
              "definition LIKE '%بَت%' "
              "OR definition LIKE '%شیرازی%' "
              "OR definition LIKE '%ب۔ق%' "
              "OR full_word_with_symbols LIKE '%★%' "
              "OR full_word_with_symbols LIKE '%✪%'",
          orderBy: 'full_word ASC',
          limit: limit,
        );
        return rows.map((row) => WordEntry.fromMap(row)).toList();

      case DiscoveryCategory.pastWeekWords:
        final now = DateTime.now();
        final results = <WordEntry>[];
        for (int i = 1; i <= 7; i++) {
          final word = await getWordForDate(now.subtract(Duration(days: i)));
          if (word != null) {
            results.add(word);
          }
        }
        return results;
    }
  }

  Future<List<WordEntry>> getRandomWords({int limit = 10}) async {
    final db = await database;

    final rows = await db.query(
      'sayadganj',
      where: "TRIM(full_word) != '' AND LENGTH(TRIM(definition)) >= 8",
      orderBy: 'RANDOM()',
      limit: limit,
    );

    return rows.map((row) => WordEntry.fromMap(row)).toList();
  }
}
