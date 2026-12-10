import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/design_tokens.dart';

// Profile pickers shared by onboarding and the Me profile sheet.

/// Range and step of the height wheel (the backend accepts a wider range; see
/// profile_rules).
const double kHeightPickerMinCm = 130;
const double kHeightPickerMaxCm = 220;
const double kHeightPickerStep  = 0.5;

/// Female / Male segmented switch. [value] is a users.gender value ('female' or 'male').
class GenderSwitch extends StatelessWidget {
  const GenderSwitch({super.key, required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Container(
      height: 44,
      decoration: BoxDecoration(
          color: MirrorColors.bg2,
          borderRadius: BorderRadius.circular(MirrorRadius.md)),
      padding: const EdgeInsets.all(3),
      child: Row(
        children: ['female', 'male'].map((g) {
          final sel = value == g;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(g),
              child: AnimatedContainer(
                duration: MirrorDuration.fast,
                curve: MirrorCurve.snap,
                decoration: BoxDecoration(
                  color: sel ? MirrorColors.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(MirrorRadius.sm),
                ),
                alignment: Alignment.center,
                child: Text(g == 'female' ? s.genderFemale : s.genderMale,
                    style: MirrorText.body.copyWith(
                      color: sel ? MirrorColors.text1 : MirrorColors.text3,
                      fontWeight: sel ? FontWeight.w500 : FontWeight.w300,
                    )),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Wheel of values from [min] to [max] in steps of [step], starting at [initial] (clamped
/// to the range for the starting position only). Labels have one decimal when [step] < 1.
class DecimalWheel extends StatelessWidget {
  const DecimalWheel({
    super.key,
    required this.min,
    required this.max,
    required this.step,
    required this.initial,
    required this.onChanged,
  });
  final double min, max, step, initial;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final count = ((max - min) / step).round() + 1;
    final init  = ((initial - min) / step).round().clamp(0, count - 1);
    return CupertinoPicker(
      itemExtent: 40,
      scrollController: FixedExtentScrollController(initialItem: init),
      onSelectedItemChanged: (i) => onChanged(min + i * step),
      children: List.generate(count, (i) =>
          Center(child: Text((min + i * step).toStringAsFixed(step < 1 ? 1 : 0),
              style: MirrorText.body.copyWith(color: MirrorColors.text1)))),
    );
  }
}

/// Bottom sheet with Cancel, a [label] and Confirm above [child]. Confirm calls [onConfirm],
/// then closes the sheet.
class PickerSheet extends StatelessWidget {
  const PickerSheet({super.key, required this.label, required this.child, required this.onConfirm});
  final String label;
  final Widget child;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) => Container(
    height: 280,
    color: MirrorColors.surface,
    child: Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        CupertinoButton(
          child: Text(S.of(context).cancelBtn,
              style: MirrorText.body.copyWith(color: MirrorColors.text3)),
          onPressed: () => Navigator.pop(context),
        ),
        Text(label, style: MirrorText.bodyS.copyWith(color: MirrorColors.text2)),
        CupertinoButton(
          child: Text(S.of(context).confirmBtn, style: MirrorText.body.copyWith(
              color: MirrorColors.text1, fontWeight: FontWeight.w500)),
          onPressed: () { onConfirm(); Navigator.pop(context); },
        ),
      ]),
      Expanded(child: child),
    ]),
  );
}

/// Shows a [PickerSheet] with whole numbers from [min] to [max]; [onPicked] gets the value
/// on Confirm.
Future<void> showIntPicker(BuildContext context, {required String label, required int min,
    required int max, required int current, required ValueChanged<int> onPicked}) async {
  int val = current;
  await showCupertinoModalPopup(
    context: context,
    builder: (_) => PickerSheet(
      label: label,
      child: CupertinoPicker(
        itemExtent: 40,
        scrollController: FixedExtentScrollController(initialItem: current - min),
        onSelectedItemChanged: (i) => val = min + i,
        children: List.generate(max - min + 1, (i) =>
            Center(child: Text('${min + i}',
                style: MirrorText.body.copyWith(color: MirrorColors.text1)))),
      ),
      onConfirm: () => onPicked(val),
    ),
  );
}

/// Shows a [PickerSheet] with a [DecimalWheel]; [onPicked] gets the value on Confirm
/// ([current] unchanged if the wheel wasn't moved).
Future<void> showDecimalPicker(BuildContext context, {required String label,
    required double min, required double max, required double step, required double current,
    required ValueChanged<double> onPicked}) async {
  double val = current;
  await showCupertinoModalPopup(
    context: context,
    builder: (_) => PickerSheet(
      label: label,
      child: DecimalWheel(min: min, max: max, step: step, initial: current,
          onChanged: (v) => val = v),
      onConfirm: () => onPicked(val),
    ),
  );
}
