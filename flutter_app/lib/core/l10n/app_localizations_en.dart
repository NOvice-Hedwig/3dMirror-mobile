// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class SEn extends S {
  SEn([String locale = 'en']) : super(locale);

  @override
  String get appName => '3D Mirror';

  @override
  String get authSubtitle => 'Your body. Your mirror.';

  @override
  String get tabPhone => 'Phone';

  @override
  String get tabEmail => 'Email';

  @override
  String get sendCode => 'Send code';

  @override
  String get resendCode => 'Resend';

  @override
  String resendIn(int sec) {
    return 'RESEND  ·  ${sec}S';
  }

  @override
  String get codePlaceholder => '6-digit code';

  @override
  String get verifyLogin => 'Verify & sign in';

  @override
  String get orDivider => 'OR';

  @override
  String get appleLogin => 'Sign in with Apple';

  @override
  String get privacyNote => 'By signing in you agree to our';

  @override
  String get privacyLink => 'Privacy Policy';

  @override
  String get and => 'and';

  @override
  String get termsLink => 'Terms of Service';

  @override
  String get errorInvalidCode => 'Invalid or expired code';

  @override
  String get errorSendFailed => 'Failed to send. Please try again';

  @override
  String get errorNetwork => 'Network error. Check your connection';

  @override
  String get onboardingStep1Eyebrow => 'ABOUT YOU';

  @override
  String get onboardingStep1Title => 'Tell me\nyour ';

  @override
  String get onboardingStep1Italic => 'basics';

  @override
  String get onboardingStep2Eyebrow => 'YOUR GOAL';

  @override
  String get onboardingStep2Title => 'Your\n';

  @override
  String get onboardingStep2Italic => 'goal';

  @override
  String get genderMale => 'Male';

  @override
  String get genderFemale => 'Female';

  @override
  String get labelAge => 'Age';

  @override
  String get labelHeight => 'Height';

  @override
  String get goalLoseFat => 'Lose fat';

  @override
  String get goalLoseFatSub => 'Reduce body fat, improve shape';

  @override
  String get goalBuildMuscle => 'Build muscle';

  @override
  String get goalBuildMuscleSub => 'Increase muscle mass and strength';

  @override
  String get goalRecomp => 'Body recomp';

  @override
  String get goalRecompSub => 'Lose fat and build muscle together';

  @override
  String get goalHealth => 'Wellness';

  @override
  String get goalHealthSub => 'Stay healthy, improve fitness';

  @override
  String get btnNext => 'Next';

  @override
  String get btnBack => 'Back';

  @override
  String get btnStart => 'Get started';

  @override
  String get inputEyebrow => 'Today\'s log';

  @override
  String get inputTitle => 'Tell me\nabout your ';

  @override
  String get inputItalic => 'body';

  @override
  String get inputSubtitle => 'More data, better mirror';

  @override
  String get labelWeight => 'Weight';

  @override
  String get labelBodyFat => 'Body fat';

  @override
  String get labelWaist => 'Waist';

  @override
  String get labelWorkout => 'Today\'s workout';

  @override
  String get labelDuration => 'Duration';

  @override
  String get labelIntensity => 'Intensity';

  @override
  String get intensityLow => 'Low';

  @override
  String get intensityMed => 'Med';

  @override
  String get intensityHigh => 'High';

  @override
  String get workoutStrength => 'Strength';

  @override
  String get workoutCardio => 'Cardio';

  @override
  String get workoutHiit => 'HIIT';

  @override
  String get workoutWalk => 'Walk';

  @override
  String get workoutYoga => 'Yoga';

  @override
  String get workoutRest => 'Rest day';

  @override
  String get workoutSwim => 'Swim';

  @override
  String get workoutCycling => 'Cycling';

  @override
  String get ctaGenerate => 'Generate mirror';

  @override
  String get unitKg => 'kg';

  @override
  String get unitPct => '%';

  @override
  String get unitCm => 'cm';

  @override
  String get unitMin => 'min';

  @override
  String get confirmBtn => 'Confirm';

  @override
  String get cancelBtn => 'Cancel';

  @override
  String get resultBack => 'Back';

  @override
  String get resultItalic => 'body mirror';

  @override
  String get resultSubtitle => 'Generated from today\'s data';

  @override
  String get metricWeight => 'Weight';

  @override
  String get metricBodyFat => 'Body fat';

  @override
  String get metricLeanMass => 'Lean mass';

  @override
  String get compareTitle => 'COMPARE';

  @override
  String get compareNow => 'Now';

  @override
  String get rotateHint => 'Drag to rotate';

  @override
  String get saveShare => 'Save · Share';

  @override
  String get historyEyebrow => 'TRANSFORMATION';

  @override
  String get historyTitle => 'Every\n';

  @override
  String get historyItalic => 'session';

  @override
  String get historyEmpty => 'No sessions yet';

  @override
  String get historyEmptySub => 'Complete your first input to start';

  @override
  String get historyStart => 'Start logging';

  @override
  String get historyReplay => 'Tap to replay in 3D';

  @override
  String get vsLastWeek => 'vs last week';

  @override
  String get navHistory => 'History';

  @override
  String get navInput => 'Log';

  @override
  String get loadFailed => 'Load failed';

  @override
  String get retry => 'Retry';

  @override
  String get saveFailed => 'Save failed';

  @override
  String get meTitle => 'ME';

  @override
  String get meUserName => '3D Mirror user';

  @override
  String get meChallenge => 'CHALLENGE  ·  MODE';

  @override
  String get meChallengeSub => 'Monthly goal · 20% off when you reach it';

  @override
  String get meSubscription => 'SUBSCRIPTION';

  @override
  String get meSubscriptionSub => 'Manage subscription';

  @override
  String get meProfile => 'PROFILE';

  @override
  String meProfileValue(String gender, String height) {
    return '$gender · $height cm';
  }

  @override
  String get meProfileSheetTitle => 'Gender and height';

  @override
  String get meLanguage => 'LANGUAGE';

  @override
  String get meSignOut => 'SIGN  ·  OUT';

  @override
  String get comingSoon => 'SOON';

  @override
  String get languageSheetTitle => 'Language';

  @override
  String get languageSystem => 'Follow system';

  @override
  String languageSystemCurrent(String language) {
    return 'Follow system · $language';
  }

  @override
  String get languageZh => '简体中文';

  @override
  String get languageEn => 'English';

  @override
  String get brandMasthead => '3D MIRROR';

  @override
  String get authTitleLead => 'Start your\n';

  @override
  String get authTitleEmphasis => 'transformation';

  @override
  String get authContinueWith => 'CONTINUE WITH';

  @override
  String get phonePlaceholder => 'Phone number';

  @override
  String get countrySearchHint => 'Search country/region or dialing code';

  @override
  String get countryNoMatch => 'No matching country or region';

  @override
  String get errorPhoneEmpty => 'Enter your phone number';

  @override
  String get errorPhoneNeedsCountryCode => 'Choose a country code, e.g. +86';

  @override
  String get errorPhoneInvalid =>
      'Not a valid mobile number for this country/region';

  @override
  String get errorPhoneNotMobile =>
      'Only mobile numbers are supported, not landline, toll-free or similar numbers';

  @override
  String get errorEmailEmpty => 'Enter your email';

  @override
  String get errorEmailInvalid => 'Enter a valid email address';

  @override
  String get errorRateLimited => 'Too many requests. Please try again later';

  @override
  String get errorCodeAttemptsExceeded =>
      'Too many wrong codes. Request a new code';

  @override
  String get errorAppleSignIn => 'Sign in with Apple failed. Please try again';

  @override
  String errorNetworkStatus(int status) {
    return 'Network error ($status)';
  }

  @override
  String get sessionExpired => 'Your session has expired. Please sign in again';

  @override
  String get fabWorkout => 'Workout';

  @override
  String get fabDiet => 'Diet';

  @override
  String get fabSleep => 'Sleep';

  @override
  String get fabHealth => 'Health';

  @override
  String get fabSupplement => 'Supplements';

  @override
  String get sheetSave => 'SAVE  ·  RECORD';

  @override
  String saveFailedDetail(String error) {
    return 'Couldn\'t save: $error';
  }

  @override
  String get logOptional => 'Optional';

  @override
  String get logIntensityTitle => 'INTENSITY';

  @override
  String get editBtn => 'Edit';

  @override
  String get workoutSheetTitle => 'TYPE  ·  LOG';

  @override
  String get workoutTypeSelect => 'TYPE  ·  SELECT';

  @override
  String get workoutCardioTypeTitle => 'CARDIO  ·  TYPE';

  @override
  String get workoutPilatesTypeTitle => 'PILATES  ·  TYPE';

  @override
  String get workoutSportTypeTitle => 'SPORT  ·  TYPE';

  @override
  String get workoutOtherNameTitle => 'OTHER  ·  NAME';

  @override
  String get workoutMuscleGroupTitle => 'MUSCLE  ·  GROUP';

  @override
  String get workoutDurationIntensityTitle => 'DURATION  ·  INTENSITY';

  @override
  String get workoutSetsTitle => 'SETS  ·  LOG';

  @override
  String get workoutCalorieTitle => 'CALORIE  ·  EST';

  @override
  String get workoutErrorMuscleGroup => 'Choose a muscle group';

  @override
  String get workoutErrorNoSets => 'Add at least one set';

  @override
  String get workoutErrorMinDuration => 'Duration must be at least 5 minutes';

  @override
  String get workoutSaved => 'Workout logged';

  @override
  String get workoutOtherNameField => 'Activity name';

  @override
  String workoutSwitchSuggestion(String type, String subType) {
    return 'Switch to $type · $subType?';
  }

  @override
  String get workoutExerciseSearch => 'Search exercises';

  @override
  String get unitMinutes => 'min';

  @override
  String get workoutWithWeight => 'Added weight';

  @override
  String get workoutWeightField => 'Weight kg';

  @override
  String get workoutAddSet => '+ Add a set';

  @override
  String get workoutReps => 'Reps';

  @override
  String get workoutEstimatedBurn => 'Estimated burn';

  @override
  String get workoutIntensityLow => 'Low';

  @override
  String get workoutIntensityMedium => 'Medium';

  @override
  String get workoutIntensityHigh => 'High';

  @override
  String get workoutTypeCardio => 'Cardio';

  @override
  String get workoutTypeStrength => 'Strength';

  @override
  String get workoutTypePilates => 'Pilates';

  @override
  String get workoutTypeBall => 'Ball sports';

  @override
  String get workoutTypeOther => 'Other';

  @override
  String get subTypeRunning => 'Running';

  @override
  String get subTypeJumpRope => 'Jump rope';

  @override
  String get subTypeAerobics => 'Dance aerobics';

  @override
  String get subTypeHiit => 'HIIT';

  @override
  String get subTypeSwimming => 'Swimming';

  @override
  String get subTypeHiking => 'Hiking';

  @override
  String get subTypeCycling => 'Cycling';

  @override
  String get subTypeOther => 'Other';

  @override
  String get subTypeMatPilates => 'Mat Pilates';

  @override
  String get subTypeReformerPilates => 'Reformer Pilates';

  @override
  String get subTypeBasketball => 'Basketball';

  @override
  String get subTypeBadminton => 'Badminton';

  @override
  String get subTypeTennis => 'Tennis';

  @override
  String get subTypeTableTennis => 'Table tennis';

  @override
  String get subTypeFootball => 'Soccer';

  @override
  String get muscleChest => 'Chest';

  @override
  String get muscleBack => 'Back';

  @override
  String get muscleLegs => 'Legs';

  @override
  String get muscleShoulders => 'Shoulders';

  @override
  String get muscleArms => 'Arms';

  @override
  String get muscleCore => 'Core';

  @override
  String get dietSheetTitle => 'MEAL  ·  LOG';

  @override
  String get dietMealTypeTitle => 'MEAL  ·  TYPE';

  @override
  String get dietEntryMethodTitle => 'ENTRY  ·  METHOD';

  @override
  String get mealBreakfast => 'Breakfast';

  @override
  String get mealLunch => 'Lunch';

  @override
  String get mealDinner => 'Dinner';

  @override
  String get mealSnack => 'Snack';

  @override
  String get dietMethodSearch => 'Search';

  @override
  String get dietMethodManual => 'Manual';

  @override
  String get dietSearchFood => 'Search food';

  @override
  String get dietSearchHint => 'Chicken breast, oats…';

  @override
  String get dietFoodName => 'Food name';

  @override
  String get dietGrams => 'Grams';

  @override
  String get dietCalories => 'Calories *';

  @override
  String get dietProtein => 'Protein g (optional)';

  @override
  String get dietErrorName => 'Enter a food name';

  @override
  String get dietErrorCalories => 'Enter the calories';

  @override
  String get dietSaved => 'Meal logged';

  @override
  String get healthSheetTitle => 'HEALTH  ·  LOG';

  @override
  String get healthMeasureTitle => 'BODY  ·  MEASURE';

  @override
  String get healthPeriodTitle => 'PERIOD  ·  LOG';

  @override
  String get healthSymptomsTitle => 'SYMPTOMS';

  @override
  String get measureWeightKg => 'Weight kg';

  @override
  String get measureWaistCm => 'Waist cm';

  @override
  String get measureHipCm => 'Hips cm';

  @override
  String get measureChestCm => 'Chest cm';

  @override
  String get measureThighCm => 'Thigh cm';

  @override
  String get periodStart => 'Period started';

  @override
  String get periodOngoing => 'Ongoing';

  @override
  String get periodEnd => 'Period ended';

  @override
  String get periodIntensityLight => 'Light';

  @override
  String get periodIntensityModerate => 'Moderate';

  @override
  String get periodIntensityHeavy => 'Heavy';

  @override
  String get symptomCramps => 'Cramps';

  @override
  String get symptomMoodSwings => 'Mood swings';

  @override
  String get symptomSwelling => 'Bloating';

  @override
  String get symptomAcne => 'Acne';

  @override
  String get symptomFatigue => 'Fatigue';

  @override
  String get symptomBackPain => 'Lower back pain';

  @override
  String get healthErrorEmpty => 'Fill in at least one field';

  @override
  String get healthSaved => 'Health data logged';

  @override
  String get sleepSheetTitle => 'SLEEP  ·  LOG';

  @override
  String get sleepTimeTitle => 'SLEEP  ·  TIME';

  @override
  String get sleepDurationTitle => 'DURATION  ·  CALC';

  @override
  String get sleepQualityTitle => 'SLEEP  ·  QUALITY';

  @override
  String get sleepBedtime => 'Bedtime';

  @override
  String get sleepWake => 'Wake up';

  @override
  String get sleepDuration => 'Sleep duration';

  @override
  String get sleepShortConfirm => 'Less than 1 hour of sleep. Save anyway?';

  @override
  String get sleepSaved => 'Sleep logged';

  @override
  String get supplementSheetTitle => 'SUPPLEMENT  ·  LOG';

  @override
  String get supplementSelectTitle => 'SUPPLEMENT  ·  SELECT';

  @override
  String get supplementCustomTitle => 'CUSTOM  ·  ADD';

  @override
  String get supplementNameField => 'Name';

  @override
  String get supplementNameHint => 'e.g. glutamine';

  @override
  String get supplementDosageField => 'Dosage';

  @override
  String get supplementDosageHint => '30 g, 2 capsules';

  @override
  String get supplementErrorEmpty => 'Choose or enter at least one supplement';

  @override
  String get supplementSaved => 'Supplements logged';

  @override
  String get supplementProteinPowder => 'Protein powder';

  @override
  String get supplementCreatine => 'Creatine';

  @override
  String get supplementVitaminD => 'Vitamin D';

  @override
  String get supplementCollagen => 'Collagen';

  @override
  String get supplementFishOil => 'Fish oil';

  @override
  String get supplementVitaminC => 'Vitamin C';

  @override
  String get supplementIron => 'Iron';

  @override
  String get supplementFolicAcid => 'Folic acid';

  @override
  String get supplementMagnesium => 'Magnesium';

  @override
  String get supplementZinc => 'Zinc';

  @override
  String get onboardingConsentEyebrow => 'LEGAL & PRIVACY';

  @override
  String get onboardingConsentTitle => 'Terms &\n';

  @override
  String get onboardingConsentItalic => 'privacy';

  @override
  String get onboardingConsentIntro =>
      'Before you start using 3D Mirror, please confirm the following:';

  @override
  String get onboardingConsentBullet1 =>
      'Your body data (height, weight, measurements) is used to build your personal 3D body model';

  @override
  String get onboardingConsentBullet2 =>
      'Body photos are uploaded to and stored on our servers to build your body model. They may be analysed by a third-party AI service provider, named in the Privacy Policy.';

  @override
  String get onboardingConsentBullet3 =>
      'Your data is stored on our servers and used to provide 3D Mirror. We do not sell your personal data.';

  @override
  String get onboardingConsentBullet4 =>
      'Predictions are estimates for reference only, not medical advice';

  @override
  String get onboardingAcceptTerms =>
      'I have read and agree to the Terms of Service';

  @override
  String get onboardingAcceptTermsSub => 'Required to use 3D Mirror';

  @override
  String get onboardingAcceptPrivacy =>
      'I have read and agree to the Privacy Policy';

  @override
  String get onboardingAcceptPrivacySub => 'Includes how AI uses your data';

  @override
  String onboardingAgeValue(int age) {
    return '$age yrs';
  }

  @override
  String get onboardingHeightPicker => 'Height (cm)';

  @override
  String get onboardingWeightPicker => 'Weight (kg)';

  @override
  String get photoScanEyebrow => 'BODY SCAN';

  @override
  String get photoTitleLead => 'Capture your\n';

  @override
  String get photoTitleEmphasis => 'shape';

  @override
  String get photoIntro =>
      'Take photos from three angles to help the AI build a more accurate 3D body model.';

  @override
  String get photoAllDone => 'All done ✓';

  @override
  String photoProgress(int count) {
    return '$count / 3 done';
  }

  @override
  String get photoLater => 'Later';

  @override
  String get photoUploadAndFinish => 'Upload and finish';

  @override
  String get photoSkipRestAndFinish => 'Skip the rest and finish';

  @override
  String get photoUploadFailed =>
      'Upload failed. Check your connection and try again.';

  @override
  String get photoUploadTimedOut =>
      'The upload took too long. Check your connection and try again.';

  @override
  String get photoAngleFront => 'Front';

  @override
  String get photoAngleSide => 'Side';

  @override
  String get photoAngleBack => 'Back';

  @override
  String get photoHintFront => 'Face the camera';

  @override
  String get photoHintSide => 'Stand side-on (90°)';

  @override
  String get photoHintBack => 'Face away from the camera';

  @override
  String get analysisStatusOk => 'Body analysis complete';

  @override
  String get analysisStatusUnavailable =>
      'Body analysis is currently unavailable';

  @override
  String get analysisStatusFailed =>
      'Body analysis failed. Please retake the photos later';

  @override
  String get analysisStatusDisabled => 'AI analysis is off';

  @override
  String get workoutOther => 'Other';

  @override
  String get inputBodyDataTitle => 'BODY  ·  DATA';

  @override
  String get inputActivityTitle => 'TODAY\'S ACTIVITY';

  @override
  String inputDayLabel(int day, String date) {
    return 'DAY $day  ·  $date';
  }

  @override
  String get inputPickWeight => 'Weight (kg)';

  @override
  String get inputPickBodyFat => 'Body fat (%)';

  @override
  String get inputPickWaist => 'Waist (cm)';

  @override
  String get inputPickDuration => 'Workout duration (min)';

  @override
  String get historyTodayRecord => 'TODAY  ·  RECORD';

  @override
  String get historyRecordsTitle => 'RECORDS';

  @override
  String get historyCompareSelect => 'COMPARE  ·  SELECT';

  @override
  String get historySelectedTwo => '2 selected';

  @override
  String historySelectMore(int count) {
    return 'Select $count more';
  }

  @override
  String get historyCompareAction => 'Compare';

  @override
  String get historyVsPrev => 'vs prev';

  @override
  String get predictTag => 'PREDICT';

  @override
  String get snapshotMasthead => 'SNAPSHOTS';

  @override
  String snapshotRecordCount(int count) {
    return '$count RECORDS';
  }

  @override
  String get snapshotWeightTrend => 'WEIGHT  ·  TREND';

  @override
  String get snapshotSessions => 'SESSIONS';

  @override
  String get snapshotSessionsUnit => 'total';

  @override
  String get snapshotWeightChange => 'WEIGHT CHANGE';

  @override
  String get snapshotDaysActive => 'DAYS ACTIVE';

  @override
  String get snapshotDaysUnit => 'days';

  @override
  String get snapshotLatest => 'LATEST';

  @override
  String get compareBodyCompare => 'BODY  ·  COMPARE';

  @override
  String get compareOverlay => 'Overlay';

  @override
  String get compareDelta => 'DELTA';

  @override
  String comparePredictLabel(int weeks) {
    return 'Predicted · ${weeks}W';
  }

  @override
  String get predictMasthead => 'PREDICT';

  @override
  String get predictBodyFuture => 'BODY  ·  FUTURE';

  @override
  String get predictTimeRange => 'TIME  ·  RANGE';

  @override
  String predictWeeks(int weeks) {
    return '$weeks W';
  }

  @override
  String get predictHistoryCompare => 'HISTORY  ·  COMPARE';

  @override
  String get predictedWeight => 'PREDICTED  ·  WEIGHT';

  @override
  String get predictConfidence => 'Confidence';

  @override
  String predictBasedOn(int count) {
    return 'Based on $count records';
  }

  @override
  String get predictNotEnoughTitle => 'Not enough data';

  @override
  String get predictNotEnoughBody =>
      'Log your body data on 2 days at least\na week apart to unlock predictions';

  @override
  String get predictTrendCapped => 'Limited to a realistic pace';

  @override
  String get labelHip => 'Hips';

  @override
  String get labelShoulder => 'Shoulders';

  @override
  String get labelMuscle => 'Muscle';

  @override
  String get coachMasthead => 'COACH';

  @override
  String get coachGoalTarget => 'GOAL  ·  TARGET';

  @override
  String get coachNeedsSession => 'Log your body data once to set a goal';

  @override
  String get coachSaveTarget => 'SAVE  ·  TARGET';

  @override
  String get coachTargetSaved => 'Goal saved · see it in Mirror';

  @override
  String get coachInsights => 'THIS WEEK  ·  INSIGHTS';

  @override
  String get coachLibraryEntry => 'EXERCISE  ·  LIBRARY';

  @override
  String get coachCategoryTraining => 'TRAINING';

  @override
  String get coachCategoryNutrition => 'NUTRITION';

  @override
  String get coachCategoryRecovery => 'RECOVERY';

  @override
  String get coachTrainingNotStartedTitle => 'No training yet this week';

  @override
  String get coachTrainingNotStartedBody =>
      'Aim for 3 workouts this week. Start with 30 minutes of cardio.';

  @override
  String coachTrainingFewDaysTitle(int days) {
    return 'Training days this week: $days';
  }

  @override
  String get coachTrainingFewDaysBody =>
      'You\'re short of your goal. A strength workout tomorrow would help.';

  @override
  String coachTrainingOnTrackTitle(int days) {
    return 'Training days this week: $days. Keep it up!';
  }

  @override
  String get coachTrainingOnTrackBody =>
      'Good training frequency. Keep at least one rest day.';

  @override
  String get coachWeightStableTitle => 'Your weight is stable';

  @override
  String get coachWeightStableBody =>
      'If your goal is fat loss, try eating 200 kcal less each day.';

  @override
  String coachWeightUpTitle(String delta) {
    return 'Up $delta kg this week';
  }

  @override
  String get coachWeightUpBody =>
      'Check your recent meals: cut back on refined carbs and late-night eating.';

  @override
  String coachWeightDownTitle(String delta) {
    return 'Down $delta kg this week';
  }

  @override
  String get coachWeightDownBody =>
      'Good progress! Get enough protein (1.6 g per kg of body weight).';

  @override
  String get coachDietStartLoggingTitle => 'Start logging your meals';

  @override
  String get coachDietStartLoggingBody =>
      'Logging what you eat is key to losing fat. Start with one meal today.';

  @override
  String get coachRecoveryAfterStrengthTitle =>
      'Recover after strength training';

  @override
  String get coachRecoveryAfterStrengthBody =>
      'Have protein within 30 minutes of training, and sleep 7–9 hours to build muscle.';

  @override
  String get coachRecoverySleepTitle => 'Sleep is the best recovery';

  @override
  String get coachRecoverySleepBody =>
      'Sleep 7–9 hours a night. It helps fat metabolism and recovery.';

  @override
  String get libraryMasthead => 'LIBRARY';

  @override
  String get librarySearchHint => 'Search exercises or equipment…';

  @override
  String get libraryAll => 'All';

  @override
  String get challengeMasthead => 'CHALLENGE';

  @override
  String get challengeStarted =>
      'Challenge started! Keep going to the end of the month';

  @override
  String challengeStartFailed(String error) {
    return 'Couldn\'t start the challenge: $error';
  }

  @override
  String get challengeAbandonTitle => 'Give up the challenge?';

  @override
  String get challengeAbandonBody =>
      'This month\'s progress will be cleared. You can start again next month.';

  @override
  String get challengeAbandonConfirm => 'Give up';

  @override
  String challengeActionFailed(String error) {
    return 'Something went wrong: $error';
  }

  @override
  String get challengeMonthly => 'MONTHLY  ·  CHALLENGE';

  @override
  String get challengeIntro =>
      'Set a goal for this month. Reach it and get 20% off next month\'s subscription.';

  @override
  String get challengeLocked =>
      'Once set, the goal can\'t be changed this month.';

  @override
  String get challengeGoalType => 'GOAL  ·  TYPE';

  @override
  String get challengeComposite => 'Combined';

  @override
  String get challengeTargetValue => 'TARGET  ·  VALUE';

  @override
  String get challengeTargetWeight => 'Target weight kg';

  @override
  String get challengeTargetBodyFat => 'Target body fat %';

  @override
  String get challengeTargetWaist => 'Target waist cm';

  @override
  String get challengeStart => 'START  ·  CHALLENGE';

  @override
  String get challengeDaysRemaining => 'DAYS  ·  REMAINING';

  @override
  String get challengeAchieved => 'GOAL  ·  ACHIEVED';

  @override
  String get challengeDiscount =>
      '20% off next month\'s subscription, applied automatically when you renew.';

  @override
  String get challengeAbandonLink => 'Give up this month\'s challenge';

  @override
  String get challengeNoData => 'No data yet';

  @override
  String get challengeColMetric => 'METRIC';

  @override
  String get challengeColCurrent => 'NOW';

  @override
  String get challengeColTarget => 'TARGET';

  @override
  String get challengeColDelta => 'DIFF';

  @override
  String get labelNickname => 'Nickname';

  @override
  String get nicknameOptional => 'Optional';

  @override
  String errorMinAge(int minAge) {
    return 'You must be at least $minAge to use 3D Mirror';
  }

  @override
  String get errorProfileIncomplete => 'Please complete your profile first';

  @override
  String get errorTermsNotAccepted =>
      'Please accept the Terms of Service and Privacy Policy first';

  @override
  String get meNicknameHelp => 'Leave empty to show the default name';

  @override
  String get btnSave => 'Save';

  @override
  String get meSupplements => 'MY  ·  SUPPLEMENTS';

  @override
  String get meSupplementsSub => 'Plan what you take, and on which days';

  @override
  String meSupplementsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count left to log today',
      one: '1 left to log today',
    );
    return '$_temp0';
  }

  @override
  String get meSupplementsAllDone => 'All logged today';

  @override
  String get supplementPlanMasthead => 'MY  SUPPLEMENTS';

  @override
  String get supplementPlanIntro =>
      'Add what you take and on which days. When you open the app, you\'ll see which of today\'s supplements are not logged yet.';

  @override
  String get supplementPlanEmpty => 'No supplements planned yet';

  @override
  String get supplementPlanAdd => '+ Add a supplement';

  @override
  String get supplementPlanAddTitle => 'Add a supplement';

  @override
  String get supplementPlanEditTitle => 'Edit supplement';

  @override
  String get supplementPlanDays => 'Days';

  @override
  String get supplementEveryDay => 'Every day';

  @override
  String get supplementPlanDelete => 'Delete';

  @override
  String get supplementPlanChooseOne => 'Choose or enter a supplement';

  @override
  String get supplementPlanChooseDay => 'Choose at least one day';

  @override
  String get supplementPlanLoadFailed => 'Couldn\'t load. Tap to retry';

  @override
  String get errorSupplementPlanDuplicate =>
      'This supplement is already in your plan';

  @override
  String errorSupplementPlanLimit(int max) {
    return 'You can plan up to $max supplements';
  }

  @override
  String get errorSupplementPlanNotFound =>
      'This supplement is no longer in your plan';

  @override
  String get todaySupplementsTitle => 'TODAY  ·  SUPPLEMENTS';

  @override
  String get supplementTodayPlanned => 'TODAY  ·  PLANNED';

  @override
  String get supplementLogAction => 'LOG';

  @override
  String get supplementLoggedToday => 'Logged today';

  @override
  String get exerciseBenchPress => 'Bench press';

  @override
  String get exerciseDumbbellBenchPress => 'Dumbbell bench press';

  @override
  String get exerciseInclineBenchPress => 'Incline bench press';

  @override
  String get exerciseDeclineBenchPress => 'Decline bench press';

  @override
  String get exerciseDumbbellFly => 'Dumbbell fly';

  @override
  String get exerciseCableFly => 'Cable fly';

  @override
  String get exercisePecDeckFly => 'Pec deck fly';

  @override
  String get exerciseMachineChestPress => 'Machine chest press';

  @override
  String get exercisePushUp => 'Push-up';

  @override
  String get exerciseDiamondPushUp => 'Diamond push-up';

  @override
  String get exercisePullUp => 'Pull-up';

  @override
  String get exerciseBarbellRow => 'Barbell row';

  @override
  String get exerciseDumbbellRow => 'Dumbbell row';

  @override
  String get exerciseTBarRow => 'T-bar row';

  @override
  String get exerciseSeatedMachineRow => 'Seated machine row';

  @override
  String get exerciseLatPulldown => 'Lat pulldown';

  @override
  String get exerciseSeatedCableRow => 'Seated cable row';

  @override
  String get exerciseStraightArmPulldown => 'Straight-arm pulldown';

  @override
  String get exerciseBentOverReverseFly => 'Bent-over reverse fly';

  @override
  String get exerciseDeadlift => 'Deadlift';

  @override
  String get exerciseSquat => 'Squat';

  @override
  String get exerciseLegPress => 'Leg press';

  @override
  String get exerciseLegExtension => 'Leg extension';

  @override
  String get exerciseLegCurl => 'Leg curl';

  @override
  String get exerciseHipThrust => 'Hip thrust';

  @override
  String get exerciseBulgarianSplitSquat => 'Bulgarian split squat';

  @override
  String get exerciseDumbbellLunge => 'Dumbbell lunge';

  @override
  String get exerciseSumoSquat => 'Sumo squat';

  @override
  String get exerciseStandingCalfRaise => 'Standing calf raise';

  @override
  String get exerciseBoxSquat => 'Box squat';

  @override
  String get exerciseDumbbellShoulderPress => 'Dumbbell shoulder press';

  @override
  String get exerciseOverheadPress => 'Overhead press';

  @override
  String get exerciseMachineShoulderPress => 'Machine shoulder press';

  @override
  String get exerciseArnoldPress => 'Arnold press';

  @override
  String get exerciseLateralRaise => 'Lateral raise';

  @override
  String get exerciseFrontRaise => 'Front raise';

  @override
  String get exerciseCableLateralRaise => 'Cable lateral raise';

  @override
  String get exerciseCableFrontRaise => 'Cable front raise';

  @override
  String get exerciseRearDeltFly => 'Rear delt fly';

  @override
  String get exerciseUprightRow => 'Upright row';

  @override
  String get exerciseBarbellCurl => 'Barbell curl';

  @override
  String get exerciseDumbbellCurl => 'Dumbbell curl';

  @override
  String get exerciseHammerCurl => 'Hammer curl';

  @override
  String get exercisePreacherCurl => 'Preacher curl';

  @override
  String get exerciseReverseCurl => 'Reverse curl';

  @override
  String get exerciseCableCurl => 'Cable curl';

  @override
  String get exerciseCloseGripBenchPress => 'Close-grip bench press';

  @override
  String get exerciseDips => 'Dips';

  @override
  String get exerciseTricepsPushdown => 'Triceps pushdown';

  @override
  String get exerciseOverheadDumbbellExtension => 'Overhead dumbbell extension';

  @override
  String get exerciseSitUp => 'Sit-up';

  @override
  String get exerciseCrunch => 'Crunch';

  @override
  String get exercisePlank => 'Plank';

  @override
  String get exerciseRussianTwist => 'Russian twist';

  @override
  String get exerciseHangingLegRaise => 'Hanging leg raise';

  @override
  String get exerciseObliqueCrunch => 'Oblique crunch';

  @override
  String get exerciseDeadBug => 'Dead bug';

  @override
  String get exerciseSuperman => 'Superman';

  @override
  String get exerciseCableCrunch => 'Cable crunch';

  @override
  String get exerciseAbWheelRollout => 'Ab wheel rollout';

  @override
  String get equipmentBarbell => 'Barbell';

  @override
  String get equipmentDumbbell => 'Dumbbell';

  @override
  String get equipmentBodyweight => 'Bodyweight';

  @override
  String get equipmentMachine => 'Machine';

  @override
  String get equipmentCable => 'Cable';

  @override
  String get foodChickenBreast => 'Chicken breast';

  @override
  String get foodLeanBeef => 'Beef (lean)';

  @override
  String get foodLeanPork => 'Pork (lean)';

  @override
  String get foodSalmon => 'Salmon';

  @override
  String get foodCannedTuna => 'Canned tuna';

  @override
  String get foodShrimp => 'Shrimp';

  @override
  String get foodEgg => 'Egg';

  @override
  String get foodEggWhite => 'Egg white';

  @override
  String get foodSteamedFish => 'Steamed fish';

  @override
  String get foodFriedChickenBreast => 'Fried chicken breast';

  @override
  String get foodWhiteRice => 'White rice';

  @override
  String get foodOats => 'Oats';

  @override
  String get foodWholeWheatBread => 'Whole wheat bread';

  @override
  String get foodPasta => 'Pasta';

  @override
  String get foodSweetPotato => 'Sweet potato';

  @override
  String get foodPotato => 'Potato';

  @override
  String get foodCorn => 'Corn';

  @override
  String get foodSteamedBun => 'Steamed bun (mantou)';

  @override
  String get foodRicePorridge => 'Rice porridge (congee)';

  @override
  String get foodMeatBun => 'Meat bun (baozi)';

  @override
  String get foodPorkCabbageDumplings => 'Pork & cabbage dumplings';

  @override
  String get foodBroccoli => 'Broccoli';

  @override
  String get foodSpinach => 'Spinach';

  @override
  String get foodCucumber => 'Cucumber';

  @override
  String get foodTomato => 'Tomato';

  @override
  String get foodCarrot => 'Carrot';

  @override
  String get foodNapaCabbage => 'Napa cabbage';

  @override
  String get foodGreenSalad => 'Green salad';

  @override
  String get foodTomatoEggStirFry => 'Tomato and egg stir-fry';

  @override
  String get foodApple => 'Apple';

  @override
  String get foodBanana => 'Banana';

  @override
  String get foodBlueberries => 'Blueberries';

  @override
  String get foodOrange => 'Orange';

  @override
  String get foodStrawberries => 'Strawberries';

  @override
  String get foodWholeMilk => 'Whole milk';

  @override
  String get foodGreekYogurt => 'Greek yogurt';

  @override
  String get foodSoyMilk => 'Soy milk (unsweetened)';

  @override
  String get foodTofu => 'Tofu';

  @override
  String get foodEdamame => 'Edamame';

  @override
  String get foodChickpeas => 'Chickpeas';

  @override
  String get foodAlmonds => 'Almonds';

  @override
  String get foodPeanuts => 'Peanuts';

  @override
  String get foodOliveOil => 'Olive oil';

  @override
  String get foodWheyProtein => 'Whey protein powder';

  @override
  String get foodAmericano => 'Americano';

  @override
  String get foodWholeMilkLatte => 'Latte (whole milk)';

  @override
  String get foodDarkChocolate => 'Dark chocolate (70%)';

  @override
  String get foodEnergyBar => 'Energy bar';
}
