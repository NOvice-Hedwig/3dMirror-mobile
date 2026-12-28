import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The font families bundled in `assets/fonts/` (declared in pubspec.yaml). Each family is
/// one file: the file google_fonts downloaded for that weight until 2026-12-27. A style
/// that changes the weight or asks for italic keeps that file and the engine makes it
/// bolder or slanted, exactly as before. See `assets/fonts/SOURCES.md`.
abstract final class MirrorFonts {
  static const outfitLight = 'Outfit Light'; // w300
  static const outfitRegular = 'Outfit Regular'; // w400
  static const cormorantRegular = 'Cormorant Garamond Regular'; // w400
  static const playfairRegular = 'Playfair Display Regular'; // w400
  static const playfairBold = 'Playfair Display Bold'; // w700
  static const barlowRegular = 'Barlow Regular'; // w400
  static const barlowMedium = 'Barlow Medium'; // w500
}

/// Each bundled font's licence (SIL Open Font License 1.1), by font name.
const Map<String, String> kFontLicenseAssets = {
  'Outfit': 'assets/fonts/licenses/Outfit-OFL.txt',
  'Cormorant Garamond': 'assets/fonts/licenses/CormorantGaramond-OFL.txt',
  'Playfair Display': 'assets/fonts/licenses/PlayfairDisplay-OFL.txt',
  'Barlow': 'assets/fonts/licenses/Barlow-OFL.txt',
};

/// Adds the font licences to Flutter's licence list (what `showLicensePage` shows).
/// Called once from `main()`.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final MapEntry(key: font, value: asset) in kFontLicenseAssets.entries) {
      yield LicenseEntryWithLineBreaks([font], await rootBundle.loadString(asset));
    }
  });
}
