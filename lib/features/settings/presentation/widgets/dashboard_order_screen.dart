import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/entity/dashboard_section.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// A separate editor keeps vertical dragging away from food and activity
/// gestures on Today. Back discards the draft, including an unsaved reset.
class DashboardOrderScreen extends StatefulWidget {
  const DashboardOrderScreen({
    super.key,
    required this.initialOrder,
    required this.onSave,
  });

  final List<DashboardSection> initialOrder;
  final Future<void> Function(List<DashboardSection> order) onSave;

  @override
  State<DashboardOrderScreen> createState() => _DashboardOrderScreenState();
}

class _DashboardOrderScreenState extends State<DashboardOrderScreen> {
  late List<DashboardSection> _order = [...widget.initialOrder];
  bool _saving = false;

  String _label(DashboardSection section, S s) => switch (section) {
    DashboardSection.water => s.trendsWaterLabel,
    DashboardSection.fasting => s.fastingTitle,
    DashboardSection.energy => s.mealEnergyLabel,
    DashboardSection.macros => s.dashboardMacrosLabel,
    DashboardSection.breakfast => s.breakfastLabel,
    DashboardSection.lunch => s.lunchLabel,
    DashboardSection.dinner => s.dinnerLabel,
    DashboardSection.snack => s.snackLabel,
    DashboardSection.activity => s.activityLabel,
  };

  void _move(int from, int to) {
    if (_saving || from == to) return;
    setState(() => _order.insert(to, _order.removeAt(from)));
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.onSave(List.unmodifiable(_order));
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.of(context).dashboardOrderSaveFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final labels = WidgetsLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        title: Text(
          s.dashboardOrderTitle,
          style: theme.textTheme.titleMedium,
          maxLines: 2,
        ),
      ),
      body: SafeArea(
        child: ReorderableListView.builder(
          padding: const EdgeInsets.all(Dimens.spacing16),
          header: Padding(
            padding: const EdgeInsets.only(bottom: Dimens.spacing16),
            child: Text(s.dashboardOrderHint),
          ),
          buildDefaultDragHandles: false,
          onReorderItem: _move,
          itemCount: _order.length,
          itemBuilder: (context, index) {
            final section = _order[index];
            final label = _label(section, s);
            return Padding(
              key: ValueKey(section),
              padding: const EdgeInsets.only(bottom: Dimens.spacing8),
              child: AppCard(
                borderRadius: Dimens.radiusM,
                padding: const EdgeInsets.symmetric(vertical: Dimens.spacing4),
                child: Row(
                  children: [
                    ReorderableDragStartListener(
                      index: index,
                      enabled: !_saving,
                      child: SizedBox.square(
                        dimension: Dimens.minTouchTarget,
                        child: Icon(
                          Icons.drag_indicator_rounded,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    Expanded(child: Text(label)),
                    IconButton(
                      tooltip: '${labels.reorderItemUp} · $label',
                      icon: const Icon(Icons.arrow_upward_rounded),
                      onPressed: _saving || index == 0
                          ? null
                          : () => _move(index, index - 1),
                    ),
                    IconButton(
                      tooltip: '${labels.reorderItemDown} · $label',
                      icon: const Icon(Icons.arrow_downward_rounded),
                      onPressed: _saving || index == _order.length - 1
                          ? null
                          : () => _move(index, index + 1),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(Dimens.spacing16),
        child: Wrap(
          alignment: WrapAlignment.end,
          spacing: Dimens.spacing12,
          runSpacing: Dimens.spacing8,
          children: [
            TextButton(
              onPressed: _saving
                  ? null
                  : () => setState(() => _order = [...DashboardSection.values]),
              child: Text(s.buttonResetLabel),
            ),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(s.buttonSaveLabel),
            ),
          ],
        ),
      ),
    );
  }
}
