import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/error_text.dart';
import '../../core/l10n/log_value_labels.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/widgets/animate_widgets.dart';
import '../../models/log_values.dart';
import '../../models/supplement_plan.dart';
import '../../providers/supplement_provider.dart';
import '../../services/api/supplement_api.dart';
import '../home/widgets/log_sheets/_sheet_base.dart';
import '../home/widgets/log_sheets/supplement_log_sheet.dart';

/// "My supplements": what the user plans to take, and on which days (Me → MY SUPPLEMENTS).
class SupplementPlanScreen extends ConsumerWidget {
  const SupplementPlanScreen({super.key});

  Future<void> _openItem(BuildContext context, [SupplementPlanItem? item]) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: MirrorColors.bg,
        builder: (_) => PlanItemSheet(item: item),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final plan = ref.watch(supplementPlanProvider);
    // Today's status by plan item id; empty until loaded (or if it fails).
    final today = {
      for (final i in ref.watch(todaySupplementsProvider).valueOrNull?.items ?? const [])
        i.id: i,
    };
    return Scaffold(
      backgroundColor: MirrorColors.bg,
      body: SafeArea(
        child: Column(children: [
          _Masthead(title: s.supplementPlanMasthead),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                  MirrorSpacing.pagePad, 24, MirrorSpacing.pagePad, 56),
              children: [
                Text(s.supplementPlanIntro,
                    style: MirrorText.bodyS.copyWith(color: MirrorColors.text2)),
                const EditorialDivider(),
                ...switch (plan) {
                  AsyncData(:final value) => [
                    if (value.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(s.supplementPlanEmpty, style: MirrorText.caption),
                      ),
                    for (final item in value)
                      _PlanRow(
                        item: item,
                        today: today[item.id],
                        onTap: () => _openItem(context, item),
                        onLog: () => showSupplementLogSheet(context,
                            initialSupplement: item.supplement),
                      ),
                    const SizedBox(height: 16),
                    if (value.length >= kSupplementPlanMax)
                      Text(s.errorSupplementPlanLimit(kSupplementPlanMax),
                          style: MirrorText.caption)
                    else
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          key: const ValueKey('supplement-plan-add'),
                          style: TextButton.styleFrom(padding: EdgeInsets.zero),
                          onPressed: () => _openItem(context),
                          child: Text(s.supplementPlanAdd,
                              style: MirrorText.body.copyWith(color: MirrorColors.text1)),
                        ),
                      ),
                  ],
                  AsyncError() => [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => ref.invalidate(supplementPlanProvider),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(s.supplementPlanLoadFailed, style: MirrorText.caption),
                      ),
                    ),
                  ],
                  _ => [
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: CircularProgressIndicator(
                          color: MirrorColors.text1, strokeWidth: 1)),
                    ),
                  ],
                },
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class _Masthead extends StatelessWidget {
  const _Masthead({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Column(children: [
    Padding(
      padding: const EdgeInsets.fromLTRB(
          MirrorSpacing.pagePad, 20, MirrorSpacing.pagePad, 12),
      child: Row(children: [
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 16, color: MirrorColors.text3),
        ),
        Expanded(
          child: Text(title,
              style: MirrorText.overline.copyWith(
                  color: MirrorColors.gold, fontSize: 11, letterSpacing: 4.0),
              textAlign: TextAlign.center),
        ),
        const SizedBox(width: 16),
      ]),
    ),
    Container(
      height: 1.5,
      margin: const EdgeInsets.symmetric(horizontal: MirrorSpacing.pagePad),
      color: MirrorColors.divider,
    ),
  ]);
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({required this.item, required this.today, required this.onTap,
      required this.onLog});
  final SupplementPlanItem item;
  /// Null when the item isn't planned for today.
  final TodaySupplement? today;
  final VoidCallback onTap;
  final VoidCallback onLog;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(supplementLabel(s, item.supplement),
                  style: MirrorText.body.copyWith(color: MirrorColors.text1)),
              const SizedBox(height: 3),
              Text(supplementDaysLabel(context, item.daysOfWeek), style: MirrorText.caption),
            ]),
          ),
          if (today case final t?)
            t.done
                ? Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Text(s.supplementLoggedToday, style: MirrorText.caption),
                  )
                : TextButton(
                    key: ValueKey('supplement-log-${item.id}'),
                    onPressed: onLog,
                    child: Text(s.supplementLogAction,
                        style: MirrorText.label.copyWith(color: MirrorColors.gold)),
                  ),
          const SizedBox(width: 8),
          const Icon(Icons.edit_outlined, size: 14, color: MirrorColors.text3),
        ]),
      ),
    );
  }
}

/// Short weekday name for an ISO weekday (1 = Monday): 周一 / Mon.
String weekdayShort(BuildContext context, int isoDay) =>
    // 2024-01-01 was a Monday.
    DateFormat.E(Localizations.localeOf(context).toLanguageTag())
        .format(DateTime(2024, 1, isoDay));

/// "Every day", or the days in order: 周一 · 周三 / Mon · Wed.
String supplementDaysLabel(BuildContext context, List<int> days) =>
    days.length == 7
        ? S.of(context).supplementEveryDay
        : [for (final d in days) weekdayShort(context, d)].join(' · ');

