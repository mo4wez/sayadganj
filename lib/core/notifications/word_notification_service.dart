import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../features/dictionary/domain/quiz_question.dart';
import '../../features/dictionary/domain/word_entry.dart';
import '../../features/dictionary/presentation/word_detail_screen.dart';
import '../../l10n/app_localizations.dart';
import '../database/dictionary_db_service.dart';

class WordNotificationService {
  WordNotificationService._();

  static final WordNotificationService instance = WordNotificationService._();

  static bool get isSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static const MethodChannel _rtlChannel = MethodChannel(
    'com.example.sayadganj/rtl_notifications',
  );

  static const int _baseNotificationId = 4100;
  static const int _queueDays = 7;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  GlobalKey<NavigatorState>? _navigatorKey;
  bool _initialized = false;
  int? _pendingWordId;

  Future<void> initialize({
    required GlobalKey<NavigatorState> navigatorKey,
  }) async {
    _navigatorKey = navigatorKey;
    if (!isSupported || _initialized) return;

    tz_data.initializeTimeZones();

    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_sayadganj'),
          iOS: darwinSettings,
        ),
        onDidReceiveNotificationResponse: _handleNotificationResponse,
      );
    } on PlatformException catch (e) {
      if (e.code == 'invalid_icon') {
        await _plugin.initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('@mipmap/ic_launcher'),
            iOS: darwinSettings,
          ),
          onDidReceiveNotificationResponse: _handleNotificationResponse,
        );
      } else {
        rethrow;
      }
    }

    if (Platform.isAndroid) {
      _rtlChannel.setMethodCallHandler((call) async {
        if (call.method == 'onNotificationTapped') {
          final wordId = call.arguments as int?;
          if (wordId != null && wordId > 0) {
            _navigateToWord(wordId);
          }
        }
      });

      final initialId = await _rtlChannel.invokeMethod<int>('getInitialWordId');
      if (initialId != null && initialId > 0) {
        _pendingWordId = initialId;
      }
    } else {
      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      final payload = launchDetails?.notificationResponse?.payload;
      if ((launchDetails?.didNotificationLaunchApp ?? false) &&
          payload != null) {
        _pendingWordId = _parseWordId(payload);
      }
    }

    _initialized = true;
  }

  /// Call once after MainShellScreen mounts to open any cold-start notification word.
  void consumePendingNavigation() {
    final wordId = _pendingWordId;
    if (wordId == null) return;
    _pendingWordId = null;
    _navigateToWord(wordId);
  }

  void _handleNotificationResponse(NotificationResponse response) {
    final wordId = _parseWordId(response.payload);
    if (wordId != null) {
      _navigateToWord(wordId);
    }
  }

  int? _parseWordId(String? payload) {
    if (payload == null || !payload.startsWith('word:')) return null;
    return int.tryParse(payload.substring(5));
  }

  void _navigateToWord(int wordId) {
    final nav = _navigatorKey?.currentState;
    if (nav == null) {
      _pendingWordId = wordId;
      return;
    }

    nav.push(
      MaterialPageRoute(builder: (_) => WordDetailScreen(wordId: wordId)),
    );
  }

  /// Requests OS notification + Android exact-alarm permissions.
  Future<bool> requestPermission() async {
    if (!isSupported) return false;

    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidImpl != null) {
      final granted = await androidImpl.requestNotificationsPermission();
      if (granted == false) return false;

      final canExact =
          await androidImpl.canScheduleExactNotifications() ?? false;
      if (!canExact) {
        await androidImpl.requestExactAlarmsPermission();
      }
      return true;
    }

    final iosImpl = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (iosImpl != null) {
      final granted = await iosImpl.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }

    return true;
  }

  /// Cancels existing reminders and schedules a fresh 7-day Word of the Day queue.
  Future<void> scheduleRollingWordOfTheDay({
    required int hour,
    required int minute,
    Locale locale = const Locale('bal'),
  }) async {
    if (!isSupported) return;

    await cancelAll();

    if (Platform.isAndroid) {
      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidImpl != null) {
        final canExact =
            await androidImpl.canScheduleExactNotifications() ?? false;
        if (!canExact) {
          await androidImpl.requestExactAlarmsPermission();
        }
      }
    }

    final l10n = lookupAppLocalizations(locale);
    final words = await _pickDailyWords(_queueDays);
    if (words.isEmpty) return;

    final now = DateTime.now();
    var firstSlot = DateTime(now.year, now.month, now.day, hour, minute);
    if (!firstSlot.isAfter(now)) {
      firstSlot = firstSlot.add(const Duration(days: 1));
    }

    for (int i = 0; i < words.length; i++) {
      final entry = words[i];
      final slotLocal = firstSlot.add(Duration(days: i));
      final headword = entry.fullWordWithSymbols.isNotEmpty
          ? entry.fullWordWithSymbols
          : entry.fullWord;
      final cleanMeaning = QuizQuestion.formatOptionDefinition(entry);
      final titleText = l10n.wordOfTheDayNotificationTitle(headword);

      if (Platform.isAndroid) {
        await _rtlChannel.invokeMethod<void>('scheduleNotification', {
          'id': _baseNotificationId + i,
          'wordId': entry.id,
          'title': titleText,
          'body': cleanMeaning,
          'triggerAtMillis': slotLocal.millisecondsSinceEpoch,
          'isTest': false,
        });
      } else {
        final scheduledTz = tz.TZDateTime.from(slotLocal.toUtc(), tz.UTC);
        const darwinDetails = DarwinNotificationDetails();
        await _plugin.zonedSchedule(
          id: _baseNotificationId + i,
          title: titleText,
          body: cleanMeaning,
          scheduledDate: scheduledTz,
          notificationDetails: const NotificationDetails(iOS: darwinDetails),
          payload: 'word:${entry.id}',
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    }
  }

  Future<void> cancelAll() async {
    if (!isSupported) return;

    if (Platform.isAndroid) {
      await _rtlChannel.invokeMethod<void>('cancelAll');
    }
    for (int i = 0; i < _queueDays; i++) {
      await _plugin.cancel(id: _baseNotificationId + i);
    }
  }

  /// Debug helper: returns `null` when scheduled successfully, or a diagnostic
  /// reason if permission/scheduling was blocked.
  Future<String?> triggerDebugWordNotification({
    Duration delay = const Duration(seconds: 5),
    Locale locale = const Locale('bal'),
  }) async {
    if (!isSupported) {
      return 'یات‌دھانی ایوک ءَ موبائل ءِ سر ءَ کار کنت';
    }

    try {
      final granted = await requestPermission();
      if (!granted) {
        return 'یات‌دھانی ءِ اجازت بند اِنت (Notifications denied)';
      }

      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidImpl != null) {
        final canExact =
            await androidImpl.canScheduleExactNotifications() ?? false;
        if (!canExact) {
          await androidImpl.requestExactAlarmsPermission();
          return '«Alarms & reminders» ءِ اجازت ءَ پچ کن ءُ پدا تست کن';
        }
      }

      final l10n = lookupAppLocalizations(locale);
      final words = await _pickDailyWords(1);
      if (words.isEmpty) {
        return 'گال دست نہ کپت';
      }

      final entry = words.first;
      final headword = entry.fullWordWithSymbols.isNotEmpty
          ? entry.fullWordWithSymbols
          : entry.fullWord;
      final cleanMeaning = QuizQuestion.formatOptionDefinition(entry);
      final titleText = l10n.wordOfTheDayNotificationTitle(headword);
      final triggerTime = DateTime.now().add(delay);

      if (Platform.isAndroid) {
        await _rtlChannel.invokeMethod<void>('scheduleNotification', {
          'id': 9999,
          'wordId': entry.id,
          'title': titleText,
          'body': cleanMeaning,
          'triggerAtMillis': triggerTime.millisecondsSinceEpoch,
          'isTest': true,
        });
      } else {
        final scheduledTz = tz.TZDateTime.from(triggerTime.toUtc(), tz.UTC);
        const darwinDetails = DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentSound: true,
        );
        await _plugin.zonedSchedule(
          id: 9999,
          title: titleText,
          body: cleanMeaning,
          scheduledDate: scheduledTz,
          notificationDetails: const NotificationDetails(iOS: darwinDetails),
          payload: 'word:${entry.id}',
          androidScheduleMode: AndroidScheduleMode.alarmClock,
        );
      }

      return null;
    } catch (e) {
      return 'ردی: $e';
    }
  }

  Future<List<WordEntry>> _pickDailyWords(int count) async {
    try {
      final db = await DictionaryDbService.instance.database;
      final rows = await db.query(
        'sayadganj',
        where:
            "TRIM(full_word) != '' "
            'AND LENGTH(TRIM(definition)) <= 220 '
            "AND full_word_with_symbols NOT LIKE '%✪%'",
        orderBy: 'RANDOM()',
        limit: count < 4 ? 25 : count * 6,
      );

      final eligible =
          rows
              .map(WordEntry.fromMap)
              .where(QuizQuestion.isQuizEligible)
              .toList()
            ..shuffle(Random());

      return eligible.take(count).toList();
    } catch (_) {
      return const [];
    }
  }
}
