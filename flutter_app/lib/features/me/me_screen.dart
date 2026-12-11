import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../constants/profile_rules.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/error_text.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/widgets/animate_widgets.dart';
import '../../core/widgets/profile_pickers.dart';
import '../../models/supplement_plan.dart';
import '../../models/user_profile.dart';
import '../../providers/locale_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/supplement_provider.dart';
import '../../services/api/auth_api.dart';
import '../../services/api/profile_api.dart';
import 'account_mask.dart';

class MeScreen extends ConsumerStatefulWidget {
  const MeScreen({super.key});

  @override
  ConsumerState<MeScreen> createState() => _MeScreenState();
}

class _MeScreenState extends ConsumerState<MeScreen> {
  Future<void> _editNickname(UserProfile profile) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: MirrorColors.bg,
    builder: (_) => _NicknameSheet(initial: profile.displayName ?? ''),
  );

  Future<void> _editProfile(UserProfile profile) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: MirrorColors.bg,
    builder: (_) => _ProfileSheet(profile: profile),
  );

  // The app root (main.dart) reacts to the session ending: resets per-user state
  // and navigates to the login screen.
  Future<void> _signOut() => AuthApi.instance.signOut();

  void _pickLanguage() => showModalBottomSheet<void>(
    context: context,
    backgroundColor: MirrorColors.bg,
    builder: (_) => const _LanguageSheet(),
  );

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final profile = ref.watch(profileProvider);
    final name = profile.valueOrNull?.displayName;
    return Scaffold(
    backgroundColor: MirrorColors.bg,
    body: SafeArea(
      child: Column(children: [
        _buildMasthead(),
        Expanded(child: CustomScrollView(slivers: [

          // 用户信息卡
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
                MirrorSpacing.pagePad, 32,
                MirrorSpacing.pagePad, 0),
            sliver: SliverToBoxAdapter(
              child: FadeSlideIn(
                delay: Duration.zero,
                duration: const Duration(milliseconds: 400),
                offsetY: 10,
                child: GestureDetector(
                  key: const ValueKey('me-header'),
                  behavior: HitTestBehavior.opaque,
                  onTap: switch (profile) {
                    AsyncData(:final value) => () => _editNickname(value),
                    _ => null,
                  },
                  child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(
                        color: MirrorColors.divider, width: 0.5),
                    borderRadius:
                        BorderRadius.circular(MirrorRadius.sm),
                  ),
                  child: Row(children: [
                    Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(
                        color: MirrorColors.bg2,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: MirrorColors.divider, width: 0.5),
                      ),
                      child: const Icon(Icons.person_outline_rounded,
                          size: 20, color: MirrorColors.text3),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // The nickname, or the default name when there is none.
                        Text(name ?? s.meUserName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: MirrorText.body.copyWith(
                                color: MirrorColors.text1)),
                        const SizedBox(height: 4),
                        !profile.hasValue && profile.isLoading
                            ? const SizedBox(
                                width: 80, height: 10,
                                child: LinearProgressIndicator(
                                  color: MirrorColors.divider,
                                  backgroundColor:
                                      MirrorColors.bg2,
                                  minHeight: 1,
                                ))
                            : Text(maskAccountId(profile.valueOrNull?.phone
                                    ?? profile.valueOrNull?.email),
                                style: MirrorText.caption),
                      ],
                    ),
                    ),
                    if (profile.hasValue)
                      const Icon(Icons.edit_outlined,
                          size: 14, color: MirrorColors.text3),
                  ]),
                ),
                ),
              ),
            ),
          ),

          // 分组列表
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
                MirrorSpacing.pagePad, 0,
                MirrorSpacing.pagePad, 0),
            sliver: SliverToBoxAdapter(
              child: FadeSlideIn(
                delay: const Duration(milliseconds: 120),
                duration: const Duration(milliseconds: 400),
                offsetY: 10,
                child: Column(children: [
                  const EditorialDivider(),
                  _MeRow(
                    label: s.meProfile,
                    sub: _profileLabel(s, profile.valueOrNull),
                    onTap: () {
                      if (profile case AsyncData(:final value)) _editProfile(value);
                    },
                  ),
                  _MeRow(
                    key: const ValueKey('me-supplements'),
                    label: s.meSupplements,
                    sub: _supplementsLabel(s, ref.watch(todaySupplementsProvider).valueOrNull),
                    onTap: () => context.push(MirrorRoute.supplements),
                  ),
                  _MeRow(
                    label: s.meChallenge,
                    sub: s.meChallengeSub,
                    onTap: () => context.push(MirrorRoute.challenge),
                  ),
                  _MeRow(
                    label: s.meSubscription,
                    sub: s.meSubscriptionSub,
                    onTap: () {},
                    isComingSoon: true,
                  ),
                  _MeRow(
                    label: s.meLanguage,
                    sub: _languageLabel(s, ref.watch(appLanguageProvider),
                        Localizations.localeOf(context)),
                    onTap: _pickLanguage,
                  ),
                  const EditorialDivider(),
                  _MeRow(
                    label: s.meSignOut,
                    sub: '',
                    onTap: _signOut,
                    isDestructive: true,
                  ),
                ]),
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 56)),
        ])),
      ]),
    ),
  );
  }

  Widget _buildMasthead() => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(
            MirrorSpacing.pagePad, 20, MirrorSpacing.pagePad, 12),
        child: Text(
          S.of(context).meTitle,
          style: MirrorText.overline.copyWith(
              color: MirrorColors.gold,
              fontSize: 11,
              letterSpacing: 4.0),
          textAlign: TextAlign.center,
        ),
      ),
      Container(
        height: 1.5,
        margin: const EdgeInsets.symmetric(
            horizontal: MirrorSpacing.pagePad),
        color: MirrorColors.divider,
      )
      .animate()
      .scale(
        begin: const Offset(0, 1), end: const Offset(1, 1),
        alignment: Alignment.centerLeft,
        duration: 600.ms, curve: MirrorCurve.enter,
      ),
      const SizedBox(height: 4),
    ],
  );
}