/// Adds a plan item, or edits or deletes [item].
class PlanItemSheet extends ConsumerStatefulWidget {
  const PlanItemSheet({super.key, this.item});
  final SupplementPlanItem? item;

  @override
  ConsumerState<PlanItemSheet> createState() => _PlanItemSheetState();
}

class _PlanItemSheetState extends ConsumerState<PlanItemSheet> {
  late String? _preset = SupplementValue.all.contains(widget.item?.supplement)
      ? widget.item!.supplement : null;
  late final _customCtrl = TextEditingController(
      text: _preset == null ? widget.item?.supplement ?? '' : '');
  late final Set<int> _days = {...widget.item?.daysOfWeek ?? kEveryDay};
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  /// The value to store: the chosen preset, a typed name that is a preset's label in either
  /// language (stored as the preset), or the typed name.
  String? _supplement() {
    if (_preset != null) return _preset;
    final typed = cleanSupplementName(_customCtrl.text);
    if (typed.isEmpty) return null;
    return supplementPresetFor(typed) ?? typed;
  }

  Future<void> _run(Future<void> Function(SupplementApi api) action) async {
    final s = S.of(context);
    setState(() { _busy = true; _error = null; });
    try {
      await action(ref.read(supplementApiProvider));
      ref.invalidate(supplementPlanProvider);
      ref.invalidate(todaySupplementsProvider);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e is SupplementException ? serverErrorText(s, e) : s.errorNetwork;
      });
    }
  }

  void _save() {
    final s = S.of(context);
    final supplement = _supplement();
    if (supplement == null) return setState(() => _error = s.supplementPlanChooseOne);
    if (_days.isEmpty) return setState(() => _error = s.supplementPlanChooseDay);
    final days = _days.toList()..sort();
    // Show the stored preset when a typed label was turned into one.
    if (SupplementValue.all.contains(supplement) && _preset == null) {
      setState(() { _preset = supplement; _customCtrl.clear(); });
    }
    final item = widget.item;
    _run((api) => item == null
        ? api.add(supplement, days)
        : api.update(item.id, supplement, days));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final editing = widget.item != null;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(MirrorSpacing.pagePad, 16, MirrorSpacing.pagePad,
            16 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(editing ? s.supplementPlanEditTitle : s.supplementPlanAddTitle,
                  style: MirrorText.label, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Text(s.supplementSelectTitle, style: MirrorText.overline),
              const SizedBox(height: 12),
              Wrap(runSpacing: 8, children: [
                for (final v in SupplementValue.all)
                  MirrorChip(
                    label: supplementLabel(s, v),
                    // A typed preset label shows its chip selected; it is stored as the preset.
                    selected: _preset == v
                        || (_preset == null && supplementPresetFor(_customCtrl.text) == v),
                    onTap: () => setState(() {
                      _preset = _preset == v ? null : v;
                      if (_preset != null) _customCtrl.clear();
                    }),
                  ),
              ]),
              const SizedBox(height: 16),
              TextField(
                key: const ValueKey('supplement-plan-custom'),
                controller: _customCtrl,
                maxLength: kSupplementNameMax,
                onChanged: (_) => setState(() => _preset = null),
                style: MirrorText.body.copyWith(color: MirrorColors.text1),
                decoration: sheetInputDecoration(s.supplementNameField,
                    hint: s.supplementNameHint),
              ),
              const SizedBox(height: 8),
              Text(s.supplementPlanDays, style: MirrorText.overline),
              const SizedBox(height: 12),
              Wrap(runSpacing: 8, children: [
                MirrorChip(
                  label: s.supplementEveryDay,
                  selected: _days.length == 7,
                  onTap: () => setState(() => _days.addAll(kEveryDay)),
                ),
                for (final d in kEveryDay)
                  MirrorChip(
                    label: weekdayShort(context, d),
                    selected: _days.contains(d),
                    trailingPad: 14,
                    onTap: () => setState(() {
                      _days.contains(d) ? _days.remove(d) : _days.add(d);
                    }),
                  ),
              ]),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: MirrorText.body.copyWith(color: MirrorColors.gold)),
              ],
              const SizedBox(height: 16),
              // Buttons in Expanded: the theme's ElevatedButton has an infinite minimum width.
              Row(children: [
                Expanded(
                  child: editing
                      ? TextButton(
                          onPressed: _busy
                              ? null
                              : () => _run((api) => api.delete(widget.item!.id)),
                          child: Text(s.supplementPlanDelete,
                              style: MirrorText.body.copyWith(color: MirrorColors.text3)),
                        )
                      : TextButton(
                          onPressed: _busy ? null : () => Navigator.of(context).pop(),
                          child: Text(s.cancelBtn,
                              style: MirrorText.body.copyWith(color: MirrorColors.text3)),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    key: const ValueKey('supplement-plan-save'),
                    onPressed: _busy ? null : _save,
                    child: _busy
                        ? const SizedBox(width: 16, height: 16,
                            child: CircularProgressIndicator(
                                color: MirrorColors.bg, strokeWidth: 1.5))
                        : Text(s.btnSave),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
