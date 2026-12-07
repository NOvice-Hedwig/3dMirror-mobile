/// The signed-in account's profile (GET /users/me).
///
/// Profile fields are null until the account goes through onboarding. [onboarded] is the
/// server's record that this account finished onboarding (on any device).
class UserProfile {
  final String  id;
  final String? phone;
  final String? email;
  final String? displayName;
  final String? gender;
  final double? heightCm;
  final int?    birthYear;
  final String? goal;
  final double? startWeightKg;
  final bool    onboarded;

  const UserProfile({
    required this.id,
    this.phone,
    this.email,
    this.displayName,
    this.gender,
    this.heightCm,
    this.birthYear,
    this.goal,
    this.startWeightKg,
    required this.onboarded,
  });

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
    id:            j['id'] as String,
    phone:         j['phone'] as String?,
    email:         j['email'] as String?,
    displayName:   j['display_name'] as String?,
    gender:        j['gender'] as String?,
    heightCm:      (j['height_cm'] as num?)?.toDouble(),
    birthYear:     j['birth_year'] as int?,
    goal:          j['goal'] as String?,
    startWeightKg: (j['start_weight_kg'] as num?)?.toDouble(),
    onboarded:     j['onboarded'] as bool,
  );
}
