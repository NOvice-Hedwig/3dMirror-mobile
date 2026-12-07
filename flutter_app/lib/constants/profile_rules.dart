// Profile limits shared with the backend (backend/profile_rules.py). Keep them in step.

/// Product/legal decision: the app collects body photos and health data, so users must be
/// adults. The backend enforces it on birth_year (MIN_AGE_YEARS); this bounds the
/// onboarding age picker.
const int kMinAgeYears = 18;
const int kMaxAgeYears = 100;

/// Longest nickname (users.display_name), counted after trimming.
const int kDisplayNameMax = 30;

/// Goal ids stored in users.goal; only their labels are translated.
const List<String> kGoals = ['lose_fat', 'build_muscle', 'recomp', 'health'];

/// Gender values stored in users.gender.
const List<String> kGenders = ['female', 'male'];
