import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../constants/profile_rules.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/error_text.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/router/app_router.dart';
import '../../models/user_profile.dart';
import '../../providers/profile_provider.dart';
import '../../services/api/profile_api.dart';

/// Profile steps of onboarding. The profile is saved to the account (PATCH /users/me);
/// onboarding is finished by the photo step (POST /users/me/onboarding).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int    _step         = 0;
  bool   _goingForward = true;
  bool   _saving       = false;

  // Step 0 — consent
  bool _termsAccepted   = false;
  bool _privacyAccepted = false;

  // Step 1 — basic info
  final _nameCtrl = TextEditingController();
  String _gender = 'female';
  int    _age    = 25;
  double _height = 165;
  double _weight = 60;

  // Step 2 — goal
  String _goal = '';

  // Animation state
  bool _ctaPressed = false;

  static const _steps = 3;

  S get _s => S.of(context);

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  /// Fills in what the account already has (e.g. onboarding was interrupted). An account
  /// that already finished onboarding (e.g. on another device) goes straight home. If this
  /// fails (offline), the defaults stay and saving reports the error.
  Future<void> _loadProfile() async {
    final UserProfile p;
    try {
      p = await ref.read(profileApiProvider).fetchMe();
    } catch (_) {
      return;
    }
    if (p.onboarded) {
      await ProfileApi.rememberOnboarded(p);
      if (mounted) context.go(MirrorRoute.home);
      return;
    }
    if (!mounted) return;
    setState(() {
      _nameCtrl.text = p.displayName ?? '';
      if (p.gender != null) _gender = p.gender!;
      if (p.birthYear != null) {
        _age = (DateTime.now().year - p.birthYear!).clamp(kMinAgeYears, kMaxAgeYears);
      }
      if (p.heightCm != null) _height = p.heightCm!;
      if (p.startWeightKg != null) _weight = p.startWeightKg!;
      if (p.goal != null) _goal = p.goal!;
    });
  }

  bool get _canProceed {
    if (_step == 0) return _termsAccepted && _privacyAccepted;
    if (_step == 2) return _goal.isNotEmpty;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MirrorColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildMasthead(),
            _buildProgressBar(),
            Expanded(
              child: AnimatedSwitcher(
                duration: MirrorDuration.slow,
                switchInCurve: MirrorCurve.pageSlide,
                switchOutCurve: MirrorCurve.pageSlide,
                transitionBuilder: (child, animation) {
                  final slide = Tween(
                    begin: Offset(_goingForward ? 0.08 : -0.08, 0),
                    end: Offset.zero,
                  ).animate(animation);
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(position: slide, child: child),
                  );
                },
                child: KeyedSubtree(
                  key: ValueKey(_step),
                  child: _buildStep(),
                ),
              ),
            ),
            _buildNav(),
          ],
        ),
      ),
    );
  }

  // ── Masthead ─────────────────────────────────────────────────────────────

  Widget _buildMasthead() => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(
            MirrorSpacing.pagePad, 20, MirrorSpacing.pagePad, 12),
        child: Text(
          _s.brandMasthead,
          style: MirrorText.overline.copyWith(
            color: MirrorColors.gold,
            fontSize: 11,
            letterSpacing: 4.0,
          ),
          textAlign: TextAlign.center,
        ),
      ),
      Container(
        height: 1.5,
        margin: const EdgeInsets.symmetric(horizontal: MirrorSpacing.pagePad),
        color: MirrorColors.divider,
      )
      .animate()
      .scale(
        begin: const Offset(0, 1),
        end: const Offset(1, 1),
        alignment: Alignment.centerLeft,
        duration: 600.ms,
        curve: MirrorCurve.enter,
      ),
      const SizedBox(height: 4),
    ],
  );

  // ── Progress bar ──────────────────────────────────────────────────────────

  Widget _buildProgressBar() => Padding(
    padding: const EdgeInsets.fromLTRB(
        MirrorSpacing.pagePad, 12, MirrorSpacing.pagePad, 0),
    child: Row(
      children: List.generate(_steps, (i) => Expanded(
        child: AnimatedContainer(
          duration: MirrorDuration.normal,
          curve: MirrorCurve.snap,
          height: 2,
          margin: EdgeInsets.only(right: i < _steps - 1 ? 4 : 0),
          decoration: BoxDecoration(
            color: i <= _step ? MirrorColors.text1 : MirrorColors.divider,
            borderRadius: BorderRadius.circular(1),
          ),
        ),
      )),
    ),
  );

  // ── Step router ───────────────────────────────────────────────────────────

  Widget _buildStep() {
    switch (_step) {
      case 0:  return _stepConsent();
      case 1:  return _stepBasicInfo();
      default: return _stepGoal();
    }
  }

  // ── Step 0: Legal Consent ─────────────────────────────────────────────────

  Widget _stepConsent() => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(
        MirrorSpacing.pagePad, 32, MirrorSpacing.pagePad, 0),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_s.onboardingConsentEyebrow, style: MirrorText.overline)
          .animate().fadeIn(duration: const Duration(milliseconds: 400), curve: MirrorCurve.enter),
      const SizedBox(height: 12),
      Text.rich(TextSpan(style: MirrorText.title, children: [
        TextSpan(text: _s.onboardingConsentTitle),
        TextSpan(text: _s.onboardingConsentItalic,
            style: MirrorText.title.copyWith(fontStyle: FontStyle.italic)),
      ]))
      .animate(delay: 80.ms)
      .fadeIn(duration: MirrorDuration.slow, curve: MirrorCurve.enter)
      .slideY(begin: 0.06, end: 0, duration: MirrorDuration.slow, curve: MirrorCurve.enter),
      const SizedBox(height: 28),

      Text(
        _s.onboardingConsentIntro,
        style: MirrorText.body,
      )
      .animate(delay: 160.ms)
      .fadeIn(duration: 400.ms, curve: MirrorCurve.enter),
      const SizedBox(height: 16),

      ...[
        _s.onboardingConsentBullet1, _s.onboardingConsentBullet2,
        _s.onboardingConsentBullet3, _s.onboardingConsentBullet4,
      ].asMap().entries.map((e) =>
        _BulletItem(text: e.value)
        .animate(delay: Duration(milliseconds: 240 + e.key * 60))
        .fadeIn(duration: 350.ms, curve: MirrorCurve.enter)
        .slideY(begin: 0.04, end: 0, duration: 350.ms, curve: MirrorCurve.enter),
      ),
      const SizedBox(height: 28),

      _ConsentRow(
        label: _s.onboardingAcceptTerms,
        sublabel: _s.onboardingAcceptTermsSub,
        value: _termsAccepted,
        onChanged: (v) => setState(() => _termsAccepted = v),
      )
      .animate(delay: 480.ms)
      .fadeIn(duration: 350.ms, curve: MirrorCurve.enter),
      const SizedBox(height: 12),

      _ConsentRow(
        label: _s.onboardingAcceptPrivacy,
        sublabel: _s.onboardingAcceptPrivacySub,
        value: _privacyAccepted,
        onChanged: (v) => setState(() => _privacyAccepted = v),
      )
      .animate(delay: 540.ms)
      .fadeIn(duration: 350.ms, curve: MirrorCurve.enter),
    ]),
  );

  // ── Step 1: Basic Info ────────────────────────────────────────────────────

  Widget _stepBasicInfo() => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(
        MirrorSpacing.pagePad, 32, MirrorSpacing.pagePad, 0),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_s.onboardingStep1Eyebrow, style: MirrorText.overline)
          .animate().fadeIn(duration: 400.ms, curve: MirrorCurve.enter),
      const SizedBox(height: 12),
      Text.rich(TextSpan(style: MirrorText.title, children: [
        TextSpan(text: _s.onboardingStep1Title),
        TextSpan(text: _s.onboardingStep1Italic,
            style: MirrorText.title.copyWith(fontStyle: FontStyle.italic)),
      ]))
      .animate(delay: 80.ms)
      .fadeIn(duration: MirrorDuration.slow, curve: MirrorCurve.enter)
      .slideY(begin: 0.06, end: 0, duration: MirrorDuration.slow, curve: MirrorCurve.enter),
      const SizedBox(height: 32),

      _NameRow(controller: _nameCtrl, label: _s.labelNickname, hint: _s.nicknameOptional)
      .animate(delay: 120.ms).fadeIn(duration: 400.ms, curve: MirrorCurve.enter),
      const SizedBox(height: 16),

      // Gender toggle
      Container(
        height: 44,
        decoration: BoxDecoration(
            color: MirrorColors.bg2,
            borderRadius: BorderRadius.circular(MirrorRadius.md)),
        padding: const EdgeInsets.all(3),
        child: Row(
          children: ['female', 'male'].map((g) {
            final sel = _gender == g;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _gender = g),
                child: AnimatedContainer(
                  duration: MirrorDuration.fast,
                  curve: MirrorCurve.snap,
                  decoration: BoxDecoration(
                    color: sel ? MirrorColors.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(MirrorRadius.sm),
                  ),
                  alignment: Alignment.center,
                  child: Text(g == 'female' ? _s.genderFemale : _s.genderMale,
                      style: MirrorText.body.copyWith(
                        color: sel ? MirrorColors.text1 : MirrorColors.text3,
                        fontWeight: sel ? FontWeight.w500 : FontWeight.w300,
                      )),
                ),
              ),
            );
          }).toList(),
        ),
      )
      .animate(delay: 160.ms)
      .fadeIn(duration: 400.ms, curve: MirrorCurve.enter)
      .slideY(begin: 0.05, end: 0, duration: 400.ms, curve: MirrorCurve.enter),
      const SizedBox(height: 8),

      _PickRow(label: _s.labelAge, value: _s.onboardingAgeValue(_age),
          onTap: () => _pickInt(_s.labelAge, kMinAgeYears, kMaxAgeYears, _age,
              (v) => setState(() => _age = v)))
      .animate(delay: 240.ms).fadeIn(duration: 400.ms, curve: MirrorCurve.enter),

      _PickRow(label: _s.labelHeight, value: '${_height.toStringAsFixed(0)} cm',
          onTap: () => _pickDec(_s.onboardingHeightPicker, 130, 220, _height, 0.5,
              (v) => setState(() => _height = v)))
      .animate(delay: 320.ms).fadeIn(duration: 400.ms, curve: MirrorCurve.enter),

      _PickRow(label: _s.labelWeight, value: '${_weight.toStringAsFixed(1)} kg',
          isLast: true,
          onTap: () => _pickDec(_s.onboardingWeightPicker, 30, 150, _weight, 0.5,
              (v) => setState(() => _weight = v)))
      .animate(delay: 400.ms).fadeIn(duration: 400.ms, curve: MirrorCurve.enter),
    ]),
  );

  // ── Step 2: Goal ──────────────────────────────────────────────────────────

  Widget _stepGoal() => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(
        MirrorSpacing.pagePad, 32, MirrorSpacing.pagePad, 0),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_s.onboardingStep2Eyebrow, style: MirrorText.overline)
          .animate().fadeIn(duration: 400.ms, curve: MirrorCurve.enter),
      const SizedBox(height: 12),
      Text.rich(TextSpan(style: MirrorText.title, children: [
        TextSpan(text: _s.onboardingStep2Title),
        TextSpan(text: _s.onboardingStep2Italic,
            style: MirrorText.title.copyWith(fontStyle: FontStyle.italic)),
      ]))
      .animate(delay: 80.ms)
      .fadeIn(duration: MirrorDuration.slow, curve: MirrorCurve.enter)
      .slideY(begin: 0.06, end: 0, duration: MirrorDuration.slow, curve: MirrorCurve.enter),
      const SizedBox(height: 32),
      ...[
        // The id is stored (users.goal, see kGoals); only the text is translated.
        ('lose_fat',     _s.goalLoseFat,     _s.goalLoseFatSub),
        ('build_muscle', _s.goalBuildMuscle, _s.goalBuildMuscleSub),
        ('recomp',       _s.goalRecomp,      _s.goalRecompSub),
        ('health',       _s.goalHealth,      _s.goalHealthSub),
      ].asMap().entries.map((e) {
        final i    = e.key;
        final item = e.value;
        final selected = _goal == item.$1;
        return _GoalCard(
          key: ValueKey(item.$1),
          id: item.$1,
          label: item.$2,
          sub: item.$3,
          selected: selected,
          isLast: i == 3,
          onTap: () => setState(() => _goal = item.$1),
        )
        .animate(delay: Duration(milliseconds: 160 + i * 80))
        .fadeIn(duration: 350.ms, curve: MirrorCurve.enter)
        .slideY(begin: 0.04, end: 0, duration: 350.ms, curve: MirrorCurve.enter);
      }),
    ]),
  );

  // ── Bottom nav ────────────────────────────────────────────────────────────

  Widget _buildNav() => Padding(
    padding: const EdgeInsets.fromLTRB(
        MirrorSpacing.pagePad, 16, MirrorSpacing.pagePad, 32),
    child: Row(children: [
      if (_step > 0) ...[
        Expanded(
          child: OutlinedButton(
            onPressed: () => setState(() { _goingForward = false; _step--; }),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: MirrorColors.divider, width: 0.5),
              minimumSize: const Size(0, 54),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(MirrorRadius.lg)),
            ),
            child: Text(_s.btnBack,
                style: MirrorText.button.copyWith(color: MirrorColors.text2)),
          ),
        ),
        const SizedBox(width: 12),
      ],
      Expanded(
        flex: 2,
        child: AnimatedOpacity(
          opacity: _canProceed ? 1.0 : 0.3,
          duration: MirrorDuration.fast,
          child: GestureDetector(
            onTapDown: (_) => setState(() => _ctaPressed = true),
            onTapUp: (_) => setState(() => _ctaPressed = false),
            onTapCancel: () => setState(() => _ctaPressed = false),
            child: AnimatedScale(
              scale: (_ctaPressed && _canProceed) ? 0.97 : 1.0,
              duration: const Duration(milliseconds: 120),
              curve: MirrorCurve.snap,
              child: ElevatedButton(
                onPressed: (_canProceed && !_saving) ? _next : null,
                child: _saving
                    ? const SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(
                            color: MirrorColors.bg, strokeWidth: 1.5))
                    : Text(_step < _steps - 1 ? _s.btnNext : _s.btnStart),
              ),
            ),
          ),
        ),
      ),
    ]),
  );

  // ── Actions ───────────────────────────────────────────────────────────────

  Future<void> _next() async {
    if (_step < _steps - 1) {
      setState(() { _goingForward = true; _step++; });
      return;
    }
    setState(() => _saving = true);
    final s = _s;
    try {
      await ref.read(profileApiProvider).update({
        'display_name':    _nameCtrl.text,   // trimmed by the server; empty clears it
        'gender':          _gender,
        'birth_year':      DateTime.now().year - _age,
        'height_cm':       _height,
        'start_weight_kg': _weight,
        'goal':            _goal,
      });
      ref.invalidate(profileProvider);
      if (!mounted) return;
      context.go(MirrorRoute.photoCapture);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e is ProfileException ? serverErrorText(s, e) : s.errorNetwork),
        backgroundColor: MirrorColors.text1,
      ));
    }
  }

  Future<void> _pickInt(String label, int min, int max, int cur,
      ValueChanged<int> cb) async {
    int val = cur;
    await showCupertinoModalPopup(
      context: context,
      builder: (_) => _Sheet(
        label: label,
        child: CupertinoPicker(
          itemExtent: 40,
          scrollController: FixedExtentScrollController(initialItem: cur - min),
          onSelectedItemChanged: (i) => val = min + i,
          children: List.generate(max - min + 1, (i) =>
              Center(child: Text('${min + i}',
                  style: MirrorText.body.copyWith(color: MirrorColors.text1)))),
        ),
        onConfirm: () => cb(val),
      ),
    );
  }

  Future<void> _pickDec(String label, double min, double max, double cur,
      double step, ValueChanged<double> cb) async {
    double val = cur;
    final count = ((max - min) / step).round() + 1;
    final init  = ((cur - min) / step).round().clamp(0, count - 1);
    await showCupertinoModalPopup(
      context: context,
      builder: (_) => _Sheet(
        label: label,
        child: CupertinoPicker(
          itemExtent: 40,
          scrollController: FixedExtentScrollController(initialItem: init),
          onSelectedItemChanged: (i) => val = min + i * step,
          children: List.generate(count, (i) =>
              Center(child: Text((min + i * step).toStringAsFixed(step < 1 ? 1 : 0),
                  style: MirrorText.body.copyWith(color: MirrorColors.text1)))),
        ),
        onConfirm: () => cb(val),
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _BulletItem extends StatelessWidget {
  const _BulletItem({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(top: 5, right: 10),
        child: Container(
          width: 4, height: 4,
          decoration: const BoxDecoration(
            color: MirrorColors.text3, shape: BoxShape.circle),
        ),
      ),
      Expanded(child: Text(text, style: MirrorText.body)),
    ]),
  );
}

class _ConsentRow extends StatelessWidget {
  const _ConsentRow({
    required this.label, required this.sublabel,
    required this.value, required this.onChanged,
  });
  final String label, sublabel;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => onChanged(!value),
    behavior: HitTestBehavior.opaque,
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      AnimatedContainer(
        duration: MirrorDuration.fast,
        curve: MirrorCurve.snap,
        width: 20, height: 20,
        decoration: BoxDecoration(
          color: value ? MirrorColors.text1 : Colors.transparent,
          border: Border.all(
            color: value ? MirrorColors.text1 : MirrorColors.text3,
            width: 1.0,
          ),
          borderRadius: BorderRadius.circular(MirrorRadius.sm),
        ),
        child: AnimatedScale(
          scale: value ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 180),
          curve: MirrorCurve.enter,
          child: const Icon(Icons.check, size: 13, color: MirrorColors.bg),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: MirrorText.body.copyWith(
              color: MirrorColors.text1, height: 1.4)),
          const SizedBox(height: 2),
          Text(sublabel, style: MirrorText.caption),
        ]),
      ),
    ]),
  );
}