// ── Nickname ──────────────────────────────────────────────────────────────────

class _NicknameSheet extends ConsumerStatefulWidget {
  const _NicknameSheet({required this.initial});
  final String initial;

  @override
  ConsumerState<_NicknameSheet> createState() => _NicknameSheetState();
}

class _NicknameSheetState extends ConsumerState<_NicknameSheet> {
  late final _ctrl = TextEditingController(text: widget.initial);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  /// Saves the nickname; an empty one clears it, so the default name shows again.
  Future<void> _save() async {
    final s = S.of(context);
    setState(() { _saving = true; _error = null; });
    try {
      await ref.read(profileApiProvider).update({'display_name': _ctrl.text});
      ref.invalidate(profileProvider);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e is ProfileException ? serverErrorText(s, e) : s.errorNetwork;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(MirrorSpacing.pagePad, 16, MirrorSpacing.pagePad,
            16 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(s.labelNickname, style: MirrorText.label, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          TextField(
            controller: _ctrl,
            autofocus: true,
            maxLength: kDisplayNameMax,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _saving ? null : _save(),
            style: MirrorText.body.copyWith(color: MirrorColors.text1),
            decoration: InputDecoration(
              hintText: s.meUserName,
              hintStyle: MirrorText.body.copyWith(color: MirrorColors.text3),
              helperText: s.meNicknameHelp,
              helperStyle: MirrorText.caption,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: MirrorText.body.copyWith(color: MirrorColors.gold)),
          ],
          const SizedBox(height: 8),
          // Both buttons in Expanded: the theme's ElevatedButton has an infinite minimum width.
          Row(children: [
            Expanded(
              child: TextButton(
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
                child: Text(s.cancelBtn, style: MirrorText.body.copyWith(color: MirrorColors.text3)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(width: 16, height: 16,
                        child: CircularProgressIndicator(color: MirrorColors.bg, strokeWidth: 1.5))
                    : Text(s.btnSave),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

// ── Supplements ───────────────────────────────────────────────────────────────

/// How many of today's planned supplements are left to log; what the row is for while
/// nothing is planned today, or the checklist hasn't loaded.
String _supplementsLabel(S s, TodaySupplements? today) {
  if (today == null || today.items.isEmpty) return s.meSupplementsSub;
  final left = today.notLogged.length;
  return left == 0 ? s.meSupplementsAllDone : s.meSupplementsLeft(left);
}

// ── Gender and height ─────────────────────────────────────────────────────────

/// "Female · 165 cm"; empty until the profile has loaded (or if either value is missing).
String _profileLabel(S s, UserProfile? p) {
  final gender = p?.gender, height = p?.heightCm;
  if (gender == null || height == null) return '';
  return s.meProfileValue(gender == 'male' ? s.genderMale : s.genderFemale, _formatCm(height));
}

/// 165 → "165", 172.5 → "172.5".
String _formatCm(double cm) =>
    cm == cm.roundToDouble() ? cm.toStringAsFixed(0) : cm.toStringAsFixed(1);

/// Edits gender and height (PATCH /users/me). They are read when a session is saved, so a
/// change applies to new sessions only.
class _ProfileSheet extends ConsumerStatefulWidget {
  const _ProfileSheet({required this.profile});
  final UserProfile profile;

  @override
  ConsumerState<_ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends ConsumerState<_ProfileSheet> {
  late String _gender = widget.profile.gender ?? 'female';
  // Unchanged unless the wheel moves, even if the stored height is outside the wheel's range.
  late double _height = widget.profile.heightCm ?? 165;
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    final s = S.of(context);
    setState(() { _saving = true; _error = null; });
    try {
      await ref.read(profileApiProvider).update({'gender': _gender, 'height_cm': _height});
      ref.invalidate(profileProvider);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e is ProfileException ? serverErrorText(s, e) : s.errorNetwork;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(MirrorSpacing.pagePad, 16, MirrorSpacing.pagePad, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(s.meProfileSheetTitle, style: MirrorText.label, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          GenderSwitch(value: _gender, onChanged: (g) => setState(() => _gender = g)),
          const SizedBox(height: 16),
          Text(s.onboardingHeightPicker,
              style: MirrorText.bodyS.copyWith(color: MirrorColors.text2),
              textAlign: TextAlign.center),
          SizedBox(
            height: 160,
            child: DecimalWheel(
              min: kHeightPickerMinCm, max: kHeightPickerMaxCm, step: kHeightPickerStep,
              initial: _height,
              onChanged: (v) => _height = v,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: MirrorText.body.copyWith(color: MirrorColors.gold)),
          ],
          const SizedBox(height: 8),
          // Both buttons in Expanded: the theme's ElevatedButton has an infinite minimum width.
          Row(children: [
            Expanded(
              child: TextButton(
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
                child: Text(s.cancelBtn, style: MirrorText.body.copyWith(color: MirrorColors.text3)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(width: 16, height: 16,
                        child: CircularProgressIndicator(color: MirrorColors.bg, strokeWidth: 1.5))
                    : Text(s.btnSave),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

// ── Me Row ────────────────────────────────────────────────────────────────────

class _MeRow extends StatelessWidget {
  const _MeRow({
    super.key,
    required this.label,
    required this.sub,
    required this.onTap,
    this.isComingSoon  = false,
    this.isDestructive = false,
  });

  final String       label;
  final String       sub;
  final VoidCallback onTap;
  final bool         isComingSoon;
  final bool         isDestructive;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: MirrorText.overline.copyWith(
                    color: isDestructive
                        ? MirrorColors.text2
                        : MirrorColors.text1,
                  ),
                ),
                if (sub.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(sub, style: MirrorText.caption),
                ],
              ],
            ),
          ),
          if (isComingSoon)
            Text(S.of(context).comingSoon, style: MirrorText.caption)
          else
            const Icon(Icons.arrow_forward_ios_rounded,
                size: 12, color: MirrorColors.text3),
        ]),
      ),
    );
  }
}

// ── Language ──────────────────────────────────────────────────────────────────

String _languageLabel(S s, AppLanguage language, Locale active) => switch (language) {
  AppLanguage.system => s.languageSystemCurrent(
      active.languageCode == 'en' ? s.languageEn : s.languageZh),
  AppLanguage.zh     => s.languageZh,
  AppLanguage.en     => s.languageEn,
};

class _LanguageSheet extends ConsumerWidget {
  const _LanguageSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s       = S.of(context);
    final current = ref.watch(appLanguageProvider);
    // Each language is named in itself, so it can be found whatever the app is showing.
    final options = {
      AppLanguage.system: s.languageSystem,
      AppLanguage.zh:     s.languageZh,
      AppLanguage.en:     s.languageEn,
    };
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: MirrorSpacing.pagePad, vertical: 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(s.languageSheetTitle, style: MirrorText.label),
          const SizedBox(height: 8),
          for (final e in options.entries)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(e.value, style: MirrorText.body),
              trailing: e.key == current
                  ? const Icon(Icons.check_rounded, size: 18, color: MirrorColors.gold)
                  : null,
              onTap: () {
                ref.read(appLanguageProvider.notifier).set(e.key);
                Navigator.of(context).pop();
              },
            ),
        ]),
      ),
    );
  }
}
