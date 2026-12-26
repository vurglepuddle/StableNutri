import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/notification_service.dart';
import 'package:opennutritracker/features/cycle/domain/cycle_data.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:uuid/uuid.dart';

class CycleRepository extends ChangeNotifier {
  final HiveDBProvider db;
  final NotificationService notifications;
  S? _labels;
  Future<void> _reminders = Future.value();
  bool reminderFailed = false;
  bool _disposed = false;

  CycleRepository(this.db, this.notifications) {
    db.addListener(_profileChanged);
  }

  CycleData get data {
    final raw = db.cycleBox.get('data');
    return raw == null ? const CycleData() : CycleData.decode(raw);
  }

  Future<void> save(CycleData next, {required int generation}) async {
    if (db.restorePending || db.activeProfileGeneration != generation) {
      throw StateError('Profile changed');
    }
    next.validate(today: DateTime.now());
    final previous = data;
    final newlyDue =
        !previous.enabled ||
        !previous.reminderEnabled ||
        previous.pending?.id != next.pending?.id ||
        previous.checkInDay != next.checkInDay ||
        previous.reminderHour != next.reminderHour ||
        previous.reminderMinute != next.reminderMinute;
    final box = db.cycleBox;
    await box.put('data', next.encode());
    if (generation != db.activeProfileGeneration) return;
    notifyListeners();
    _schedule(newlyDue: newlyDue);
    await _reminders;
  }

  // Bind the action to the active profile, record and particular question.
  // Keep names, profile ids and dates out of the notification payload.
  String _token(CycleData state) => const Uuid().v5(
    Namespace.url.value,
    'cycle/${db.activeProfileId}/${state.pending!.id}/'
    '${state.pending!.start}/${state.checkInDay}',
  );

  /// An old notification can only show its still-unanswered question.
  /// Never turn a delayed tap into an end date for a different day.
  Future<bool> handleCheckIn(CycleCheckIn response) async {
    if (_disposed || db.restorePending) return false;
    final generation = db.activeProfileGeneration;
    final state = data;
    if (!state.enabled ||
        !state.reminderEnabled ||
        state.pending == null ||
        response.token != _token(state)) {
      return false;
    }
    final today = cycleDate(DateTime.now());
    final answer = response.ended;
    if (answer != null && state.checkInDay == today) {
      await save(
        state.answerCheckIn(ended: answer, day: today),
        generation: generation,
      );
    }
    return !_disposed &&
        !db.restorePending &&
        generation == db.activeProfileGeneration;
  }

  void useLabels(S labels) {
    _labels = labels;
    _schedule();
  }

  void _profileChanged() {
    notifyListeners();
    _schedule(newlyDue: true);
  }

  void _schedule({bool newlyDue = false}) {
    _reminders = _reminders
        .then((_) async {
          if (_disposed || db.restorePending) return;
          final state = data;
          final labels = _labels;
          final enabled =
              state.enabled && state.reminderEnabled && labels != null;
          final start = state.expectedStart;
          final due = state.checkInDay;
          final now = DateTime.now();
          DateTime at(DateTime date, {int offset = 0}) => DateTime(
            date.year,
            date.month,
            date.day + offset,
            state.reminderHour,
            state.reminderMinute,
          );
          final before = enabled && start != null
              ? at(start, offset: -3)
              : null;
          final question =
              enabled && due != null && !due.isBefore(cycleDate(now))
              ? at(due)
              : null;
          final title = labels?.cycleLabel ?? 'Cycle';
          await Future.wait([
            notifications.scheduleCycleReminder(
              when: before != null && before.isAfter(now) ? before : null,
              title: title,
              body: labels?.cycleReminderBody ?? '',
            ),
            notifications.scheduleCycleCheckIn(
              when: question,
              token: question == null ? null : _token(state),
              title: title,
              body: labels?.cycleCheckIn ?? '',
              yes: labels?.cycleCheckInYes ?? '',
              no: labels?.cycleCheckInNo ?? '',
              newlyDue: newlyDue,
            ),
          ]);
          reminderFailed = false;
        })
        .catchError((Object error) {
          reminderFailed = true;
        })
        .whenComplete(() {
          if (!_disposed) notifyListeners();
        });
  }

  @override
  void dispose() {
    _disposed = true;
    db.removeListener(_profileChanged);
    super.dispose();
  }
}
