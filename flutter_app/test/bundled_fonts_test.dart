// Fonts are bundled in assets/fonts/ (assets/fonts/SOURCES.md), one family per file, so the
// app no longer downloads them from Google at first launch and renders as before.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mirror_3d/core/theme/app_theme.dart';
import 'package:mirror_3d/core/theme/bundled_fonts.dart';
import 'package:mirror_3d/core/theme/design_tokens.dart';
import 'package:mirror_3d/features/home/home_design.dart';

/// family → (file, weight in pubspec), parsed from pubspec.yaml.
Map<String, (String, int)> declaredFamilies() {
  final pubspec = File('pubspec.yaml').readAsStringSync();
  final entry = RegExp(
      r'- family: (.+)\n\s+fonts:\n\s+- asset: (\S+)\n\s+weight: (\d+)\n(?!\s+- asset:)');
  return {
    for (final m in entry.allMatches(pubspec))
      m.group(1)!.trim(): (m.group(2)!, int.parse(m.group(3)!)),
  };
}

const allFamilies = {
  MirrorFonts.outfitLight, MirrorFonts.outfitRegular, MirrorFonts.cormorantRegular,
  MirrorFonts.playfairRegular, MirrorFonts.playfairBold, MirrorFonts.barlowRegular,
  MirrorFonts.barlowMedium,
};

/// The byte lengths google_fonts 6.3.3 expected for these files (sha256 in SOURCES.md).
const expectedLengths = {
  'assets/fonts/Outfit-Light.ttf': 47792,
  'assets/fonts/Outfit-Regular.ttf': 47820,
  'assets/fonts/CormorantGaramond-Regular.ttf': 301772,
  'assets/fonts/PlayfairDisplay-Regular.ttf': 123216,
  'assets/fonts/PlayfairDisplay-Bold.ttf': 123512,
  'assets/fonts/Barlow-Regular.ttf': 61220,
  'assets/fonts/Barlow-Medium.ttf': 61192,
};

void main() {
  test('each MirrorFonts family is declared once, with one file that exists', () {
    final declared = declaredFamilies();
    expect(declared.keys.toSet(), allFamilies);
    expect(File('pubspec.yaml').readAsStringSync().split('- family:').length - 1,
        allFamilies.length);
    for (final (file, _) in declared.values) {
      expect(File(file).lengthSync(), expectedLengths[file], reason: file);
    }
    expect(declared.values.map((d) => d.$1).toSet(), expectedLengths.keys.toSet());
  });

  test("every style's weight is its file's weight", () {
    final weightOf = {for (final e in declaredFamilies().entries) e.key: e.value.$2};
    final styles = <String, TextStyle>{
      'displayHero': MirrorText.displayHero, 'displayXl': MirrorText.displayXl,
      'display': MirrorText.display, 'displayMd': MirrorText.displayMd,
      'title': MirrorText.title, 'titleSm': MirrorText.titleSm, 'body': MirrorText.body,
      'bodyS': MirrorText.bodyS, 'label': MirrorText.label, 'overline': MirrorText.overline,
      'labelMd': MirrorText.labelMd, 'unit': MirrorText.unit, 'unitLg': MirrorText.unitLg,
      'button': MirrorText.button, 'caption': MirrorText.caption,
      'kLogoText': kLogoText(), 'kBarlow': kBarlow(),
      'kBarlow w500': kBarlow(weight: FontWeight.w500),
    };
    for (final MapEntry(key: name, value: style) in styles.entries) {
      expect(weightOf[style.fontFamily], style.fontWeight!.value, reason: name);
    }
    expect(MirrorTheme.light.textTheme.bodyMedium!.fontFamily, MirrorFonts.outfitRegular);
  });

  test('kBarlow refuses a weight that is not bundled', () {
    expect(() => kBarlow(weight: FontWeight.w700), throwsAssertionError);
  });

  group('licences', () {
    setUp(LicenseRegistry.reset);
    tearDown(LicenseRegistry.reset);

    test('each font has its OFL file, declared as an asset', () {
      expect(File('pubspec.yaml').readAsStringSync(), contains('- assets/fonts/licenses/'));
      for (final MapEntry(key: font, value: asset) in kFontLicenseAssets.entries) {
        final text = File(asset).readAsStringSync();
        expect(text, startsWith('Copyright'), reason: font);
        expect(text, contains('SIL OPEN FONT LICENSE Version 1.1'), reason: font);
      }
    });

    testWidgets('registerFontLicenses adds the four licences', (tester) async {
      registerFontLicenses();
      final entries = await tester.runAsync(() => LicenseRegistry.licenses.toList());
      expect(entries!.map((e) => e.packages.single).toSet(),
          {'Outfit', 'Cormorant Garamond', 'Playfair Display', 'Barlow'});
      for (final e in entries) {
        expect(e.paragraphs.map((p) => p.text).join('\n'),
            contains('SIL OPEN FONT LICENSE Version 1.1'));
      }
    });
  });

  test('nothing uses google_fonts any more', () {
    const import = 'package:' 'google_fonts/'; // split so this file doesn't match itself
    expect(File('pubspec.yaml').readAsStringSync(), isNot(contains('google_fonts')));
    final users = [Directory('lib'), Directory('test')]
        .expand((d) => d.listSync(recursive: true))
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => f.readAsStringSync().contains(import))
        .map((f) => f.path);
    expect(users, isEmpty);
  });
}