class _NameRow extends StatelessWidget {
  const _NameRow({required this.controller, required this.label, required this.hint});
  final TextEditingController controller;
  final String label, hint;

  @override
  Widget build(BuildContext context) => Column(children: [
    Row(children: [
      Text(label, style: MirrorText.body),
      const SizedBox(width: 16),
      Expanded(
        child: TextField(
          controller: controller,
          maxLength: kDisplayNameMax,
          textAlign: TextAlign.end,
          textInputAction: TextInputAction.done,
          style: MirrorText.body.copyWith(color: MirrorColors.text1),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: MirrorText.body.copyWith(color: MirrorColors.text3),
            // Plain like the other rows: the theme fills inputs and outlines them.
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            counterText: '',
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 18),
          ),
        ),
      ),
    ]),
    const Divider(color: MirrorColors.divider, thickness: 0.5, height: 0),
  ]);
}

class _PickRow extends StatelessWidget {
  const _PickRow({
    required this.label, required this.value,
    required this.onTap, this.isLast = false,
  });
  final String label, value;
  final VoidCallback onTap;
  final bool isLast;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Row(children: [
          Text(label, style: MirrorText.body),
          const Spacer(),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            child: Text(
              value,
              key: ValueKey(value),
              style: MirrorText.displayMd.copyWith(
                  fontSize: 22, color: MirrorColors.text1),
            ),
          ),
        ]),
      ),
      if (!isLast) const Divider(color: MirrorColors.divider, thickness: 0.5, height: 0),
    ]),
  );
}

