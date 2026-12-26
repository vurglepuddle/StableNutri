import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:logging/logging.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// A tap on the body has no answer and opens the in-app question.
typedef CycleCheckIn = ({String token, bool? ended});

class NotificationService {
  static const int _dailyReminderId = 0;
  static const int _fastingCompleteId = 1;
  static const int _cycleStartId = 2;
  static const int _cycleEndId = 3;
  static const _cycleCategory = 'cycle_check_in';
  static const _yes = 'cycle_ended';
  static const _no = 'cycle_continues';
  static const _cycleChannelId = 'cycle_reminder';
  // Channel IDs are stable, locale-independent handles the OS keys each
  // channel by — they must never be translated. The user-facing channel
  // name and description are passed in localized by the caller (see
  // scheduleDailyReminder / scheduleFastingComplete), since they surface in
  // the system notification settings.
  static const String _channelId = 'daily_reminder';
  static const String _fastingChannelId = 'fasting_complete';

  final _log = Logger('NotificationService');
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Future<void>? _initializing;
  final _checkIns = StreamController<CycleCheckIn>.broadcast();
  Stream<CycleCheckIn> get cycleCheckIns => _checkIns.stream;
  bool _launchChecked = false;
  (String, String)? _categoryLabels;

  /// Initializes the plugin. Must be called before any other method.
  Future<void> initialize() =>
      _initializing ??= _initialize().catchError((Object error) {
        _initializing = null;
        throw error;
      });

