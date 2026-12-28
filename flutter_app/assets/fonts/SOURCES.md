# Bundled fonts

These are the exact files the `google_fonts` package (6.3.3) downloaded at runtime until
2026-12-27, one per weight the app uses, so the app looks the same and no longer fetches
fonts from Google on first launch. Each file was downloaded from the URL `google_fonts`
uses, `https://fonts.gstatic.com/s/a/<sha256>.ttf`, and checked against the sha256 and
length listed in the package source.

| File | Font family in the app (`MirrorFonts`) | Used for | sha256 | Bytes |
|---|---|---|---|---|
| Outfit-Light.ttf | `Outfit Light` | body text (w300) | d50dc4a5ec5b238e67bd0ca121356315cec4f7bceaebb9cc68b3c7b88be34427 | 47792 |
| Outfit-Regular.ttf | `Outfit Regular` | theme default, labels, buttons (w400) | b667551a8e7d406c089cb2fdf754f2fddfb1dc256a33fcc06c690965c6b9d5d7 | 47820 |
| CormorantGaramond-Regular.ttf | `Cormorant Garamond Regular` | display numbers and titles (w400) | 9113a1c202f34095f3fc77946f898788155df39375bf5bdf9796073520705d62 | 301772 |
| PlayfairDisplay-Bold.ttf | `Playfair Display Bold` | Home logo (w700) | cda46920368489ef04d199ddbe261071afb0b9f53f820aba21a6c205bf76835a | 123512 |
| PlayfairDisplay-Regular.ttf | `Playfair Display Regular` | Home + button (asks for w300; Playfair's lightest file is 400) | b2a339c2754c92469aa3e100e4f2b97e9361f529f8be3659c7a5fca455a3d53e | 123216 |
| Barlow-Regular.ttf | `Barlow Regular` | Home HUD (`kBarlow`, w400) | cfd8787b4714f9c02f53da1b24bf172f95c01a9d0c685ad57ed129c3fcdae407 | 61220 |
| Barlow-Medium.ttf | `Barlow Medium` | Home HUD (`kBarlow`, w500) | 72a094cf0a618a5dfdef5e4577be76a733457eae3ab4bebab26cfa72d56d6061 | 61192 |

**One family per file.** `google_fonts` registered each weight as its own family, so a
style that later changes the weight or asks for italic keeps the same file, and the engine
draws it bolder (from w600) or slanted. The bundled families keep that, so nothing changes
on screen. Using a weight or italic that has no file here therefore does not load a real
one: add the file (from the same source, with its hash) and a family for it first.

**Licences.** All four fonts are under the SIL Open Font License 1.1. `licenses/` holds
each `OFL.txt` from https://github.com/google/fonts (`ofl/<family>/OFL.txt`), registered
with Flutter's `LicenseRegistry` in `lib/core/theme/bundled_fonts.dart`. Playfair Display
has the Reserved Font Name "Playfair Display": the files are unmodified, so that is fine;
a modified version would need another name.