class _GoalCard extends StatefulWidget {
  const _GoalCard({
    super.key,
    required this.id,
    required this.label,
    required this.sub,
    required this.selected,
    required this.onTap,
    this.isLast = false,
  });
  final String id, label, sub;
  final bool selected, isLast;
  final VoidCallback onTap;

  @override
  State<_GoalCard> createState() => _GoalCardState();
}

class _GoalCardState extends State<_GoalCard> {
  bool _pressed = false;

  void _handleTap() {
    setState(() => _pressed = true);
    Future.delayed(const Duration(milliseconds: 150),
        () { if (mounted) setState(() => _pressed = false); });
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: _handleTap,
    behavior: HitTestBehavior.opaque,
    child: AnimatedScale(
      scale: _pressed ? 0.97 : 1.0,
      duration: const Duration(milliseconds: 150),
      curve: MirrorCurve.snap,
      child: Column(children: [
        AnimatedContainer(
          duration: MirrorDuration.fast,
          curve: MirrorCurve.snap,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: widget.selected ? MirrorColors.text1 : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.only(left: 10),
            child: Row(children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(widget.label, style: MirrorText.body.copyWith(
                    color: widget.selected ? MirrorColors.text1 : MirrorColors.text2,
                    fontWeight: widget.selected ? FontWeight.w500 : FontWeight.w300)),
                const SizedBox(height: 2),
                Text(widget.sub, style: MirrorText.caption),
              ]),
              const Spacer(),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, animation) =>
                    ScaleTransition(scale: animation, child: child),
                child: Icon(
                  widget.selected
                      ? Icons.check_rounded
                      : Icons.arrow_forward_ios_rounded,
                  key: ValueKey(widget.selected),
                  size: 12,
                  color: widget.selected ? MirrorColors.text1 : MirrorColors.text3,
                ),
              ),
            ]),
          ),
        ),
        if (!widget.isLast) const Divider(color: MirrorColors.divider, thickness: 0.5, height: 0),
      ]),
    ),
  );
}

class _Sheet extends StatelessWidget {
  const _Sheet({required this.label, required this.child, required this.onConfirm});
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