  Future<void> _initialize() async {
    tz.initializeTimeZones();
    final timeZone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timeZone.identifier));
    await _registerActions();
    _log.fine('NotificationService initialized');
  }

  Future<void> _registerActions({(String, String)? labels}) async {
    // The status bar shows only a white silhouette, so reminders use the
    // stones on their own rather than the full launcher icon.
    const androidSettings = AndroidInitializationSettings(
      '@drawable/ic_stat_stable',
    );
    final iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: [
        if (labels != null)
          DarwinNotificationCategory(
            _cycleCategory,
            actions: [
              for (final (id, label) in [(_yes, labels.$1), (_no, labels.$2)])
                DarwinNotificationAction.plain(
                  id,
                  label,
                  options: const {
                    DarwinNotificationActionOption.foreground,
                    DarwinNotificationActionOption.authenticationRequired,
                  },
                ),
            ],
          ),
      ],
    );
    final initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _onResponse,
    );
    _categoryLabels = labels;
  }

  void _onResponse(NotificationResponse response) {
    final token = response.payload;
    if (response.id != _cycleEndId || token == null || token.isEmpty) return;
    final answer = switch (response.actionId) {
      _yes => true,
      _no => false,
      _ => null,
    };
    _checkIns.add((token: token, ended: answer));
  }

  /// Foreground actions run on the same isolate as the active encrypted
  /// profile. A cold launch uses a separate plugin entry point exactly once.
  Future<void> deliverLaunchCheckIn() async {
    if (_launchChecked) return;
    _launchChecked = true;
    await initialize();
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch != null && launch.didNotificationLaunchApp) {
      final response = launch.notificationResponse;
      if (response != null) _onResponse(response);
    }
  }

  /// Requests the OS notification permission (Android 13+ / iOS).
  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      final granted = await android.requestNotificationsPermission();
      return granted ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      final granted = await ios.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }
    return false;
  }

  /// Schedules a daily recurring notification at [hour]:[minute].
  Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
    required String title,
    required String body,
    required String channelName,
    required String channelDescription,
  }) async {
    await _ensureInitialized();
    await _plugin.cancel(id: _dailyReminderId);

    final androidDetails = AndroidNotificationDetails(
      _channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    const iosDetails = DarwinNotificationDetails();
    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final scheduledDate = computeNextOccurrence(
      tz.TZDateTime.now(tz.local),
      hour,
      minute,
    );

    await _plugin.zonedSchedule(
      id: _dailyReminderId,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
    _log.fine('Daily reminder scheduled at $hour:$minute');
  }

  /// Cancels any pending daily reminder.
  Future<void> cancelDailyReminder() async {
    await _ensureInitialized();
    await _plugin.cancel(id: _dailyReminderId);
    _log.fine('Daily reminder cancelled');
  }

  /// Schedules a one-shot notification for the moment a fasting session is
  /// expected to reach its target. The OS owns delivery from here, so the
  /// app doesn't need to be running. Calling this twice replaces the
  /// previously-scheduled ping.
  Future<void> scheduleFastingComplete({
    required DateTime when,
    required String title,
    required String body,
    required String channelName,
    required String channelDescription,
  }) async {
    await _ensureInitialized();
    await _plugin.cancel(id: _fastingCompleteId);

    final scheduled = tz.TZDateTime.from(when, tz.local);
    final androidDetails = AndroidNotificationDetails(
      _fastingChannelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    const iosDetails = DarwinNotificationDetails();
    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _plugin.zonedSchedule(
      id: _fastingCompleteId,
      title: title,
      body: body,
      scheduledDate: scheduled,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
    _log.fine('Fasting-complete notification scheduled for $scheduled');
  }

  /// Cancels any pending fasting-complete notification.
  Future<void> cancelFastingComplete() async {
    await _ensureInitialized();
    await _plugin.cancel(id: _fastingCompleteId);
    _log.fine('Fasting-complete notification cancelled');
  }

  Future<void> scheduleCycleReminder({
    required DateTime? when,
    required String title,
    required String body,
  }) async {
    await _ensureInitialized();
    await _plugin.cancel(id: _cycleStartId);
    if (when == null || !when.isAfter(DateTime.now())) return;
    await _plugin.zonedSchedule(
      id: _cycleStartId,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _cycleChannelId,
          title,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  /// The two cycle reminders are independent one-shots. Keep an already
  /// delivered question available when the app resumes later the same day.
  Future<void> scheduleCycleCheckIn({
    required DateTime? when,
    required String? token,
    required String title,
    required String body,
    required String yes,
    required String no,
    required bool newlyDue,
  }) async {
    await initialize();
    if (when == null || token == null) {
      await _plugin.cancel(id: _cycleEndId);
      return;
    }
    final labels = (yes, no);
    if (defaultTargetPlatform == TargetPlatform.iOS &&
        _categoryLabels != labels) {
      await _registerActions(labels: labels);
    }
    final now = DateTime.now();
    final lateToday =
        !when.isAfter(now) &&
        when.year == now.year &&
        when.month == now.month &&
        when.day == now.day;
    if (lateToday && !newlyDue) return;
    await _plugin.cancel(id: _cycleEndId);
    if (!lateToday && !when.isAfter(now)) return;
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _cycleChannelId,
        title,
        visibility: NotificationVisibility.secret,
        actions: [
          AndroidNotificationAction(_yes, yes, showsUserInterface: true),
          AndroidNotificationAction(_no, no, showsUserInterface: true),
        ],
      ),
      iOS: const DarwinNotificationDetails(categoryIdentifier: _cycleCategory),
    );
    if (lateToday) {
      // A one-day duration or backdated start can make the question due
      // immediately, after the chosen reminder time has passed.
      await _plugin.show(
        id: _cycleEndId,
        title: title,
        body: body,
        payload: token,
        notificationDetails: details,
      );
      return;
    }
    await _plugin.zonedSchedule(
      id: _cycleEndId,
      title: title,
      body: body,
      payload: token,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  /// Cancels every notification this app has scheduled.
  ///
  /// For the delete-all path, which must not leave an alarm behind that
  /// outlives the record of it. Deliberately not a list of the ids above: a
  /// notification added later would not be on such a list, and the omission
  /// would surface as a ping on a stranger's phone weeks afterwards rather
  /// than as anything a test or a reviewer would catch. `cancelAll` reaches
  /// only this app's own notifications.
  Future<void> cancelAllScheduled() async {
    await _ensureInitialized();
    await _plugin.cancelAll();
    _log.fine('All scheduled notifications cancelled');
  }

  Future<void> _ensureInitialized() => initialize();

  /// Returns the next [tz.TZDateTime] at [hour]:[minute] in the same location
  /// as [now]. If today's slot has already passed (or matches `now` exactly),
  /// rolls forward to the next day. Pure function — extracted from
  /// [scheduleDailyReminder] so it can be unit-tested across timezones / DST
  /// transitions without touching the notification plugin.
  static tz.TZDateTime computeNextOccurrence(
    tz.TZDateTime now,
    int hour,
    int minute,
  ) {
    var scheduled = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
