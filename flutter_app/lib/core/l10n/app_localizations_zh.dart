// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class SZh extends S {
  SZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => '3D Mirror';

  @override
  String get authSubtitle => '你的身体，你来定义';

  @override
  String get tabPhone => '手机号';

  @override
  String get tabEmail => '邮箱';

  @override
  String get sendCode => '发送验证码';

  @override
  String get resendCode => '重新发送';

  @override
  String resendIn(int sec) {
    return '${sec}S  ·  重发';
  }

  @override
  String get codePlaceholder => '6位验证码';

  @override
  String get verifyLogin => '验证并登录';

  @override
  String get orDivider => 'OR';

  @override
  String get appleLogin => '使用 Apple 登录';

  @override
  String get privacyNote => '登录即表示同意';

  @override
  String get privacyLink => '隐私政策';

  @override
  String get and => '和';

  @override
  String get termsLink => '用户协议';

  @override
  String get errorInvalidCode => '验证码错误或已过期';

  @override
  String get errorSendFailed => '发送失败，请稍后重试';

  @override
  String get errorNetwork => '网络错误，请检查连接';

  @override
  String get onboardingStep1Eyebrow => 'ABOUT YOU';

  @override
  String get onboardingStep1Title => '告诉我\n你的';

  @override
  String get onboardingStep1Italic => '基本信息';

  @override
  String get onboardingStep2Eyebrow => 'YOUR GOAL';

  @override
  String get onboardingStep2Title => '你的\n';

  @override
  String get onboardingStep2Italic => '目标';

  @override
  String get genderMale => '男';

  @override
  String get genderFemale => '女';

  @override
  String get labelAge => '年龄';

  @override
  String get labelHeight => '身高';

  @override
  String get goalLoseFat => '减脂';

  @override
  String get goalLoseFatSub => 'Fat Loss — 减少体脂，提升体型';

  @override
  String get goalBuildMuscle => '增肌';

  @override
  String get goalBuildMuscleSub => 'Muscle — 增加肌肉量，提升力量';

  @override
  String get goalRecomp => '塑形';

  @override
  String get goalRecompSub => 'Recomposition — 减脂增肌同步';

  @override
  String get goalHealth => '健康';

  @override
  String get goalHealthSub => 'Wellness — 保持健康，改善体能';

  @override
  String get btnNext => '下一步';

  @override
  String get btnBack => '返回';

  @override
  String get btnStart => '开始使用';

  @override
  String get inputEyebrow => '今日记录';

  @override
  String get inputTitle => '告诉我\n你的';

  @override
  String get inputItalic => '身体';

  @override
  String get inputSubtitle => '数据越多，镜像越准';

  @override
  String get labelWeight => '体重';

  @override
  String get labelBodyFat => '体脂率';

  @override
  String get labelWaist => '腰围';

  @override
  String get labelWorkout => '今日运动';

  @override
  String get labelDuration => '时长';

  @override
  String get labelIntensity => '强度';

  @override
  String get intensityLow => '轻';

  @override
  String get intensityMed => '中';

  @override
  String get intensityHigh => '强';

  @override
  String get workoutStrength => '力量';

  @override
  String get workoutCardio => '有氧';

  @override
  String get workoutHiit => 'HIIT';

  @override
  String get workoutWalk => '步行';

  @override
  String get workoutYoga => '瑜伽';

  @override
  String get workoutRest => '休息日';

  @override
  String get workoutSwim => '游泳';

  @override
  String get workoutCycling => '骑行';

  @override
  String get ctaGenerate => '生成角色';

  @override
  String get unitKg => 'kg';

  @override
  String get unitPct => '%';

  @override
  String get unitCm => 'cm';

  @override
  String get unitMin => 'min';

  @override
  String get confirmBtn => '确认';

  @override
  String get cancelBtn => '取消';

  @override
  String get resultBack => '返回';

  @override
  String get resultItalic => '身体镜像';

  @override
  String get resultSubtitle => '基于今日数据生成';

  @override
  String get metricWeight => '体重';

  @override
  String get metricBodyFat => '体脂率';

  @override
  String get metricLeanMass => '瘦体重';

  @override
  String get compareTitle => 'COMPARE';

  @override
  String get compareNow => '现在';

  @override
  String get rotateHint => '拖动旋转';

  @override
  String get saveShare => '保存 · 分享';

  @override
  String get historyEyebrow => 'TRANSFORMATION';

  @override
  String get historyTitle => '每一次\n';

  @override
  String get historyItalic => '记录';

  @override
  String get historyEmpty => '还没有记录';

  @override
  String get historyEmptySub => '完成第一次输入开始追踪';

  @override
  String get historyStart => '开始记录';

  @override
  String get historyReplay => '点击复现 3D 形体';

  @override
  String get vsLastWeek => 'vs 上周';

  @override
  String get navHistory => '历史';

  @override
  String get navInput => '记录';

  @override
  String get loadFailed => '加载失败';

  @override
  String get retry => '重试';

  @override
  String get saveFailed => '保存失败';

  @override
  String get meTitle => 'ME';

  @override
  String get meUserName => '3D Mirror 用户';

  @override
  String get meChallenge => 'CHALLENGE  ·  MODE';

  @override
  String get meChallengeSub => '月目标 · 达成享 8 折';

  @override
  String get meSubscription => 'SUBSCRIPTION';

  @override
  String get meSubscriptionSub => '管理订阅';

  @override
  String get meProfile => 'PROFILE';

  @override
  String meProfileValue(String gender, String height) {
    return '$gender · $height cm';
  }

  @override
  String get meProfileSheetTitle => '性别和身高';

  @override
  String get meLanguage => 'LANGUAGE';

  @override
  String get meSignOut => 'SIGN  ·  OUT';

  @override
  String get comingSoon => 'SOON';

  @override
  String get languageSheetTitle => '语言';

  @override
  String get languageSystem => '跟随系统';

  @override
  String languageSystemCurrent(String language) {
    return '跟随系统 · $language';
  }

  @override
  String get languageZh => '简体中文';

  @override
  String get languageEn => 'English';

  @override
  String get brandMasthead => '3D MIRROR';

  @override
  String get authTitleLead => '开始\n';

  @override
  String get authTitleEmphasis => '蜕变';

  @override
  String get authContinueWith => 'CONTINUE WITH';

  @override
  String get phonePlaceholder => '手机号';

  @override
  String get countrySearchHint => '搜索国家/地区或区号';

  @override
  String get countryNoMatch => '没有找到匹配的国家/地区';

  @override
  String get errorPhoneEmpty => '请输入手机号';

  @override
  String get errorPhoneNeedsCountryCode => '请选择国家/地区代码，例如 +86';

  @override
  String get errorPhoneInvalid => '该国家/地区的手机号格式不正确';

  @override
  String get errorPhoneNotMobile => '仅支持手机号，不支持座机、免费电话等号码';

  @override
  String get errorEmailEmpty => '请输入邮箱';

  @override
  String get errorEmailInvalid => '邮箱格式不正确';

  @override
  String get errorRateLimited => '请求过于频繁，请稍后再试';

  @override
  String get errorCodeAttemptsExceeded => '验证码错误次数过多，请重新获取';

  @override
  String get errorAppleSignIn => 'Apple 登录失败，请重试';

  @override
  String errorNetworkStatus(int status) {
    return '网络错误 ($status)';
  }

  @override
  String get sessionExpired => '登录已过期，请重新登录';

  @override
  String get fabWorkout => '运动';

  @override
  String get fabDiet => '饮食';

  @override
  String get fabSleep => '睡眠';

  @override
  String get fabHealth => '健康';

  @override
  String get fabSupplement => '补剂';

  @override
  String get sheetSave => 'SAVE  ·  RECORD';

  @override
  String saveFailedDetail(String error) {
    return '保存失败：$error';
  }

  @override
  String get logOptional => '选填';

  @override
  String get logIntensityTitle => 'INTENSITY';

  @override
  String get editBtn => '修改';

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
  String get workoutErrorMuscleGroup => '请选择训练部位';

  @override
  String get workoutErrorNoSets => '请至少添加一组';

  @override
  String get workoutErrorMinDuration => '时长至少 5 分钟';

  @override
  String get workoutSaved => '运动已记录';

  @override
  String get workoutOtherNameField => '运动名称';

  @override
  String workoutSwitchSuggestion(String type, String subType) {
    return '改为 $type · $subType？';
  }

  @override
  String get workoutExerciseSearch => '搜索动作';

  @override
  String get unitMinutes => '分钟';

  @override
  String get workoutWithWeight => '附加负重';

  @override
  String get workoutWeightField => '负重 kg';

  @override
  String get workoutAddSet => '+ 添加一组';

  @override
  String get workoutReps => '次数';

  @override
  String get workoutEstimatedBurn => '估算消耗';

  @override
  String get workoutIntensityLow => '低';

  @override
  String get workoutIntensityMedium => '中';

  @override
  String get workoutIntensityHigh => '高';

  @override
  String get workoutTypeCardio => '有氧';

  @override
  String get workoutTypeStrength => '无氧';

  @override
  String get workoutTypePilates => '普拉提';

  @override
  String get workoutTypeBall => '球类';

  @override
  String get workoutTypeOther => '其他';

  @override
  String get subTypeRunning => '跑步';

  @override
  String get subTypeJumpRope => '跳绳';

  @override
  String get subTypeAerobics => '跳操';

  @override
  String get subTypeHiit => 'HIIT';

  @override
  String get subTypeSwimming => '游泳';

  @override
  String get subTypeHiking => '爬山';

  @override
  String get subTypeCycling => '骑行';

  @override
  String get subTypeOther => '其他';

  @override
  String get subTypeMatPilates => '垫上普拉提';

  @override
  String get subTypeReformerPilates => '器械普拉提';

  @override
  String get subTypeBasketball => '篮球';

  @override
  String get subTypeBadminton => '羽毛球';

  @override
  String get subTypeTennis => '网球';

  @override
  String get subTypeTableTennis => '乒乓球';

  @override
  String get subTypeFootball => '足球';

  @override
  String get muscleChest => '胸';

  @override
  String get muscleBack => '背';

  @override
  String get muscleLegs => '腿';

  @override
  String get muscleShoulders => '肩';

  @override
  String get muscleArms => '手臂';

  @override
  String get muscleCore => '核心';

  @override
  String get dietSheetTitle => 'MEAL  ·  LOG';

  @override
  String get dietMealTypeTitle => 'MEAL  ·  TYPE';

  @override
  String get dietEntryMethodTitle => 'ENTRY  ·  METHOD';

  @override
  String get mealBreakfast => '早餐';

  @override
  String get mealLunch => '午餐';

  @override
  String get mealDinner => '晚餐';

  @override
  String get mealSnack => '加餐';

  @override
  String get dietMethodSearch => '搜索';

  @override
  String get dietMethodManual => '手动';

  @override
  String get dietSearchFood => '搜索食物';

  @override
  String get dietSearchHint => '鸡胸肉、燕麦…';

  @override
  String get dietFoodName => '食物名称';

  @override
  String get dietGrams => '克重';

  @override
  String get dietCalories => '卡路里 *';

  @override
  String get dietProtein => '蛋白质 g（选填）';

  @override
  String get dietErrorName => '请输入食物名称';

  @override
  String get dietErrorCalories => '请输入卡路里';

  @override
  String get dietSaved => '饮食已记录';

  @override
  String get healthSheetTitle => 'HEALTH  ·  LOG';

  @override
  String get healthMeasureTitle => 'BODY  ·  MEASURE';

  @override
  String get healthPeriodTitle => 'PERIOD  ·  LOG';

  @override
  String get healthSymptomsTitle => 'SYMPTOMS';

  @override
  String get measureWeightKg => '体重 kg';

  @override
  String get measureWaistCm => '腰围 cm';

  @override
  String get measureHipCm => '臀围 cm';

  @override
  String get measureChestCm => '胸围 cm';

  @override
  String get measureThighCm => '大腿围 cm';

  @override
  String get periodStart => '经期开始';

  @override
  String get periodOngoing => '进行中';

  @override
  String get periodEnd => '经期结束';

  @override
  String get periodIntensityLight => '轻';

  @override
  String get periodIntensityModerate => '中';

  @override
  String get periodIntensityHeavy => '重';

  @override
  String get symptomCramps => '痛经';

  @override
  String get symptomMoodSwings => '情绪波动';

  @override
  String get symptomSwelling => '水肿';

  @override
  String get symptomAcne => '长痘';

  @override
  String get symptomFatigue => '疲劳';

  @override
  String get symptomBackPain => '腰酸';

  @override
  String get healthErrorEmpty => '请至少填写一项数据';

  @override
  String get healthSaved => '健康数据已记录';

  @override
  String get sleepSheetTitle => 'SLEEP  ·  LOG';

  @override
  String get sleepTimeTitle => 'SLEEP  ·  TIME';

  @override
  String get sleepDurationTitle => 'DURATION  ·  CALC';

  @override
  String get sleepQualityTitle => 'SLEEP  ·  QUALITY';

  @override
  String get sleepBedtime => '入睡';

  @override
  String get sleepWake => '起床';

  @override
  String get sleepDuration => '睡眠时长';

  @override
  String get sleepShortConfirm => '睡眠时间不足 1 小时，是否确认保存？';

  @override
  String get sleepSaved => '睡眠已记录';

  @override
  String get supplementSheetTitle => 'SUPPLEMENT  ·  LOG';

  @override
  String get supplementSelectTitle => 'SUPPLEMENT  ·  SELECT';

  @override
  String get supplementCustomTitle => 'CUSTOM  ·  ADD';

  @override
  String get supplementNameField => '名称';

  @override
  String get supplementNameHint => '如：谷氨酰胺';

  @override
  String get supplementDosageField => '剂量';

  @override
  String get supplementDosageHint => '30g、2粒';

  @override
  String get supplementErrorEmpty => '请至少选择或填写一种补剂';

  @override
  String get supplementSaved => '补剂已记录';

  @override
  String get supplementProteinPowder => '蛋白粉';

  @override
  String get supplementCreatine => '肌酸';

  @override
  String get supplementVitaminD => '维生素D';

  @override
  String get supplementCollagen => '胶原蛋白';

  @override
  String get supplementFishOil => '鱼油';

  @override
  String get supplementVitaminC => '维生素C';

  @override
  String get supplementIron => '铁';

  @override
  String get supplementFolicAcid => '叶酸';

  @override
  String get supplementMagnesium => '镁';

  @override
  String get supplementZinc => '锌';

  @override
  String get onboardingConsentEyebrow => 'LEGAL & PRIVACY';

  @override
  String get onboardingConsentTitle => '条款与\n';

  @override
  String get onboardingConsentItalic => '隐私协议';

  @override
  String get onboardingConsentIntro => '在开始使用 3D Mirror 之前，请确认以下内容：';

  @override
  String get onboardingConsentBullet1 => '你的身体数据（身高、体重、三围）将用于生成专属 3D 体型模型';

  @override
  String get onboardingConsentBullet2 =>
      '体型照片会上传并保存在我们的服务器上，用于生成你的体型模型，并可能由第三方 AI 服务商进行分析，服务商名称见《隐私政策》。';

  @override
  String get onboardingConsentBullet3 =>
      '你的数据保存在我们的服务器上，用于提供 3D Mirror 服务。我们不会出售你的个人信息。';

  @override
  String get onboardingConsentBullet4 => '预测结果仅为估算，仅供参考，不构成医疗建议';

  @override
  String get onboardingAcceptTerms => '我已阅读并同意《服务条款》';

  @override
  String get onboardingAcceptTermsSub => 'Terms of Service';

  @override
  String get onboardingAcceptPrivacy => '我已阅读并同意《隐私政策》';

  @override
  String get onboardingAcceptPrivacySub => 'Privacy Policy — AI Data Usage';

  @override
  String onboardingAgeValue(int age) {
    return '$age 岁';
  }

  @override
  String get onboardingHeightPicker => '身高 (cm)';

  @override
  String get onboardingWeightPicker => '体重 (kg)';

  @override
  String get photoScanEyebrow => 'BODY SCAN';

  @override
  String get photoTitleLead => '记录你的\n';

  @override
  String get photoTitleEmphasis => '体型';

  @override
  String get photoIntro => '拍摄三个角度的照片，帮助 AI 建立更准确的 3D 体型模型。';

  @override
  String get photoAllDone => '全部完成 ✓';

  @override
  String photoProgress(int count) {
    return '已完成 $count / 3';
  }

  @override
  String get photoLater => '稍后再说';

  @override
  String get photoUploadAndFinish => '上传并完成';

  @override
  String get photoSkipRestAndFinish => '跳过剩余并完成';

  @override
  String get photoUploadFailed => '上传失败，请检查网络连接后重试。';

  @override
  String get photoUploadTimedOut => '上传超时，请检查网络连接后重试。';

  @override
  String get photoAngleFront => '前视图';

  @override
  String get photoAngleSide => '侧视图';

  @override
  String get photoAngleBack => '后视图';

  @override
  String get photoHintFront => '面向镜头站立';

  @override
  String get photoHintSide => '侧身 90° 站立';

  @override
  String get photoHintBack => '背对镜头站立';

  @override
  String get analysisStatusOk => '体型分析已完成';

  @override
  String get analysisStatusUnavailable => '体型分析暂不可用';

  @override
  String get analysisStatusFailed => '体型分析失败，请稍后重新拍照';

  @override
  String get analysisStatusDisabled => 'AI 分析未开启';

  @override
  String get workoutOther => '其他';

  @override
  String get inputBodyDataTitle => 'BODY  ·  DATA';

  @override
  String get inputActivityTitle => 'TODAY\'S ACTIVITY';

  @override
  String inputDayLabel(int day, String date) {
    return 'DAY $day  ·  $date';
  }

  @override
  String get inputPickWeight => '体重 (kg)';

  @override
  String get inputPickBodyFat => '体脂率 (%)';

  @override
  String get inputPickWaist => '腰围 (cm)';

  @override
  String get inputPickDuration => '训练时长 (min)';

  @override
  String get historyTodayRecord => 'TODAY  ·  RECORD';

  @override
  String get historyRecordsTitle => 'RECORDS';

  @override
  String get historyCompareSelect => 'COMPARE  ·  SELECT';

  @override
  String get historySelectedTwo => '已选 2 项';

  @override
  String historySelectMore(int count) {
    return '再选 $count 项';
  }

  @override
  String get historyCompareAction => '对比';

  @override
  String get historyVsPrev => 'vs prev';

  @override
  String get predictTag => '预测';

  @override
  String get snapshotMasthead => 'SNAPSHOTS';

  @override
  String snapshotRecordCount(int count) {
    return '$count RECORDS';
  }

  @override
  String get snapshotWeightTrend => 'WEIGHT  ·  TREND';

  @override
  String get snapshotSessions => '记录次数';

  @override
  String get snapshotSessionsUnit => '次';

  @override
  String get snapshotWeightChange => '体重变化';

  @override
  String get snapshotDaysActive => '坚持天数';

  @override
  String get snapshotDaysUnit => '天';

  @override
  String get snapshotLatest => 'LATEST';

  @override
  String get compareBodyCompare => 'BODY  ·  COMPARE';

  @override
  String get compareOverlay => '叠加';

  @override
  String get compareDelta => 'DELTA';

  @override
  String comparePredictLabel(int weeks) {
    return '预测 · ${weeks}W';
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
  String get predictConfidence => '置信度';

  @override
  String predictBasedOn(int count) {
    return '基于 $count 条记录';
  }

  @override
  String get predictNotEnoughTitle => '数据不足';

  @override
  String get predictNotEnoughBody => '在相隔至少 7 天的两天记录身体数据后\n预测功能将自动开启';

  @override
  String get predictTrendCapped => '已按合理变化速度限制';

  @override
  String get labelHip => '臀围';

  @override
  String get labelShoulder => '肩宽';

  @override
  String get labelMuscle => '肌肉量';

  @override
  String get coachMasthead => 'COACH';

  @override
  String get coachGoalTarget => 'GOAL  ·  TARGET';

  @override
  String get coachNeedsSession => '先记录一次身体数据以开启目标设置';

  @override
  String get coachSaveTarget => 'SAVE  ·  TARGET';

  @override
  String get coachTargetSaved => '目标已保存 · 前往 Mirror 查看';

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
  String get coachTrainingNotStartedTitle => '本周尚未开始训练';

  @override
  String get coachTrainingNotStartedBody => '建议本周完成 3 次训练，从 30 分钟有氧开始。';

  @override
  String coachTrainingFewDaysTitle(int days) {
    return '本周已训练 $days 天';
  }

  @override
  String get coachTrainingFewDaysBody => '距离目标还有差距，明天安排一次力量训练效果更佳。';

  @override
  String coachTrainingOnTrackTitle(int days) {
    return '本周已训练 $days 天，保持！';
  }

  @override
  String get coachTrainingOnTrackBody => '训练频率良好，注意保留至少1天恢复日。';

  @override
  String get coachWeightStableTitle => '体重保持稳定';

  @override
  String get coachWeightStableBody => '若目标是减脂，可尝试每日增加 200kcal 热量缺口。';

  @override
  String coachWeightUpTitle(String delta) {
    return '本周体重上升 ${delta}kg';
  }

  @override
  String get coachWeightUpBody => '检查近期饮食，减少精制碳水和夜间进食。';

  @override
  String coachWeightDownTitle(String delta) {
    return '本周体重下降 ${delta}kg';
  }

  @override
  String get coachWeightDownBody => '进展良好！确保蛋白质摄入充足（每公斤体重 1.6g）。';

  @override
  String get coachDietStartLoggingTitle => '开始记录饮食';

  @override
  String get coachDietStartLoggingBody => '记录饮食是减脂成功的关键，从今天的一餐开始。';

  @override
  String get coachRecoveryAfterStrengthTitle => '力量训练后注意恢复';

  @override
  String get coachRecoveryAfterStrengthBody =>
      '训练后 30 分钟内补充蛋白质，睡眠 7-9 小时促进肌肉合成。';

  @override
  String get coachRecoverySleepTitle => '睡眠是最好的恢复';

  @override
  String get coachRecoverySleepBody => '保持每晚 7-9 小时睡眠，有助于体脂代谢和体力恢复。';

  @override
  String get libraryMasthead => 'LIBRARY';

  @override
  String get librarySearchHint => '搜索动作或器械…';

  @override
  String get libraryAll => '全部';

  @override
  String get challengeMasthead => 'CHALLENGE';

  @override
  String get challengeStarted => '挑战已开始！坚持到月底';

  @override
  String challengeStartFailed(String error) {
    return '设定失败: $error';
  }

  @override
  String get challengeAbandonTitle => '放弃挑战？';

  @override
  String get challengeAbandonBody => '本月进度将清空，下月可重新开始。';

  @override
  String get challengeAbandonConfirm => '确认放弃';

  @override
  String challengeActionFailed(String error) {
    return '操作失败: $error';
  }

  @override
  String get challengeMonthly => 'MONTHLY  ·  CHALLENGE';

  @override
  String get challengeIntro => '设定本月目标，达成后下月订阅享 8 折优惠。';

  @override
  String get challengeLocked => '目标设定后本月不可修改。';

  @override
  String get challengeGoalType => 'GOAL  ·  TYPE';

  @override
  String get challengeComposite => '综合';

  @override
  String get challengeTargetValue => 'TARGET  ·  VALUE';

  @override
  String get challengeTargetWeight => '目标体重 kg';

  @override
  String get challengeTargetBodyFat => '目标体脂率 %';

  @override
  String get challengeTargetWaist => '目标腰围 cm';

  @override
  String get challengeStart => 'START  ·  CHALLENGE';

  @override
  String get challengeDaysRemaining => 'DAYS  ·  REMAINING';

  @override
  String get challengeAchieved => 'GOAL  ·  ACHIEVED';

  @override
  String get challengeDiscount => '下月订阅享 8 折优惠，续费时自动应用。';

  @override
  String get challengeAbandonLink => '放弃本月挑战';

  @override
  String get challengeNoData => '暂无数据';

  @override
  String get challengeColMetric => '指标';

  @override
  String get challengeColCurrent => '当前';

  @override
  String get challengeColTarget => '目标';

  @override
  String get challengeColDelta => '差值';

  @override
  String get labelNickname => '昵称';

  @override
  String get nicknameOptional => '选填';

  @override
  String errorMinAge(int minAge) {
    return '需年满 $minAge 岁才能使用';
  }

  @override
  String get errorProfileIncomplete => '请先完善个人资料';

  @override
  String get errorTermsNotAccepted => '请先同意服务条款和隐私政策';

  @override
  String get meNicknameHelp => '留空则显示默认名称';

  @override
  String get btnSave => '保存';

  @override
  String get meSupplements => 'MY  ·  SUPPLEMENTS';

  @override
  String get meSupplementsSub => '计划每周哪几天吃哪些补剂';

  @override
  String meSupplementsLeft(int count) {
    return '今日还有 $count 种未记录';
  }

  @override
  String get meSupplementsAllDone => '今日已全部记录';

  @override
  String get supplementPlanMasthead => 'MY  SUPPLEMENTS';

  @override
  String get supplementPlanIntro => '添加你常吃的补剂和日子。打开应用时，会显示今天还没记录的补剂。';

  @override
  String get supplementPlanEmpty => '还没有计划';

  @override
  String get supplementPlanAdd => '+ 添加补剂';

  @override
  String get supplementPlanAddTitle => '添加补剂';

  @override
  String get supplementPlanEditTitle => '编辑补剂';

  @override
  String get supplementPlanDays => '哪几天';

  @override
  String get supplementEveryDay => '每天';

  @override
  String get supplementPlanDelete => '删除';

  @override
  String get supplementPlanChooseOne => '请选择或填写一种补剂';

  @override
  String get supplementPlanChooseDay => '请至少选择一天';

  @override
  String get supplementPlanLoadFailed => '加载失败，点按重试';

  @override
  String get errorSupplementPlanDuplicate => '该补剂已在计划中';

  @override
  String errorSupplementPlanLimit(int max) {
    return '最多可计划 $max 种补剂';
  }

  @override
  String get errorSupplementPlanNotFound => '该补剂已不在计划中';

  @override
  String get todaySupplementsTitle => 'TODAY  ·  SUPPLEMENTS';

  @override
  String get supplementTodayPlanned => 'TODAY  ·  PLANNED';

  @override
  String get supplementLogAction => '记录';

  @override
  String get supplementLoggedToday => '今日已记录';

  @override
  String get exerciseBenchPress => '卧推';

  @override
  String get exerciseDumbbellBenchPress => '哑铃卧推';

  @override
  String get exerciseInclineBenchPress => '上斜卧推';

  @override
  String get exerciseDeclineBenchPress => '下斜卧推';

  @override
  String get exerciseDumbbellFly => '哑铃飞鸟';

  @override
  String get exerciseCableFly => '绳索飞鸟';

  @override
  String get exercisePecDeckFly => '蝴蝶机夹胸';

  @override
  String get exerciseMachineChestPress => '坐姿推胸';

  @override
  String get exercisePushUp => '俯卧撑';

  @override
  String get exerciseDiamondPushUp => '钻石俯卧撑';

  @override
  String get exercisePullUp => '引体向上';

  @override
  String get exerciseBarbellRow => '杠铃划船';

  @override
  String get exerciseDumbbellRow => '哑铃划船';

  @override
  String get exerciseTBarRow => 'T杠划船';

  @override
  String get exerciseSeatedMachineRow => '坐姿划船';

  @override
  String get exerciseLatPulldown => '高位下拉';

  @override
  String get exerciseSeatedCableRow => '绳索划船';

  @override
  String get exerciseStraightArmPulldown => '直臂下压';

  @override
  String get exerciseBentOverReverseFly => '俯身飞鸟';

  @override
  String get exerciseDeadlift => '硬拉';

  @override
  String get exerciseSquat => '深蹲';

  @override
  String get exerciseLegPress => '腿举';

  @override
  String get exerciseLegExtension => '腿屈伸';

  @override
  String get exerciseLegCurl => '腿弯举';

  @override
  String get exerciseHipThrust => '臀推';

  @override
  String get exerciseBulgarianSplitSquat => '保加利亚深蹲';

  @override
  String get exerciseDumbbellLunge => '哑铃弓步蹲';

  @override
  String get exerciseSumoSquat => '相扑深蹲';

  @override
  String get exerciseStandingCalfRaise => '站姿提踵';

  @override
  String get exerciseBoxSquat => '箱式深蹲';

  @override
  String get exerciseDumbbellShoulderPress => '哑铃肩推';

  @override
  String get exerciseOverheadPress => '杠铃推举';

  @override
  String get exerciseMachineShoulderPress => '坐姿推举';

  @override
  String get exerciseArnoldPress => '阿诺德推举';

  @override
  String get exerciseLateralRaise => '侧平举';

  @override
  String get exerciseFrontRaise => '前平举';

  @override
  String get exerciseCableLateralRaise => '绳索侧平举';

  @override
  String get exerciseCableFrontRaise => '绳索前平举';

  @override
  String get exerciseRearDeltFly => '俯身反飞鸟';

  @override
  String get exerciseUprightRow => '直立划船';

  @override
  String get exerciseBarbellCurl => '杠铃弯举';

  @override
  String get exerciseDumbbellCurl => '哑铃弯举';

  @override
  String get exerciseHammerCurl => '锤式弯举';

  @override
  String get exercisePreacherCurl => '牧师弯举';

  @override
  String get exerciseReverseCurl => '反握弯举';

  @override
  String get exerciseCableCurl => '绳索弯举';

  @override
  String get exerciseCloseGripBenchPress => '窄距卧推';

  @override
  String get exerciseDips => '双杠臂屈伸';

  @override
  String get exerciseTricepsPushdown => '绳索下压';

  @override
  String get exerciseOverheadDumbbellExtension => '哑铃臂屈伸';

  @override
  String get exerciseSitUp => '仰卧起坐';

  @override
  String get exerciseCrunch => '卷腹';

  @override
  String get exercisePlank => '平板支撑';

  @override
  String get exerciseRussianTwist => '俄罗斯转体';

  @override
  String get exerciseHangingLegRaise => '悬挂举腿';

  @override
  String get exerciseObliqueCrunch => '侧卷腹';

  @override
  String get exerciseDeadBug => '死虫式';

  @override
  String get exerciseSuperman => '超人式';

  @override
  String get exerciseCableCrunch => '绳索卷腹';

  @override
  String get exerciseAbWheelRollout => '腹轮';

  @override
  String get equipmentBarbell => '杠铃';

  @override
  String get equipmentDumbbell => '哑铃';

  @override
  String get equipmentBodyweight => '自重';

  @override
  String get equipmentMachine => '器械';

  @override
  String get equipmentCable => '绳索';

  @override
  String get foodChickenBreast => '鸡胸肉';

  @override
  String get foodLeanBeef => '牛肉（瘦）';

  @override
  String get foodLeanPork => '猪肉（瘦）';

  @override
  String get foodSalmon => '三文鱼';

  @override
  String get foodCannedTuna => '金枪鱼罐头';

  @override
  String get foodShrimp => '虾';

  @override
  String get foodEgg => '鸡蛋';

  @override
  String get foodEggWhite => '鸡蛋白';

  @override
  String get foodSteamedFish => '清蒸鱼';

  @override
  String get foodFriedChickenBreast => '炸鸡胸';

  @override
  String get foodWhiteRice => '白米饭';

  @override
  String get foodOats => '燕麦片';

  @override
  String get foodWholeWheatBread => '全麦面包';

  @override
  String get foodPasta => '意大利面';

  @override
  String get foodSweetPotato => '红薯';

  @override
  String get foodPotato => '土豆';

  @override
  String get foodCorn => '玉米';

  @override
  String get foodSteamedBun => '馒头';

  @override
  String get foodRicePorridge => '米粥';

  @override
  String get foodMeatBun => '包子（肉）';

  @override
  String get foodPorkCabbageDumplings => '饺子（猪肉白菜）';

  @override
  String get foodBroccoli => '西兰花';

  @override
  String get foodSpinach => '菠菜';

  @override
  String get foodCucumber => '黄瓜';

  @override
  String get foodTomato => '西红柿';

  @override
  String get foodCarrot => '胡萝卜';

  @override
  String get foodNapaCabbage => '白菜';

  @override
  String get foodGreenSalad => '生菜沙拉';

  @override
  String get foodTomatoEggStirFry => '番茄炒蛋';

  @override
  String get foodApple => '苹果';

  @override
  String get foodBanana => '香蕉';

  @override
  String get foodBlueberries => '蓝莓';

  @override
  String get foodOrange => '橙子';

  @override
  String get foodStrawberries => '草莓';

  @override
  String get foodWholeMilk => '全脂牛奶';

  @override
  String get foodGreekYogurt => '希腊酸奶';

  @override
  String get foodSoyMilk => '豆浆';

  @override
  String get foodTofu => '豆腐';

  @override
  String get foodEdamame => '毛豆';

  @override
  String get foodChickpeas => '鹰嘴豆';

  @override
  String get foodAlmonds => '杏仁';

  @override
  String get foodPeanuts => '花生';

  @override
  String get foodOliveOil => '橄榄油';

  @override
  String get foodWheyProtein => '乳清蛋白粉';

  @override
  String get foodAmericano => '美式咖啡';

  @override
  String get foodWholeMilkLatte => '全脂拿铁';

  @override
  String get foodDarkChocolate => '黑巧克力(70%)';

  @override
  String get foodEnergyBar => '能量棒';
}
