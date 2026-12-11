import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/l10n/log_value_labels.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/animate_widgets.dart';
import '../../../../models/log_models.dart';
import '../../../../models/log_values.dart';
import '../../../../models/supplement_plan.dart';
import '../../../../providers/log_provider.dart';
import '../../../../providers/supplement_provider.dart';
import '../../../../services/api/log_api.dart';
import '_sheet_base.dart';

/// Opens the supplement log sheet the way the Home + button does. [initialSupplement] (a
/// stored value) starts selected: a preset among the chips, a custom name in the name field.
Future<void> showSupplementLogSheet(BuildContext context, {String? initialSupplement}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(sheetContext).viewInsets.bottom),
        child: SupplementLogSheet(initialSupplement: initialSupplement),
      ),
    );

class SupplementLogSheet extends ConsumerStatefulWidget {
  const SupplementLogSheet({super.key, this.initialSupplement});

  /// Opened from one of today's planned supplements: only that one starts selected.
  /// Without it, all of today's planned supplements not logged yet start selected.
  final String? initialSupplement;

  @override
  ConsumerState<SupplementLogSheet> createState() => _SupplementLogSheetState();
}

class _SupplementLogSheetState extends ConsumerState<SupplementLogSheet> {
  /// Stored values to log: presets (SupplementValue) and planned custom names.
  final Set<String> _selected = {};
  final _customCtrl  = TextEditingController();
  final _dosageCtrl  = TextEditingController();
  bool _isSaving     = false;
  /// Set once the user changes the selection, or it was set from initialSupplement.
  bool _selectionSet = false;
  bool _inInitState  = true;

  S get _s => S.of(context);

  @override
  void initState() {
    super.initState();
    final initial = widget.initialSupplement;
    if (initial != null) {
      _selectionSet = true;
      if (SupplementValue.all.contains(initial)) {
        _selected.add(initial);
      } else {
        _customCtrl.text = initial;
      }
    }
    // Today's planned supplements not logged yet start selected, once they have loaded.
    ref.listenManual(todaySupplementsProvider,
        (_, next) => _selectNotLogged(next.valueOrNull), fireImmediately: true);
    _customCtrl.addListener(() => setState(() {}));
    _inInitState = false;
  }

  void _selectNotLogged(TodaySupplements? today) {
    if (today == null || _selectionSet) return;
    _selectionSet = true;
    void select() => _selected.addAll([for (final i in today.notLogged) i.supplement]);
    _inInitState ? select() : setState(select);
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    _dosageCtrl.dispose();
    super.dispose();
  }

  /// The preset the custom name field names, in either language ("creatine " → 肌酸).
  String? get _typedPreset => supplementPresetFor(_customCtrl.text);

  /// What the name field will be logged as: the preset it names, or the cleaned name.
  String? get _typed {
    final typed = cleanSupplementName(_customCtrl.text);
    return typed.isEmpty ? null : (_typedPreset ?? typed);
  }

  static String _key(String name) => cleanSupplementName(name).toLowerCase();

  /// Whether [value] is what the name field holds (a preset's label, or a planned name).
  bool _typedIs(String value) {
    final typed = _typed;
    return typed != null && _key(typed) == _key(value);
  }

  bool _isSelected(String value) => _selected.contains(value) || _typedIs(value);

  void _toggle(String value) => setState(() {
    _selectionSet = true;
    if (_typedIs(value)) {
      _customCtrl.clear();          // the chip shown selected by the typed name
      _selected.remove(value);
    } else if (!_selected.remove(value)) {
      _selected.add(value);
    }
  });

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: MirrorText.bodyS),
      backgroundColor: MirrorColors.bg2,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
    ));
  }

  /// One entry per supplement. A typed preset name is logged as the preset, with the dosage;
  /// a typed name that is also selected is logged once, spelled as selected (the plan's).
  List<SupplementLogEntry> _entries() {
    final typed  = _typed;
    final dosage = _dosageCtrl.text.trim();
    final selectedTyped = _selected.where(_typedIs).firstOrNull;
    return [
      for (final name in _selected)
        if (!_typedIs(name)) SupplementLogEntry(name: name),
      if (typed != null)
        SupplementLogEntry(name: selectedTyped ?? typed, dosage: dosage.isEmpty ? null : dosage),
    ];
  }

  Future<void> _save() async {
    final items = _entries();
    if (items.isEmpty) {
      _showSnack(_s.supplementErrorEmpty);
      return;
    }
    final s = _s;   // the sheet closes before the snack is shown
    setState(() => _isSaving = true);
    try {
      await LogApi.instance.saveSupplements(items);
      ref.invalidate(todayStatsProvider);
      ref.invalidate(todaySupplementsProvider);
      if (mounted) {
        Navigator.pop(context);
        _showSnack(s.supplementSaved);
      }
    } catch (e) {
      if (mounted) _showSnack(s.saveFailedDetail('$e'));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SheetBase(
      title:    _s.supplementSheetTitle,
      isSaving: _isSaving,
      onSave:   _save,
      body:     _buildBody(),
    );
  }

  Widget _buildBody() {
    final notLogged = ref.watch(todaySupplementsProvider).valueOrNull?.notLogged ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (notLogged.isNotEmpty) ...[
          FadeSlideIn(
            delay: Duration.zero,
            child: _buildPlannedSection(notLogged),
          ),
          const EditorialDivider(topPad: 24, bottomPad: 24),
        ],
        FadeSlideIn(
          delay: Duration.zero,
          child: _buildPresetsSection(),
        ),
        const EditorialDivider(topPad: 24, bottomPad: 24),
        FadeSlideIn(
          delay: const Duration(milliseconds: 80),
          child: _buildCustomSection(),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  /// Today's planned supplements not logged yet.
  Widget _buildPlannedSection(List<TodaySupplement> notLogged) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_s.supplementTodayPlanned, style: MirrorText.overline),
      const SizedBox(height: 12),
      Wrap(
        key: const ValueKey('supplement-today-planned'),
        runSpacing: 8,
        children: [
          for (final item in notLogged)
            MirrorChip(
              label: supplementLabel(_s, item.supplement),
              selected: _isSelected(item.supplement),
              onTap: () => _toggle(item.supplement),
            ),
        ],
      ),
    ]);
  }

  Widget _buildPresetsSection() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_s.supplementSelectTitle, style: MirrorText.overline),
      const SizedBox(height: 12),
      Wrap(
        spacing: 0,
        runSpacing: 8,
        children: SupplementValue.all.map((v) => MirrorChip(
          label: supplementLabel(_s, v),
          selected: _isSelected(v),
          onTap: () => _toggle(v),
        )).toList(),
      ),
    ]);
  }

  Widget _buildCustomSection() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_s.supplementCustomTitle, style: MirrorText.overline),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: TextField(
          key: const ValueKey('supplement-custom-name'),
          controller: _customCtrl,
          decoration: sheetInputDecoration(_s.supplementNameField, hint: _s.supplementNameHint),
        )),
        const SizedBox(width: 10),
        Expanded(child: TextField(
          key: const ValueKey('supplement-custom-dosage'),
          controller: _dosageCtrl,
          decoration: sheetInputDecoration(_s.supplementDosageField,
              hint: _s.supplementDosageHint),
        )),
      ]),
    ]);
  }
}
