// MirrorChip hit area (§8.2 #29): the gap after a chip's text belongs to that chip.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mirror_3d/features/home/widgets/log_sheets/_sheet_base.dart';

void main() {
  Future<List<String>> pumpChips(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);   // Pixel 8
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final taps = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: Wrap(runSpacing: 8, children: [
            for (final label in ['Mon', 'Tue', 'Wed'])
              MirrorChip(label: label, selected: false, onTap: () => taps.add(label)),
          ]),
        ),
      ),
    ));
    return taps;
  }

  testWidgets('tapping the gap after a chip selects that chip', (tester) async {
    final taps = await pumpChips(tester);
    final chip = tester.getRect(find.widgetWithText(MirrorChip, 'Mon'));
    final text = tester.getRect(find.text('Mon'));
    expect(chip.right - text.right, greaterThanOrEqualTo(19.5));   // the 20 dp trailing gap
    await tester.tapAt(Offset(chip.right - 2, chip.center.dy));
    expect(taps, ['Mon']);
  });

  testWidgets("tapping the next chip's text still selects the next chip", (tester) async {
    final taps = await pumpChips(tester);
    await tester.tap(find.text('Tue'));
    await tester.tapAt(tester.getTopLeft(find.text('Wed')) + const Offset(1, 1));
    expect(taps, ['Tue', 'Wed']);
  });
}
