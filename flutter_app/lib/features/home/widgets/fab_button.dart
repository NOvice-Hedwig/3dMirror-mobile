import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/bundled_fonts.dart';
import '../../../core/l10n/app_localizations.dart';
import '../home_design.dart';
import 'log_sheets/workout_log_sheet.dart';
import 'log_sheets/diet_log_sheet.dart';
import 'log_sheets/sleep_log_sheet.dart';
import 'log_sheets/health_log_sheet.dart';
import 'log_sheets/supplement_log_sheet.dart';

// ── 子按钮数据 ─────────────────────────────────────────────────────────────────
class _FabItem {
  final String emoji;
  final String Function(S) label;
  final String sheet; // batch-2: matched in _openSheet()
  const _FabItem(this.emoji, this.label, this.sheet);
}

String _workout(S s)    => s.fabWorkout;
String _diet(S s)       => s.fabDiet;
String _sleep(S s)      => s.fabSleep;
String _health(S s)     => s.fabHealth;
String _supplement(S s) => s.fabSupplement;

const _kItems = [
  _FabItem('🏃', _workout,    'workout'),
  _FabItem('🥗', _diet,       'diet'),
  _FabItem('🌙', _sleep,      'sleep'),
  _FabItem('❤️',  _health,     'health'),
  _FabItem('💊', _supplement, 'supplement'),
];

// ── 扇形角度（顺时针，以12点方向为0°，负数 = 向左）─────────────────────────────
// -90°=纯左, -60°/−30°=左上, 0°=正上, +30°=右上
// With large text _fanLayout grows the radius and moves the fan sideways (see there).
const _kAngles = [-72.0, -36.0, 0.0, 36.0, 72.0];
const _kRadius = 110.0;  // radius at the default text size; only ever grows
const _kCircle = 48.0;   // fan button circle diameter
const _kMargin = 8.0;    // minimum space between a button and the screen edge

// ─────────────────────────────────────────────────────────────────────────────
class HomeFABButton extends StatefulWidget {
  const HomeFABButton({super.key});

  @override
  State<HomeFABButton> createState() => _HomeFABButtonState();
}

