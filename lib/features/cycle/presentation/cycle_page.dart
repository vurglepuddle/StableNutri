import 'dart:async';

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/features/cycle/presentation/cycle_card.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/cycle/data/cycle_repository.dart';
import 'package:opennutritracker/features/cycle/domain/cycle_data.dart';
import 'package:opennutritracker/features/cycle/presentation/cycle_calendar.dart';
import 'package:opennutritracker/features/cycle/presentation/cycle_forms.dart';
import 'package:opennutritracker/generated/l10n.dart';

String _date(BuildContext context, DateTime date) =>
    cycleDateLabel(context, date);

Future<void> _save(
  BuildContext context,
  CycleRepository repo,
  CycleData data,
  int generation, {
  CycleData? original,
}) async {
  try {
    // A foreground notification can be answered while an editor is open.
    if (original != null && original.encode() != repo.data.encode()) {
      throw StateError('Cycle dates changed');
    }
    await repo.save(data, generation: generation);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(S.of(context).cycleSaveFailed)));
    }
  }
}

class CyclePage extends StatefulWidget {
  const CyclePage({super.key});

  @override
  State<CyclePage> createState() => _CyclePageState();
}

class _CyclePageState extends State<CyclePage> {
  Timer? _midnight;

  @override
  void dispose() {
    _midnight?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = locator<CycleRepository>();
    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final s = S.of(context);
        final data = repo.data;
        _midnight?.cancel();
        if (!data.enabled) return const SizedBox.shrink();
        // An open tab can cross into or out of the check-in date without
        // resuming. Cycle uses local calendar days even for a shifted diary.
        _midnight = Timer(
          DayBoundaryCalc.untilNextDay(0),
          () => setState(() {}),
        );
        final expected = data.expectedStart;
        final generation = repo.db.activeProfileGeneration;
        final today = cycleDate(DayBoundaryCalc.clock());
        final text = Theme.of(context).textTheme;
        final pending = data.pending;
        final latest = data.sorted.lastOrNull;
        final canStart = pending == null || data.expiredOn(today);
        Future<void> setReminders(bool enabled) async {
          try {
            if (enabled) {
              await repo.notifications.initialize();
              if (!await repo.notifications.requestPermission()) {
                throw StateError('Permission denied');
              }
            }
            if (!context.mounted) return;
            await _save(
              context,
              repo,
              repo.data.copyWith(reminderEnabled: enabled),
              generation,
            );
          } catch (_) {
            if (context.mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(s.cycleReminderFailed)));
            }
          }
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (pending != null) ...[
              _CurrentCycle(
                data: data,
                repo: repo,
                today: today,
                enableReminders: () => setReminders(true),
              ),
              const SizedBox(height: 16),
            ],
            CycleCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.cycleEstimate, style: text.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    expected == null
                        ? s.cycleNoStart
                        : _date(context, expected),
                    style: expected == null
                        ? text.bodyLarge
                        : text.headlineSmall,
                  ),
                  if (expected != null && !expected.isAfter(today)) ...[
                    const SizedBox(height: 4),
                    Text(s.cycleUnconfirmed, style: text.bodySmall),
                  ],
                  if (canStart) ...[
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (latest?.end == today)
                          _CycleDialogButton(
                            identifier: 'cycle-correct-end',
                            onPressed: () =>
                                editPeriod(context, repo, record: latest),
                            child: Text(s.cycleEndedToday),
                          )
                        else
                          Semantics(
                            identifier: 'cycle-started',
                            child: FilledButton.icon(
                              icon: const Icon(Icons.add_rounded, size: 20),
                              label: Text(s.cycleStarted),
                              onPressed: () => editPeriod(context, repo),
                            ),
                          ),
                        if (expected != null && latest?.end != today)
                          _CycleDialogButton(
                            identifier: 'cycle-not-yet',
                            onPressed: () =>
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(s.cycleNotYetHint)),
                                ),
                            child: Text(s.cycleNotYet),
                          ),
                      ],
                    ),
                  ],
                  if (expected != null)
                    _CycleDialogButton(
                      identifier: 'cycle-change-expected',
                      child: Text(s.cycleChangeExpected),
                      onPressed: () async {
                        final selected = await pickCycleDate(
                          context,
                          title: s.cycleChangeExpected,
                          data: data,
                          initialDate: expected.isAfter(today)
                              ? expected
                              : today,
                          firstDate: today,
                          lastDate: DateTime(today.year + 2),
                        );
                        if (selected != null && context.mounted) {
                          await _save(
                            context,
                            repo,
                            repo.data.copyWith(expectedOverride: selected),
                            generation,
                          );
                        }
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            CycleCard(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  CycleCalendar(
                    data: data,
                    initialDay: today,
                    firstDay: DateTime(1900),
                    // Forecasts repeat for as far as the user scrolls.
                    lastDay: DateTime(today.year + 5),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(8, 8, 8, 12),
                    child: CycleCalendarLegend(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _CycleAverages(data: data),
            const SizedBox(height: 16),
            CycleCard(
              child: Column(
                children: [
                  _CycleSettingsRow(
                    identifier: 'cycle-backfill',
                    icon: Icons.playlist_add_rounded,
                    title: s.cycleAddPast,
                    onTap: () => editPeriod(context, repo, past: true),
                  ),
                  const Divider(height: 1),
                  _CycleSettingsRow(
                    identifier: 'cycle-setup',
                    icon: Icons.tune_rounded,
                    title: s.cycleSetup,
                    onTap: () async {
                      final result = await Navigator.of(context)
                          .push<CycleData>(
                            MaterialPageRoute(
                              builder: (_) => CycleSetupPage(data: data),
                            ),
                          );
                      if (result != null && context.mounted) {
                        await _save(
                          context,
                          repo,
                          result,
                          generation,
                          original: data,
                        );
                      }
                    },
                  ),
                  const Divider(height: 1),
                  _CycleSettingsRow(
                    identifier: 'cycle-calendar',
                    icon: Icons.calendar_today_rounded,
                    title: s.cycleCalendar,
                    onTap: () => Navigator.of(
                      context,
                    ).pushNamed(NavigationOptions.diaryRoute),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            CycleCard(
              child: Column(
                children: [
                  Semantics(
                    identifier: 'cycle-reminder-toggle',
                    child: SwitchListTile.adaptive(
                      title: Text(s.cycleReminder),
                      subtitle: Text(s.cycleReminderHint),
                      value: data.reminderEnabled,
                      onChanged: setReminders,
                    ),
                  ),
                  if (data.reminderEnabled) ...[
                    const Divider(height: 1),
                    _CycleSettingsRow(
                      identifier: 'cycle-reminder-time',
                      icon: Icons.schedule_rounded,
                      title: s.cycleReminderTime,
                      subtitle: TimeOfDay(
                        hour: data.reminderHour,
                        minute: data.reminderMinute,
                      ).format(context),
                      onTap: () async {
                        final time = await showTimePicker(
                          context: context,
                          cancelText: s.cycleCancel,
                          confirmText: s.buttonSaveLabel,
                          initialTime: TimeOfDay(
                            hour: data.reminderHour,
                            minute: data.reminderMinute,
                          ),
                        );
                        if (time != null && context.mounted) {
                          await _save(
                            context,
                            repo,
                            repo.data.copyWith(
                              reminderHour: time.hour,
                              reminderMinute: time.minute,
                            ),
                            generation,
                          );
                        }
                      },
                    ),
                  ],
                  if (repo.reminderFailed)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(s.cycleReminderFailed),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _CycleHistory(
              key: const ValueKey('cycle-history'),
              repo: repo,
              data: data,
            ),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }
}

class _CurrentCycle extends StatelessWidget {
  final CycleData data;
  final CycleRepository repo;
  final DateTime today;
  final VoidCallback enableReminders;
  const _CurrentCycle({
    required this.data,
    required this.repo,
    required this.today,
    required this.enableReminders,
  });

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final text = Theme.of(context).textTheme;
    final record = data.pending!;
    final due = data.checkInDay!;
    final expired = due.isBefore(today);
    final generation = repo.db.activeProfileGeneration;

    Future<void> answer(DateTime day, {bool ended = true}) => _save(
      context,
      repo,
      data.answerCheckIn(ended: ended, day: day),
      generation,
      original: data,
    );

    return CycleCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            due == today
                ? s.cycleCheckIn
                : expired
                ? s.cycleEndUnconfirmed
                : s.cycleOngoing,
            style: text.titleLarge,
          ),
          const SizedBox(height: 8),
          Text('${s.cycleStart} · ${_date(context, record.start)}'),
          if (due != today)
            Text('${s.cycleEndEstimate} · ${_date(context, due)}'),
          if (record.continuedThrough == today)
            Text(s.cycleCheckInTomorrow, style: text.bodySmall),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Semantics(
                identifier: 'cycle-stop',
                child: FilledButton(
                  onPressed: () => answer(expired ? due : today),
                  child: Text(
                    expired
                        ? s.cycleEndConfirm(_date(context, due))
                        : due == today
                        ? s.cycleCheckInYes
                        : s.cycleStopToday,
                  ),
                ),
              ),
              if (due == today)
                Semantics(
                  identifier: 'cycle-continue',
                  child: OutlinedButton(
                    onPressed: () => answer(today, ended: false),
                    child: Text(s.cycleCheckInNo),
                  ),
                ),
              _CycleDialogButton(
                identifier: 'cycle-pick-end',
                child: Text(s.cyclePickEnd),
                onPressed: () async {
                  final last = await pickCycleDate(
                    context,
                    title: s.cyclePickEnd,
                    data: data,
                    initialDate: expired ? due : today,
                    firstDate: record.start,
                    lastDate: today,
                  );
                  if (last != null && context.mounted) await answer(last);
                },
              ),
              _CycleDialogButton(
                identifier: 'cycle-edit-current',
                onPressed: () => editPeriod(context, repo, record: record),
                child: Text(s.cycleEdit),
              ),
            ],
          ),
          if (!expired && !data.reminderEnabled) ...[
            const Divider(height: 24),
            Text(s.cycleReminderHint, style: text.bodySmall),
            _CycleDialogButton(
              identifier: 'cycle-enable-reminders',
              onPressed: enableReminders,
              child: Text(s.cycleEnableReminders),
            ),
          ],
        ],
      ),
    );
  }
}

class _CycleSettingsRow extends StatelessWidget {
  final String identifier;
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  const _CycleSettingsRow({
    required this.identifier,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });
  @override
  Widget build(BuildContext context) => Semantics(
    identifier: identifier,
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: Icon(
        icon,
        color: Theme.of(context).colorScheme.primary,
        size: 22,
      ),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    ),
  );
}

Future<void> editPeriod(
  BuildContext context,
  CycleRepository repo, {
  PeriodRecord? record,
  bool past = false,
}) async {
  final generation = repo.db.activeProfileGeneration;
  final original = repo.data;
  final result = await Navigator.of(context).push<CycleData>(
    MaterialPageRoute(
      builder: (_) =>
          PeriodEditorPage(data: original, record: record, past: past),
    ),
  );
  if (result != null && context.mounted) {
    await _save(context, repo, result, generation, original: original);
  }
}

/// Averages sit in a soft bubble below the calendar; the rules are one tap away.
class _CycleAverages extends StatelessWidget {
  final CycleData data;
  const _CycleAverages({required this.data});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    final muted = theme.textTheme.bodySmall?.copyWith(color: palette.textMuted);
    final format = NumberFormat(
      '0.#',
      Localizations.localeOf(context).toString(),
    );
    Widget stat(String label, double days) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: format.format(days),
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: palette.textStrong,
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextSpan(
                text: ' ${s.cycleDaysUnit(days)}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: palette.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: muted),
      ],
    );
    return Semantics(
      identifier: 'cycle-averages',
      container: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 8, 12),
        decoration: BoxDecoration(
          // Tinting the card surface keeps the sage clean on the warm canvas.
          color: Color.alphaBlend(
            cycleSage(context).withValues(alpha: 0.16),
            palette.surface,
          ),
          borderRadius: Dimens.borderRadiusXL,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 32,
              runSpacing: 16,
              children: [
                stat(s.cycleAverageInterval, data.averageCycle),
                stat(s.cycleAverageDuration, data.averagePeriod),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: data.unusualCycles > 0
                      ? Text(
                          s.cycleUnusualLeftOut(data.unusualCycles),
                          style: muted,
                        )
                      : const SizedBox.shrink(),
                ),
                Semantics(
                  identifier: 'cycle-averages-info',
                  child: IconButton(
                    tooltip: s.cycleAveragesInfo,
                    icon: Icon(
                      Icons.info_outline_rounded,
                      color: palette.textMuted,
                      size: 20,
                    ),
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(s.cycleAveragesInfo),
                        content: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.cycleObservationCounts(
                                  data.countedCycles.length,
                                  data.periodLengths.length.clamp(0, 6),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(s.cycleBasedOn),
                            ],
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(s.dialogOKLabel),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// History stays out of the way until asked for; it can grow long.
class _CycleHistory extends StatefulWidget {
  final CycleRepository repo;
  final CycleData data;
  const _CycleHistory({super.key, required this.repo, required this.data});

  @override
  State<_CycleHistory> createState() => _CycleHistoryState();
}

class _CycleHistoryState extends State<_CycleHistory>
    with AutomaticKeepAliveClientMixin {
  var open = false;

  // An open list survives scrolling back up to the calendar.
  @override
  bool get wantKeepAlive => open;

  Future<void> _remove(PeriodRecord row) async {
    final s = S.of(context);
    final repo = widget.repo;
    final generation = repo.db.activeProfileGeneration;
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.cycleDelete),
        content: Text(s.cycleDeleteBody),
        actions: [
          _CycleDialogButton(
            identifier: 'cycle-delete-cancel',
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.cycleCancel),
          ),
          _CycleDialogButton(
            identifier: 'cycle-delete-confirm',
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.cycleRemove),
          ),
        ],
      ),
    );
    if (remove == true && mounted) {
      final data = repo.data;
      await _save(
        context,
        repo,
        data.copyWith(
          records: data.records.where((r) => r.id != row.id).toList(),
          clearExpected: true,
        ),
        generation,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final s = S.of(context);
    final data = widget.data;
    return CycleCard(
      child: Column(
        children: [
          Semantics(
            identifier: 'cycle-history-toggle',
            expanded: open,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: Icon(
                Icons.history_rounded,
                color: Theme.of(context).colorScheme.primary,
                size: 22,
              ),
              title: Text(s.cycleHistory),
              trailing: AnimatedRotation(
                turns: open ? 0.25 : 0,
                duration: AppMotion.durationShort,
                curve: AppMotion.standard,
                child: const Icon(Icons.chevron_right_rounded),
              ),
              onTap: () => setState(() {
                open = !open;
                updateKeepAlive();
              }),
            ),
          ),
          AnimatedSize(
            duration: AppMotion.durationShort,
            curve: AppMotion.standard,
            alignment: Alignment.topCenter,
            child: !open
                ? const SizedBox(width: double.infinity)
                : Column(
                    children: [
                      const Divider(height: 1),
                      if (data.records.isEmpty)
                        ListTile(title: Text(s.cycleNoHistory)),
                      for (final row in data.sorted.reversed)
                        ListTile(
                          contentPadding: const EdgeInsets.only(
                            left: 16,
                            right: 4,
                          ),
                          title: Text(
                            row.end == null
                                ? '${_date(context, row.start)} · '
                                      '${!row.pending || data.expiredOn(DayBoundaryCalc.clock()) ? s.cycleEndUnconfirmed : s.cycleOngoing}'
                                : '${_date(context, row.start)} – '
                                      '${_date(context, row.end!)}',
                          ),
                          onTap: () =>
                              editPeriod(context, widget.repo, record: row),
                          trailing: Semantics(
                            identifier: 'cycle-delete-record',
                            child: IconButton(
                              tooltip: s.cycleDelete,
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _remove(row),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _CycleDialogButton extends StatelessWidget {
  final String identifier;
  final VoidCallback onPressed;
  final Widget child;
  const _CycleDialogButton({
    required this.identifier,
    required this.onPressed,
    required this.child,
  });
  @override
  Widget build(BuildContext context) => Semantics(
    identifier: identifier,
    child: TextButton(onPressed: onPressed, child: child),
  );
}
