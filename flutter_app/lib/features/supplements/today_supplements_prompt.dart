import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/log_value_labels.dart';
import '../../core/theme/design_tokens.dart';
// Drawn on Home, so it uses Home's dark tokens, like Home's load-error banner.
import '../home/home_design.dart';
import '../home/widgets/log_sheets/supplement_log_sheet.dart';
import '../../providers/supplement_provider.dart';

/// Home: today's planned supplements that have not been logged yet, as a strip above the
/// + button. Tapping one opens the supplement log sheet with it selected. Nothing shows when
/// there is no plan for today, everything is logged, or the list could not be loaded.
///
/// Home includes it as one child of its Stack (home_screen.dart). It positions itself, so
/// moving it changes only this file. The position was set against the placeholder avatar;
/// where it finally sits on Home is the avatar owner's decision (ONBOARDING.md §6).
class TodaySupplementsPrompt extends ConsumerWidget {
  const TodaySupplementsPrompt({super.key});

  /// Above Home's load-error banner (bottom: 168) and the + button (bottom: 88).
  static const double bottom = 232;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notLogged = ref.watch(todaySupplementsProvider).valueOrNull?.notLogged ?? const [];
    // Always a Positioned: Home's Stack would stretch any other child over the whole screen.
    if (notLogged.isEmpty) {
      return const Positioned(left: 0, bottom: 0, child: SizedBox.shrink());
    }
    final s = S.of(context);
    return Positioned(
      left: MirrorSpacing.pagePad,
      right: MirrorSpacing.pagePad,
      bottom: bottom,
      child: Container(
        key: const ValueKey('today-supplements-prompt'),
        padding: const EdgeInsets.fromLTRB(14, 10, 0, 10),
        decoration: BoxDecoration(
          color: kHomeBg.withValues(alpha: 0.92),
          border: Border.all(color: kBorderColor),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.todaySupplementsTitle,
                style: MirrorText.overline.copyWith(color: kGold, letterSpacing: 2.5)),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 14),
              child: Row(children: [
                for (final item in notLogged)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _PromptChip(
                      label: supplementLabel(s, item.supplement),
                      onTap: () => showSupplementLogSheet(context,
                          initialSupplement: item.supplement),
                    ),
                  ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _PromptChip extends StatelessWidget {
  const _PromptChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        constraints: const BoxConstraints(minHeight: 36),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(color: kGoldDim),
          borderRadius: BorderRadius.circular(MirrorRadius.lg),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.add_rounded, size: 14, color: kGold),
          const SizedBox(width: 4),
          Text(label, style: MirrorText.bodyS.copyWith(color: kTextPrimary)),
        ]),
      ),
    ),
  );
}