class _HomeFABButtonState extends State<HomeFABButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  OverlayEntry? _entry;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
  }

  @override
  void dispose() {
    _removeEntry();
    _ctrl.dispose();
    super.dispose();
  }

  // ── 开 / 关 ──────────────────────────────────────────────────────────────────
  void _toggle() => _entry == null ? _open() : _close();

  void _open() {
    final box    = context.findRenderObject() as RenderBox;
    final center = box.localToGlobal(box.size.center(Offset.zero));

    _entry = OverlayEntry(
      builder: (_) => _FanOverlay(
        controller:  _ctrl,
        fabCenter:   center,
        onCollapse:  _close,
        onItemTap:   _onItemTap,
      ),
    );
    Overlay.of(context).insert(_entry!);
    _ctrl.forward();
  }

  void _close() {
    _ctrl.reverse().then((_) {
      if (mounted) _removeEntry();
    });
  }

  void _removeEntry() {
    _entry?.remove();
    _entry = null;
  }

  // ── 子按钮点击 ────────────────────────────────────────────────────────────────
  void _onItemTap(int index) {
    _close();
    Future.delayed(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom),
          child: _sheetForType(_kItems[index].sheet),
        ),
      );
    });
  }

  Widget _sheetForType(String sheet) => switch (sheet) {
    'workout'    => const WorkoutLogSheet(),
    'diet'       => const DietLogSheet(),
    'sleep'      => const SleepLogSheet(),
    'health'     => const HealthLogSheet(),
    'supplement' => const SupplementLogSheet(),
    _            => const SizedBox.shrink(),
  };

  // ── 渲染：金色圆形 + "+" 旋转 45°→变成 "×" ─────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _toggle,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) => Container(
          width: 52,
          height: 52,
          decoration: const BoxDecoration(
            color: kGold,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: kGoldDim, blurRadius: 16, spreadRadius: 2),
            ],
          ),
          child: Center(
            child: Transform.rotate(
              angle: _ctrl.value * (math.pi / 4), // 0° → 45°
              child: const Text(
                '+',
                style: TextStyle(
                  fontFamily: MirrorFonts.playfairRegular,
                  fontSize: 26,
                  fontWeight: FontWeight.w300,
                  color: kHomeBg,
                  height: 1.0,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── 全屏蒙层 + 扇形子按钮（Overlay 中渲染）────────────────────────────────────
class _FanOverlay extends StatefulWidget {
  const _FanOverlay({
    required this.controller,
    required this.fabCenter,
    required this.onCollapse,
    required this.onItemTap,
  });

  final AnimationController   controller;
  final Offset                fabCenter;
  final VoidCallback          onCollapse;
  final void Function(int)    onItemTap;

  @override
  State<_FanOverlay> createState() => _FanOverlayState();
}

class _FanOverlayState extends State<_FanOverlay> {
  late final List<CurvedAnimation> _itemAnims;

  @override
  void initState() {
    super.initState();
    // 逐级错开：每个按钮延迟 ~25ms，动画时长覆盖控制器 70%
    _itemAnims = List.generate(_kItems.length, (i) {
      final start = i * 0.07;
      final end   = math.min(start + 0.72, 1.0);
      return CurvedAnimation(
        parent: widget.controller,
        curve: Interval(start, end, curve: Curves.easeOutBack),
      );
    });
  }

  @override
  void dispose() {
    for (final a in _itemAnims) {
      a.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    final scaler  = MediaQuery.textScalerOf(context);
    final s       = S.of(context);

    final layout  = _fanLayout(
      labels:    [for (final item in _kItems) item.label(s)],
      fabCenter: widget.fabCenter,
      screenW:   screenW,
      scaler:    scaler,
    );

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (_, __) => Stack(
        children: [
          // ── 深色蒙层 ──────────────────────────────────────────────────────────
          Positioned.fill(
            child: GestureDetector(
              onTap: widget.onCollapse,
              behavior: HitTestBehavior.opaque,
              child: ColoredBox(
                color: Color.fromRGBO(
                  12, 10, 6, 0.85 * widget.controller.value),
              ),
            ),
          ),

          // ── 5 个扇形按钮 ──────────────────────────────────────────────────────
          ...List.generate(_kItems.length, (i) {
            final center = layout.centers[i];
            return Positioned(
              left:  center.dx - layout.widths[i] / 2,
              top:   center.dy - _kCircle / 2,
              width: layout.widths[i],
              child: FadeTransition(
                opacity: _itemAnims[i],
                child: ScaleTransition(
                  scale: _itemAnims[i],
                  child: _FanButton(
                    emoji:       _kItems[i].emoji,
                    label:       _kItems[i].label(s),
                    labelScaler: layout.labelScaler,
                    onTap:       () => widget.onItemTap(i),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ── 单个扇形子按钮 ─────────────────────────────────────────────────────────────
class _FanButton extends StatelessWidget {
  const _FanButton({
    required this.emoji,
    required this.label,
    required this.labelScaler,
    required this.onTap,
  });

  final String       emoji;
  final String       label;
  final TextScaler   labelScaler;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: _kCircle,
            height: _kCircle,
            decoration: BoxDecoration(
              color: kGoldGhost,
              shape: BoxShape.circle,
              border: Border.all(color: kBorderColor, width: 0.5),
            ),
            child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 20)),
            ),
          ),
          const SizedBox(height: _kLabelGap),
          Text(label, style: _kLabelStyle(), textScaler: labelScaler,
              maxLines: 1, softWrap: false),
        ],
      ),
    );
  }
}

TextStyle _kLabelStyle() => kBarlow(size: 9, color: kTextDim);

const _kLabelGap = 4.0;   // between a circle and its label
const _kClearance = 2.0;  // minimum space between a label and another button's circle or label

/// Where the fan's buttons go and how large their labels are (§8.2 #32).
class _FanLayout {
  const _FanLayout(this.centers, this.widths, this.labelScaler);
  final List<Offset> centers;     // circle centres, in overlay coordinates
  final List<double> widths;      // button widths: the circle or the label, whichever is wider
  final TextScaler   labelScaler;
}

/// The fan at the default text size is [_kRadius] around the + button. With larger text:
/// 1. the radius grows, just enough that no label comes within [_kClearance] of another
///    button's circle or label;
/// 2. the whole fan moves sideways to stay [_kMargin] from the screen edges;
/// 3. if it is still wider than the screen, the labels shrink in steps, but never below their
///    size at font scale 1.0. If even that doesn't fit, the fan at that size is used as is.
_FanLayout _fanLayout({
  required List<String> labels,
  required Offset fabCenter,
  required double screenW,
  required TextScaler scaler,
}) {
  // The user's text scale for the label size, and the floor: font scale 1.0, or the user's
  // scale if it is smaller.
  final style = _kLabelStyle();
  final userFactor = scaler.scale(style.fontSize!) / style.fontSize!;
  final floor = math.min(userFactor, 1.0);
  final candidates = <TextScaler>[scaler];
  for (var f = userFactor - 0.05; f > floor; f -= 0.05) {
    candidates.add(TextScaler.linear(f));
  }
  if (floor < userFactor) candidates.add(TextScaler.linear(floor));

  late _FanLayout layout;
  for (final labelScaler in candidates) {
    final sizes = [for (final l in labels) _labelSize(l, labelScaler)];
    final radius = _radiusWithoutOverlap(sizes);
    final points = [
      for (final a in _kAngles)
        Offset(fabCenter.dx + math.sin(a * math.pi / 180) * radius,
               fabCenter.dy - math.cos(a * math.pi / 180) * radius),
    ];
    final widths = [for (final z in sizes) math.max(_kCircle, z.width.ceilToDouble())];
    var minLeft = double.infinity, maxRight = double.negativeInfinity;
    for (var i = 0; i < labels.length; i++) {
      minLeft  = math.min(minLeft,  points[i].dx - widths[i] / 2);
      maxRight = math.max(maxRight, points[i].dx + widths[i] / 2);
    }
    var shift = 0.0;
    if (maxRight > screenW - _kMargin) shift = screenW - _kMargin - maxRight;
    if (minLeft + shift < _kMargin)    shift = _kMargin - minLeft;
    layout = _FanLayout([for (final p in points) p.translate(shift, 0)], widths, labelScaler);
    if (maxRight - minLeft <= screenW - 2 * _kMargin) break;
  }
  return layout;
}

/// The smallest radius, from [_kRadius] up, at which no label overlaps another button.
/// Labels are fixed in size, so a large enough radius always separates them; the bound only
/// guards against a label size that isn't finite.
double _radiusWithoutOverlap(List<Size> labelSizes) {
  const maxRadius = _kRadius * 10;
  for (var radius = _kRadius; radius < maxRadius; radius += 1) {
    final circles = <Rect>[], texts = <Rect>[];
    for (var i = 0; i < _kAngles.length; i++) {
      final a = _kAngles[i] * math.pi / 180;
      final c = Offset(math.sin(a) * radius, -math.cos(a) * radius);
      circles.add(Rect.fromCircle(center: c, radius: _kCircle / 2));
      texts.add(Rect.fromLTWH(c.dx - labelSizes[i].width / 2,
          c.dy + _kCircle / 2 + _kLabelGap, labelSizes[i].width, labelSizes[i].height));
    }
    var clear = true;
    for (var i = 0; i < texts.length && clear; i++) {
      final t = texts[i].inflate(_kClearance);
      for (var j = 0; j < texts.length; j++) {
        if (i != j && (t.overlaps(circles[j]) || t.overlaps(texts[j]))) {
          clear = false;
          break;
        }
      }
    }
    if (clear) return radius;
  }
  return maxRadius;
}

Size _labelSize(String label, TextScaler scaler) {
  final p = TextPainter(
    text: TextSpan(text: label, style: _kLabelStyle()),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
    maxLines: 1,
  )..layout();
  final size = p.size;
  p.dispose();
  return size;
}
