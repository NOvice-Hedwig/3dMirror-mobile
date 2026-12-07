import 'package:phone_numbers_parser/phone_numbers_parser.dart';

/// The sign-in phone or email as shown on the Me screen, partly hidden.
///
/// - Phone (stored as E.164): country code, the first 3 and the last 2 digits of the
///   national number, e.g. `+86 138 ****** 01`. A national number too short for that keeps
///   only its last 2 digits.
/// - A value that doesn't parse as a phone number (e.g. a legacy row without `+`): every
///   digit hidden but the last 2.
/// - Email: the first 2 characters of the local part, e.g. `ad****@example.com`.
/// - Nothing: `—`.
String maskAccountId(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '—';
  final value = raw.trim();

  if (value.contains('@')) {
    final at     = value.lastIndexOf('@');
    final local  = value.substring(0, at);
    final domain = value.substring(at + 1);
    if (local.length <= 2) return value;
    return '${local.substring(0, 2)}****@$domain';
  }

  if (value.startsWith('+')) {
    try {
      final phone = PhoneNumber.parse(value);
      final nsn   = phone.nsn;
      if (nsn.length >= 6) {
        return '+${phone.countryCode} ${nsn.substring(0, 3)} '
            '${'*' * (nsn.length - 5)} ${nsn.substring(nsn.length - 2)}';
      }
      if (nsn.length > 2) {
        return '+${phone.countryCode} ${'*' * (nsn.length - 2)} ${nsn.substring(nsn.length - 2)}';
      }
    } on PhoneNumberException {
      // not a phone number: fall through
    }
  }

  final digits = value.replaceAll(RegExp(r'\D'), '');
  if (digits.length <= 2) return '*' * value.length;
  return '${'*' * (digits.length - 2)} ${digits.substring(digits.length - 2)}';
}
