import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of S
/// returned by `S.of(context)`.
///
/// Applications need to include `S.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: S.localizationsDelegates,
///   supportedLocales: S.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the S.supportedLocales
/// property.
abstract class S {
  S(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static S of(BuildContext context) {
    return Localizations.of<S>(context, S)!;
  }

  static const LocalizationsDelegate<S> delegate = _SDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('zh'),
    Locale('en')
  ];

  /// No description provided for @appName.
  ///
  /// In zh, this message translates to:
  /// **'3D Mirror'**
  String get appName;

  /// No description provided for @authSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'你的身体，你来定义'**
  String get authSubtitle;

  /// No description provided for @tabPhone.
  ///
  /// In zh, this message translates to:
  /// **'手机号'**
  String get tabPhone;

  /// No description provided for @tabEmail.
  ///
  /// In zh, this message translates to:
  /// **'邮箱'**
  String get tabEmail;

  /// No description provided for @sendCode.
  ///
  /// In zh, this message translates to:
  /// **'发送验证码'**
  String get sendCode;

  /// No description provided for @resendCode.
  ///
  /// In zh, this message translates to:
  /// **'重新发送'**
  String get resendCode;

  /// No description provided for @resendIn.
  ///
  /// In zh, this message translates to:
  /// **'{sec}S  ·  重发'**
  String resendIn(int sec);

  /// No description provided for @codePlaceholder.
  ///
  /// In zh, this message translates to:
  /// **'6位验证码'**
  String get codePlaceholder;

  /// No description provided for @verifyLogin.
  ///
  /// In zh, this message translates to:
  /// **'验证并登录'**
  String get verifyLogin;

  /// No description provided for @orDivider.
  ///
  /// In zh, this message translates to:
  /// **'OR'**
  String get orDivider;

  /// No description provided for @appleLogin.
  ///
  /// In zh, this message translates to:
  /// **'使用 Apple 登录'**
  String get appleLogin;

  /// No description provided for @privacyNote.
  ///
  /// In zh, this message translates to:
  /// **'登录即表示同意'**
  String get privacyNote;

  /// No description provided for @privacyLink.
  ///
  /// In zh, this message translates to:
  /// **'隐私政策'**
  String get privacyLink;

  /// No description provided for @and.
  ///
  /// In zh, this message translates to:
  /// **'和'**
  String get and;

  /// No description provided for @termsLink.
  ///
  /// In zh, this message translates to:
  /// **'用户协议'**
  String get termsLink;

  /// No description provided for @errorInvalidCode.
  ///
  /// In zh, this message translates to:
  /// **'验证码错误或已过期'**
  String get errorInvalidCode;

  /// No description provided for @errorSendFailed.
  ///
  /// In zh, this message translates to:
  /// **'发送失败，请稍后重试'**
  String get errorSendFailed;

  /// No description provided for @errorNetwork.
  ///
  /// In zh, this message translates to:
  /// **'网络错误，请检查连接'**
  String get errorNetwork;

  /// No description provided for @onboardingStep1Eyebrow.
  ///
  /// In zh, this message translates to:
  /// **'ABOUT YOU'**
  String get onboardingStep1Eyebrow;

  /// No description provided for @onboardingStep1Title.
  ///
  /// In zh, this message translates to:
  /// **'告诉我\n你的'**
  String get onboardingStep1Title;

  /// No description provided for @onboardingStep1Italic.
  ///
  /// In zh, this message translates to:
  /// **'基本信息'**
  String get onboardingStep1Italic;

  /// No description provided for @onboardingStep2Eyebrow.
  ///
  /// In zh, this message translates to:
  /// **'YOUR GOAL'**
  String get onboardingStep2Eyebrow;

  /// No description provided for @onboardingStep2Title.
  ///
  /// In zh, this message translates to:
  /// **'你的\n'**
  String get onboardingStep2Title;

  /// No description provided for @onboardingStep2Italic.
  ///
  /// In zh, this message translates to:
  /// **'目标'**
  String get onboardingStep2Italic;

  /// No description provided for @genderMale.
  ///
  /// In zh, this message translates to:
  /// **'男'**
  String get genderMale;

  /// No description provided for @genderFemale.
  ///
  /// In zh, this message translates to:
  /// **'女'**
  String get genderFemale;

  /// No description provided for @labelAge.
  ///
  /// In zh, this message translates to:
  /// **'年龄'**
  String get labelAge;

  /// No description provided for @labelHeight.
  ///
  /// In zh, this message translates to:
  /// **'身高'**
  String get labelHeight;

  /// No description provided for @goalLoseFat.
  ///
  /// In zh, this message translates to:
  /// **'减脂'**
  String get goalLoseFat;

  /// No description provided for @goalLoseFatSub.
  ///
  /// In zh, this message translates to:
  /// **'Fat Loss — 减少体脂，提升体型'**
  String get goalLoseFatSub;

  /// No description provided for @goalBuildMuscle.
  ///
  /// In zh, this message translates to:
  /// **'增肌'**
  String get goalBuildMuscle;

  /// No description provided for @goalBuildMuscleSub.
  ///
  /// In zh, this message translates to:
  /// **'Muscle — 增加肌肉量，提升力量'**
  String get goalBuildMuscleSub;

  /// No description provided for @goalRecomp.
  ///
  /// In zh, this message translates to:
  /// **'塑形'**
  String get goalRecomp;

  /// No description provided for @goalRecompSub.
  ///
  /// In zh, this message translates to:
  /// **'Recomposition — 减脂增肌同步'**
  String get goalRecompSub;

  /// No description provided for @goalHealth.
  ///
  /// In zh, this message translates to:
  /// **'健康'**
  String get goalHealth;

  /// No description provided for @goalHealthSub.
  ///
  /// In zh, this message translates to:
  /// **'Wellness — 保持健康，改善体能'**
  String get goalHealthSub;

  /// No description provided for @btnNext.
  ///
  /// In zh, this message translates to:
  /// **'下一步'**
  String get btnNext;

  /// No description provided for @btnBack.
  ///
  /// In zh, this message translates to:
  /// **'返回'**
  String get btnBack;

  /// No description provided for @btnStart.
  ///
  /// In zh, this message translates to:
  /// **'开始使用'**
  String get btnStart;

  /// No description provided for @inputEyebrow.
  ///
  /// In zh, this message translates to:
  /// **'今日记录'**
  String get inputEyebrow;

  /// No description provided for @inputTitle.
  ///
  /// In zh, this message translates to:
  /// **'告诉我\n你的'**
  String get inputTitle;

  /// No description provided for @inputItalic.
  ///
  /// In zh, this message translates to:
  /// **'身体'**
  String get inputItalic;

  /// No description provided for @inputSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'数据越多，镜像越准'**
  String get inputSubtitle;

  /// No description provided for @labelWeight.
  ///
  /// In zh, this message translates to:
  /// **'体重'**
  String get labelWeight;

  /// No description provided for @labelBodyFat.
  ///
  /// In zh, this message translates to:
  /// **'体脂率'**
  String get labelBodyFat;

  /// No description provided for @labelWaist.
  ///
  /// In zh, this message translates to:
  /// **'腰围'**
  String get labelWaist;

  /// No description provided for @labelWorkout.
  ///
  /// In zh, this message translates to:
  /// **'今日运动'**
  String get labelWorkout;

  /// No description provided for @labelDuration.
  ///
  /// In zh, this message translates to:
  /// **'时长'**
  String get labelDuration;

  /// No description provided for @labelIntensity.
  ///
  /// In zh, this message translates to:
  /// **'强度'**
  String get labelIntensity;

  /// No description provided for @intensityLow.
  ///
  /// In zh, this message translates to:
  /// **'轻'**
  String get intensityLow;

  /// No description provided for @intensityMed.
  ///
  /// In zh, this message translates to:
  /// **'中'**
  String get intensityMed;

  /// No description provided for @intensityHigh.
  ///
  /// In zh, this message translates to:
  /// **'强'**
  String get intensityHigh;

  /// No description provided for @workoutStrength.
  ///
  /// In zh, this message translates to:
  /// **'力量'**
  String get workoutStrength;

  /// No description provided for @workoutCardio.
  ///
  /// In zh, this message translates to:
  /// **'有氧'**
  String get workoutCardio;

  /// No description provided for @workoutHiit.
  ///
  /// In zh, this message translates to:
  /// **'HIIT'**
  String get workoutHiit;

  /// No description provided for @workoutWalk.
  ///
  /// In zh, this message translates to:
  /// **'步行'**
  String get workoutWalk;

  /// No description provided for @workoutYoga.
  ///
  /// In zh, this message translates to:
  /// **'瑜伽'**
  String get workoutYoga;

  /// No description provided for @workoutRest.
  ///
  /// In zh, this message translates to:
  /// **'休息日'**
  String get workoutRest;

  /// No description provided for @workoutSwim.
  ///
  /// In zh, this message translates to:
  /// **'游泳'**
  String get workoutSwim;

  /// No description provided for @workoutCycling.
  ///
  /// In zh, this message translates to:
  /// **'骑行'**
  String get workoutCycling;

  /// No description provided for @ctaGenerate.
  ///
  /// In zh, this message translates to:
  /// **'生成角色'**
  String get ctaGenerate;

  /// No description provided for @unitKg.
  ///
  /// In zh, this message translates to:
  /// **'kg'**
  String get unitKg;

  /// No description provided for @unitPct.
  ///
  /// In zh, this message translates to:
  /// **'%'**
  String get unitPct;

  /// No description provided for @unitCm.
  ///
  /// In zh, this message translates to:
  /// **'cm'**
  String get unitCm;

  /// No description provided for @unitMin.
  ///
  /// In zh, this message translates to:
  /// **'min'**
  String get unitMin;

  /// No description provided for @confirmBtn.
  ///
  /// In zh, this message translates to:
  /// **'确认'**
  String get confirmBtn;

  /// No description provided for @cancelBtn.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get cancelBtn;

  /// No description provided for @resultBack.
  ///
  /// In zh, this message translates to:
  /// **'返回'**
  String get resultBack;

  /// No description provided for @resultItalic.
  ///
  /// In zh, this message translates to:
  /// **'身体镜像'**
  String get resultItalic;

  /// No description provided for @resultSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'基于今日数据生成'**
  String get resultSubtitle;

  /// No description provided for @metricWeight.
  ///
  /// In zh, this message translates to:
  /// **'体重'**
  String get metricWeight;

  /// No description provided for @metricBodyFat.
  ///
  /// In zh, this message translates to:
  /// **'体脂率'**
  String get metricBodyFat;

  /// No description provided for @metricLeanMass.
  ///
  /// In zh, this message translates to:
  /// **'瘦体重'**
  String get metricLeanMass;

  /// No description provided for @compareTitle.
  ///
  /// In zh, this message translates to:
  /// **'COMPARE'**
  String get compareTitle;

  /// No description provided for @compareNow.
  ///
  /// In zh, this message translates to:
  /// **'现在'**
  String get compareNow;

  /// No description provided for @rotateHint.
  ///
  /// In zh, this message translates to:
  /// **'拖动旋转'**
  String get rotateHint;

  /// No description provided for @saveShare.
  ///
  /// In zh, this message translates to:
  /// **'保存 · 分享'**
  String get saveShare;

  /// No description provided for @historyEyebrow.
  ///
  /// In zh, this message translates to:
  /// **'TRANSFORMATION'**
  String get historyEyebrow;

  /// No description provided for @historyTitle.
  ///
  /// In zh, this message translates to:
  /// **'每一次\n'**
  String get historyTitle;

  /// No description provided for @historyItalic.
  ///
  /// In zh, this message translates to:
  /// **'记录'**
  String get historyItalic;

  /// No description provided for @historyEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有记录'**
  String get historyEmpty;

  /// No description provided for @historyEmptySub.
  ///
  /// In zh, this message translates to:
  /// **'完成第一次输入开始追踪'**
  String get historyEmptySub;

  /// No description provided for @historyStart.
  ///
  /// In zh, this message translates to:
  /// **'开始记录'**
  String get historyStart;

  /// No description provided for @historyReplay.
  ///
  /// In zh, this message translates to:
  /// **'点击复现 3D 形体'**
  String get historyReplay;

  /// No description provided for @vsLastWeek.
  ///
  /// In zh, this message translates to:
  /// **'vs 上周'**
  String get vsLastWeek;

  /// No description provided for @navHistory.
  ///
  /// In zh, this message translates to:
  /// **'历史'**
  String get navHistory;

  /// No description provided for @navInput.
  ///
  /// In zh, this message translates to:
  /// **'记录'**
  String get navInput;

  /// No description provided for @loadFailed.
  ///
  /// In zh, this message translates to:
  /// **'加载失败'**
  String get loadFailed;

  /// No description provided for @retry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get retry;

  /// No description provided for @saveFailed.
  ///
  /// In zh, this message translates to:
  /// **'保存失败'**
  String get saveFailed;

  /// No description provided for @meTitle.
  ///
  /// In zh, this message translates to:
  /// **'ME'**
  String get meTitle;

  /// No description provided for @meUserName.
  ///
  /// In zh, this message translates to:
  /// **'3D Mirror 用户'**
  String get meUserName;

  /// No description provided for @meChallenge.
  ///
  /// In zh, this message translates to:
  /// **'CHALLENGE  ·  MODE'**
  String get meChallenge;

  /// No description provided for @meChallengeSub.
  ///
  /// In zh, this message translates to:
  /// **'月目标 · 达成享 8 折'**
  String get meChallengeSub;

  /// No description provided for @meSubscription.
  ///
  /// In zh, this message translates to:
  /// **'SUBSCRIPTION'**
  String get meSubscription;

  /// No description provided for @meSubscriptionSub.
  ///
  /// In zh, this message translates to:
  /// **'管理订阅'**
  String get meSubscriptionSub;

  /// No description provided for @meProfile.
  ///
  /// In zh, this message translates to:
  /// **'PROFILE'**
  String get meProfile;

  /// No description provided for @meProfileValue.
  ///
  /// In zh, this message translates to:
  /// **'{gender} · {height} cm'**
  String meProfileValue(String gender, String height);

  /// No description provided for @meProfileSheetTitle.
  ///
  /// In zh, this message translates to:
  /// **'性别和身高'**
  String get meProfileSheetTitle;

  /// No description provided for @meLanguage.
  ///
  /// In zh, this message translates to:
  /// **'LANGUAGE'**
  String get meLanguage;

  /// No description provided for @meSignOut.
  ///
  /// In zh, this message translates to:
  /// **'SIGN  ·  OUT'**
  String get meSignOut;

  /// No description provided for @comingSoon.
  ///
  /// In zh, this message translates to:
  /// **'SOON'**
  String get comingSoon;

  /// No description provided for @languageSheetTitle.
  ///
  /// In zh, this message translates to:
  /// **'语言'**
  String get languageSheetTitle;

  /// No description provided for @languageSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get languageSystem;

  /// No description provided for @languageSystemCurrent.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统 · {language}'**
  String languageSystemCurrent(String language);

  /// No description provided for @languageZh.
  ///
  /// In zh, this message translates to:
  /// **'简体中文'**
  String get languageZh;

  /// No description provided for @languageEn.
  ///
  /// In zh, this message translates to:
  /// **'English'**
  String get languageEn;

  /// No description provided for @brandMasthead.
  ///
  /// In zh, this message translates to:
  /// **'3D MIRROR'**
  String get brandMasthead;

  /// No description provided for @authTitleLead.
  ///
  /// In zh, this message translates to:
  /// **'开始\n'**
  String get authTitleLead;

  /// No description provided for @authTitleEmphasis.
  ///
  /// In zh, this message translates to:
  /// **'蜕变'**
  String get authTitleEmphasis;

  /// No description provided for @authContinueWith.
  ///
  /// In zh, this message translates to:
  /// **'CONTINUE WITH'**
  String get authContinueWith;

  /// No description provided for @phonePlaceholder.
  ///
  /// In zh, this message translates to:
  /// **'手机号'**
  String get phonePlaceholder;

  /// No description provided for @countrySearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索国家/地区或区号'**
  String get countrySearchHint;

  /// No description provided for @countryNoMatch.
  ///
  /// In zh, this message translates to:
  /// **'没有找到匹配的国家/地区'**
  String get countryNoMatch;

  /// No description provided for @errorPhoneEmpty.
  ///
  /// In zh, this message translates to:
  /// **'请输入手机号'**
  String get errorPhoneEmpty;

  /// No description provided for @errorPhoneNeedsCountryCode.
  ///
  /// In zh, this message translates to:
  /// **'请选择国家/地区代码，例如 +86'**
  String get errorPhoneNeedsCountryCode;

  /// No description provided for @errorPhoneInvalid.
  ///
  /// In zh, this message translates to:
  /// **'该国家/地区的手机号格式不正确'**
  String get errorPhoneInvalid;

  /// No description provided for @errorPhoneNotMobile.
  ///
  /// In zh, this message translates to:
  /// **'仅支持手机号，不支持座机、免费电话等号码'**
  String get errorPhoneNotMobile;

  /// No description provided for @errorEmailEmpty.
  ///
  /// In zh, this message translates to:
  /// **'请输入邮箱'**
  String get errorEmailEmpty;

  /// No description provided for @errorEmailInvalid.
  ///
  /// In zh, this message translates to:
  /// **'邮箱格式不正确'**
  String get errorEmailInvalid;

  /// No description provided for @errorRateLimited.
  ///
  /// In zh, this message translates to:
  /// **'请求过于频繁，请稍后再试'**
  String get errorRateLimited;

  /// No description provided for @errorCodeAttemptsExceeded.
  ///
  /// In zh, this message translates to:
  /// **'验证码错误次数过多，请重新获取'**
  String get errorCodeAttemptsExceeded;

  /// No description provided for @errorAppleSignIn.
  ///
  /// In zh, this message translates to:
  /// **'Apple 登录失败，请重试'**
  String get errorAppleSignIn;

  /// No description provided for @errorNetworkStatus.
  ///
  /// In zh, this message translates to:
  /// **'网络错误 ({status})'**
  String errorNetworkStatus(int status);

  /// No description provided for @sessionExpired.
  ///
  /// In zh, this message translates to:
  /// **'登录已过期，请重新登录'**
  String get sessionExpired;

  /// No description provided for @fabWorkout.
  ///
  /// In zh, this message translates to:
  /// **'运动'**
  String get fabWorkout;

  /// No description provided for @fabDiet.
  ///
  /// In zh, this message translates to:
  /// **'饮食'**
  String get fabDiet;

  /// No description provided for @fabSleep.
  ///
  /// In zh, this message translates to:
  /// **'睡眠'**
  String get fabSleep;

  /// No description provided for @fabHealth.
  ///
  /// In zh, this message translates to:
  /// **'健康'**
  String get fabHealth;

  /// No description provided for @fabSupplement.
  ///
  /// In zh, this message translates to:
  /// **'补剂'**
  String get fabSupplement;

  /// No description provided for @sheetSave.
  ///
  /// In zh, this message translates to:
  /// **'SAVE  ·  RECORD'**
  String get sheetSave;

  /// No description provided for @saveFailedDetail.
  ///
  /// In zh, this message translates to:
  /// **'保存失败：{error}'**
  String saveFailedDetail(String error);

  /// No description provided for @logOptional.
  ///
  /// In zh, this message translates to:
  /// **'选填'**
  String get logOptional;

  /// No description provided for @logIntensityTitle.
  ///
  /// In zh, this message translates to:
  /// **'INTENSITY'**
  String get logIntensityTitle;

  /// No description provided for @editBtn.
  ///
  /// In zh, this message translates to:
  /// **'修改'**
  String get editBtn;

  /// No description provided for @workoutSheetTitle.
  ///
  /// In zh, this message translates to:
  /// **'TYPE  ·  LOG'**
  String get workoutSheetTitle;

  /// No description provided for @workoutTypeSelect.
  ///
  /// In zh, this message translates to:
  /// **'TYPE  ·  SELECT'**
  String get workoutTypeSelect;

  /// No description provided for @workoutCardioTypeTitle.
  ///
  /// In zh, this message translates to:
  /// **'CARDIO  ·  TYPE'**
  String get workoutCardioTypeTitle;

  /// No description provided for @workoutPilatesTypeTitle.
  ///
  /// In zh, this message translates to:
  /// **'PILATES  ·  TYPE'**
  String get workoutPilatesTypeTitle;

  /// No description provided for @workoutSportTypeTitle.
  ///
  /// In zh, this message translates to:
  /// **'SPORT  ·  TYPE'**
  String get workoutSportTypeTitle;

  /// No description provided for @workoutOtherNameTitle.
  ///
  /// In zh, this message translates to:
  /// **'OTHER  ·  NAME'**
  String get workoutOtherNameTitle;

  /// No description provided for @workoutMuscleGroupTitle.
  ///
  /// In zh, this message translates to:
  /// **'MUSCLE  ·  GROUP'**
  String get workoutMuscleGroupTitle;

  /// No description provided for @workoutDurationIntensityTitle.
  ///
  /// In zh, this message translates to:
  /// **'DURATION  ·  INTENSITY'**
  String get workoutDurationIntensityTitle;

  /// No description provided for @workoutSetsTitle.
  ///
  /// In zh, this message translates to:
  /// **'SETS  ·  LOG'**
  String get workoutSetsTitle;

  /// No description provided for @workoutCalorieTitle.
  ///
  /// In zh, this message translates to:
  /// **'CALORIE  ·  EST'**
  String get workoutCalorieTitle;

  /// No description provided for @workoutErrorMuscleGroup.
  ///
  /// In zh, this message translates to:
  /// **'请选择训练部位'**
  String get workoutErrorMuscleGroup;

  /// No description provided for @workoutErrorNoSets.
  ///
  /// In zh, this message translates to:
  /// **'请至少添加一组'**
  String get workoutErrorNoSets;

  /// No description provided for @workoutErrorMinDuration.
  ///
  /// In zh, this message translates to:
  /// **'时长至少 5 分钟'**
  String get workoutErrorMinDuration;

  /// No description provided for @workoutSaved.
  ///
  /// In zh, this message translates to:
  /// **'运动已记录'**
  String get workoutSaved;

  /// No description provided for @workoutOtherNameField.
  ///
  /// In zh, this message translates to:
  /// **'运动名称'**
  String get workoutOtherNameField;

  /// No description provided for @workoutSwitchSuggestion.
  ///
  /// In zh, this message translates to:
  /// **'改为 {type} · {subType}？'**
  String workoutSwitchSuggestion(String type, String subType);

  /// No description provided for @workoutExerciseSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜索动作'**
  String get workoutExerciseSearch;

  /// No description provided for @unitMinutes.
  ///
  /// In zh, this message translates to:
  /// **'分钟'**
  String get unitMinutes;

  /// No description provided for @workoutWithWeight.
  ///
  /// In zh, this message translates to:
  /// **'附加负重'**
  String get workoutWithWeight;

  /// No description provided for @workoutWeightField.
  ///
  /// In zh, this message translates to:
  /// **'负重 kg'**
  String get workoutWeightField;

  /// No description provided for @workoutAddSet.
  ///
  /// In zh, this message translates to:
  /// **'+ 添加一组'**
  String get workoutAddSet;

  /// No description provided for @workoutReps.
  ///
  /// In zh, this message translates to:
  /// **'次数'**
  String get workoutReps;

  /// No description provided for @workoutEstimatedBurn.
  ///
  /// In zh, this message translates to:
  /// **'估算消耗'**
  String get workoutEstimatedBurn;

  /// No description provided for @workoutIntensityLow.
  ///
  /// In zh, this message translates to:
  /// **'低'**
  String get workoutIntensityLow;

  /// No description provided for @workoutIntensityMedium.
  ///
  /// In zh, this message translates to:
  /// **'中'**
  String get workoutIntensityMedium;

  /// No description provided for @workoutIntensityHigh.
  ///
  /// In zh, this message translates to:
  /// **'高'**
  String get workoutIntensityHigh;

  /// No description provided for @workoutTypeCardio.
  ///
  /// In zh, this message translates to:
  /// **'有氧'**
  String get workoutTypeCardio;

  /// No description provided for @workoutTypeStrength.
  ///
  /// In zh, this message translates to:
  /// **'无氧'**
  String get workoutTypeStrength;

  /// No description provided for @workoutTypePilates.
  ///
  /// In zh, this message translates to:
  /// **'普拉提'**
  String get workoutTypePilates;

  /// No description provided for @workoutTypeBall.
  ///
  /// In zh, this message translates to:
  /// **'球类'**
  String get workoutTypeBall;

  /// No description provided for @workoutTypeOther.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get workoutTypeOther;

  /// No description provided for @subTypeRunning.
  ///
  /// In zh, this message translates to:
  /// **'跑步'**
  String get subTypeRunning;

  /// No description provided for @subTypeJumpRope.
  ///
  /// In zh, this message translates to:
  /// **'跳绳'**
  String get subTypeJumpRope;

  /// No description provided for @subTypeAerobics.
  ///
  /// In zh, this message translates to:
  /// **'跳操'**
  String get subTypeAerobics;

  /// No description provided for @subTypeHiit.
  ///
  /// In zh, this message translates to:
  /// **'HIIT'**
  String get subTypeHiit;

  /// No description provided for @subTypeSwimming.
  ///
  /// In zh, this message translates to:
  /// **'游泳'**
  String get subTypeSwimming;

  /// No description provided for @subTypeHiking.
  ///
  /// In zh, this message translates to:
  /// **'爬山'**
  String get subTypeHiking;

  /// No description provided for @subTypeCycling.
  ///
  /// In zh, this message translates to:
  /// **'骑行'**
  String get subTypeCycling;

  /// No description provided for @subTypeOther.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get subTypeOther;

  /// No description provided for @subTypeMatPilates.
  ///
  /// In zh, this message translates to:
  /// **'垫上普拉提'**
  String get subTypeMatPilates;

  /// No description provided for @subTypeReformerPilates.
  ///
  /// In zh, this message translates to:
  /// **'器械普拉提'**
  String get subTypeReformerPilates;

  /// No description provided for @subTypeBasketball.
  ///
  /// In zh, this message translates to:
  /// **'篮球'**
  String get subTypeBasketball;

  /// No description provided for @subTypeBadminton.
  ///
  /// In zh, this message translates to:
  /// **'羽毛球'**
  String get subTypeBadminton;

  /// No description provided for @subTypeTennis.
  ///
  /// In zh, this message translates to:
  /// **'网球'**
  String get subTypeTennis;

  /// No description provided for @subTypeTableTennis.
  ///
  /// In zh, this message translates to:
  /// **'乒乓球'**
  String get subTypeTableTennis;

  /// No description provided for @subTypeFootball.
  ///
  /// In zh, this message translates to:
  /// **'足球'**
  String get subTypeFootball;

  /// No description provided for @muscleChest.
  ///
  /// In zh, this message translates to:
  /// **'胸'**
  String get muscleChest;

  /// No description provided for @muscleBack.
  ///
  /// In zh, this message translates to:
  /// **'背'**
  String get muscleBack;

  /// No description provided for @muscleLegs.
  ///
  /// In zh, this message translates to:
  /// **'腿'**
  String get muscleLegs;

  /// No description provided for @muscleShoulders.
  ///
  /// In zh, this message translates to:
  /// **'肩'**
  String get muscleShoulders;

  /// No description provided for @muscleArms.
  ///
  /// In zh, this message translates to:
  /// **'手臂'**
  String get muscleArms;

  /// No description provided for @muscleCore.
  ///
  /// In zh, this message translates to:
  /// **'核心'**
  String get muscleCore;

  /// No description provided for @dietSheetTitle.
  ///
  /// In zh, this message translates to:
  /// **'MEAL  ·  LOG'**
  String get dietSheetTitle;

  /// No description provided for @dietMealTypeTitle.
  ///
  /// In zh, this message translates to:
  /// **'MEAL  ·  TYPE'**
  String get dietMealTypeTitle;

  /// No description provided for @dietEntryMethodTitle.
  ///
  /// In zh, this message translates to:
  /// **'ENTRY  ·  METHOD'**
  String get dietEntryMethodTitle;

  /// No description provided for @mealBreakfast.
  ///
  /// In zh, this message translates to:
  /// **'早餐'**
  String get mealBreakfast;

  /// No description provided for @mealLunch.
  ///
  /// In zh, this message translates to:
  /// **'午餐'**
  String get mealLunch;

  /// No description provided for @mealDinner.
  ///
  /// In zh, this message translates to:
  /// **'晚餐'**
  String get mealDinner;

  /// No description provided for @mealSnack.
  ///
  /// In zh, this message translates to:
  /// **'加餐'**
  String get mealSnack;

  /// No description provided for @dietMethodSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜索'**
  String get dietMethodSearch;

  /// No description provided for @dietMethodManual.
  ///
  /// In zh, this message translates to:
  /// **'手动'**
  String get dietMethodManual;

  /// No description provided for @dietSearchFood.
  ///
  /// In zh, this message translates to:
  /// **'搜索食物'**
  String get dietSearchFood;

  /// No description provided for @dietSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'鸡胸肉、燕麦…'**
  String get dietSearchHint;

  /// No description provided for @dietFoodName.
  ///
  /// In zh, this message translates to:
  /// **'食物名称'**
  String get dietFoodName;

  /// No description provided for @dietGrams.
  ///
  /// In zh, this message translates to:
  /// **'克重'**
  String get dietGrams;

  /// No description provided for @dietCalories.
  ///
  /// In zh, this message translates to:
  /// **'卡路里 *'**
  String get dietCalories;

  /// No description provided for @dietProtein.
  ///
  /// In zh, this message translates to:
  /// **'蛋白质 g（选填）'**
  String get dietProtein;

  /// No description provided for @dietErrorName.
  ///
  /// In zh, this message translates to:
  /// **'请输入食物名称'**
  String get dietErrorName;

  /// No description provided for @dietErrorCalories.
  ///
  /// In zh, this message translates to:
  /// **'请输入卡路里'**
  String get dietErrorCalories;

  /// No description provided for @dietSaved.
  ///
  /// In zh, this message translates to:
  /// **'饮食已记录'**
  String get dietSaved;

  /// No description provided for @healthSheetTitle.
  ///
  /// In zh, this message translates to:
  /// **'HEALTH  ·  LOG'**
  String get healthSheetTitle;

  /// No description provided for @healthMeasureTitle.
  ///
  /// In zh, this message translates to:
  /// **'BODY  ·  MEASURE'**
  String get healthMeasureTitle;

  /// No description provided for @healthPeriodTitle.
  ///
  /// In zh, this message translates to:
  /// **'PERIOD  ·  LOG'**
  String get healthPeriodTitle;

  /// No description provided for @healthSymptomsTitle.
  ///
  /// In zh, this message translates to:
  /// **'SYMPTOMS'**
  String get healthSymptomsTitle;

  /// No description provided for @measureWeightKg.
  ///
  /// In zh, this message translates to:
  /// **'体重 kg'**
  String get measureWeightKg;

  /// No description provided for @measureWaistCm.
  ///
  /// In zh, this message translates to:
  /// **'腰围 cm'**
  String get measureWaistCm;

  /// No description provided for @measureHipCm.
  ///
  /// In zh, this message translates to:
  /// **'臀围 cm'**
  String get measureHipCm;

  /// No description provided for @measureChestCm.
  ///
  /// In zh, this message translates to:
  /// **'胸围 cm'**
  String get measureChestCm;

  /// No description provided for @measureThighCm.
  ///
  /// In zh, this message translates to:
  /// **'大腿围 cm'**
  String get measureThighCm;

  /// No description provided for @periodStart.
  ///
  /// In zh, this message translates to:
  /// **'经期开始'**
  String get periodStart;

  /// No description provided for @periodOngoing.
  ///
  /// In zh, this message translates to:
  /// **'进行中'**
  String get periodOngoing;

  /// No description provided for @periodEnd.
  ///
  /// In zh, this message translates to:
  /// **'经期结束'**
  String get periodEnd;

  /// No description provided for @periodIntensityLight.
  ///
  /// In zh, this message translates to:
  /// **'轻'**
  String get periodIntensityLight;

  /// No description provided for @periodIntensityModerate.
  ///
  /// In zh, this message translates to:
  /// **'中'**
  String get periodIntensityModerate;

  /// No description provided for @periodIntensityHeavy.
  ///
  /// In zh, this message translates to:
  /// **'重'**
  String get periodIntensityHeavy;

  /// No description provided for @symptomCramps.
  ///
  /// In zh, this message translates to:
  /// **'痛经'**
  String get symptomCramps;

  /// No description provided for @symptomMoodSwings.
  ///
  /// In zh, this message translates to:
  /// **'情绪波动'**
  String get symptomMoodSwings;

  /// No description provided for @symptomSwelling.
  ///
  /// In zh, this message translates to:
  /// **'水肿'**
  String get symptomSwelling;

  /// No description provided for @symptomAcne.
  ///
  /// In zh, this message translates to:
  /// **'长痘'**
  String get symptomAcne;

  /// No description provided for @symptomFatigue.
  ///
  /// In zh, this message translates to:
  /// **'疲劳'**
  String get symptomFatigue;

  /// No description provided for @symptomBackPain.
  ///
  /// In zh, this message translates to:
  /// **'腰酸'**
  String get symptomBackPain;

  /// No description provided for @healthErrorEmpty.
  ///
  /// In zh, this message translates to:
  /// **'请至少填写一项数据'**
  String get healthErrorEmpty;

  /// No description provided for @healthSaved.
  ///
  /// In zh, this message translates to:
  /// **'健康数据已记录'**
  String get healthSaved;

  /// No description provided for @sleepSheetTitle.
  ///
  /// In zh, this message translates to:
  /// **'SLEEP  ·  LOG'**
  String get sleepSheetTitle;

  /// No description provided for @sleepTimeTitle.
  ///
  /// In zh, this message translates to:
  /// **'SLEEP  ·  TIME'**
  String get sleepTimeTitle;

  /// No description provided for @sleepDurationTitle.
  ///
  /// In zh, this message translates to:
  /// **'DURATION  ·  CALC'**
  String get sleepDurationTitle;

  /// No description provided for @sleepQualityTitle.
  ///
  /// In zh, this message translates to:
  /// **'SLEEP  ·  QUALITY'**
  String get sleepQualityTitle;

  /// No description provided for @sleepBedtime.
  ///
  /// In zh, this message translates to:
  /// **'入睡'**
  String get sleepBedtime;

  /// No description provided for @sleepWake.
  ///
  /// In zh, this message translates to:
  /// **'起床'**
  String get sleepWake;

  /// No description provided for @sleepDuration.
  ///
  /// In zh, this message translates to:
  /// **'睡眠时长'**
  String get sleepDuration;

  /// No description provided for @sleepShortConfirm.
  ///
  /// In zh, this message translates to:
  /// **'睡眠时间不足 1 小时，是否确认保存？'**
  String get sleepShortConfirm;

  /// No description provided for @sleepSaved.
  ///
  /// In zh, this message translates to:
  /// **'睡眠已记录'**
  String get sleepSaved;

  /// No description provided for @supplementSheetTitle.
  ///
  /// In zh, this message translates to:
  /// **'SUPPLEMENT  ·  LOG'**
  String get supplementSheetTitle;

  /// No description provided for @supplementSelectTitle.
  ///
  /// In zh, this message translates to:
  /// **'SUPPLEMENT  ·  SELECT'**
  String get supplementSelectTitle;

  /// No description provided for @supplementCustomTitle.
  ///
  /// In zh, this message translates to:
  /// **'CUSTOM  ·  ADD'**
  String get supplementCustomTitle;

  /// No description provided for @supplementNameField.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get supplementNameField;

  /// No description provided for @supplementNameHint.
  ///
  /// In zh, this message translates to:
  /// **'如：谷氨酰胺'**
  String get supplementNameHint;

  /// No description provided for @supplementDosageField.
  ///
  /// In zh, this message translates to:
  /// **'剂量'**
  String get supplementDosageField;

  /// No description provided for @supplementDosageHint.
  ///
  /// In zh, this message translates to:
  /// **'30g、2粒'**
  String get supplementDosageHint;

  /// No description provided for @supplementErrorEmpty.
  ///
  /// In zh, this message translates to:
  /// **'请至少选择或填写一种补剂'**
  String get supplementErrorEmpty;

  /// No description provided for @supplementSaved.
  ///
  /// In zh, this message translates to:
  /// **'补剂已记录'**
  String get supplementSaved;

  /// No description provided for @supplementProteinPowder.
  ///
  /// In zh, this message translates to:
  /// **'蛋白粉'**
  String get supplementProteinPowder;

  /// No description provided for @supplementCreatine.
  ///
  /// In zh, this message translates to:
  /// **'肌酸'**
  String get supplementCreatine;

  /// No description provided for @supplementVitaminD.
  ///
  /// In zh, this message translates to:
  /// **'维生素D'**
  String get supplementVitaminD;

  /// No description provided for @supplementCollagen.
  ///
  /// In zh, this message translates to:
  /// **'胶原蛋白'**
  String get supplementCollagen;

  /// No description provided for @supplementFishOil.
  ///
  /// In zh, this message translates to:
  /// **'鱼油'**
  String get supplementFishOil;

  /// No description provided for @supplementVitaminC.
  ///
  /// In zh, this message translates to:
  /// **'维生素C'**
  String get supplementVitaminC;

  /// No description provided for @supplementIron.
  ///
  /// In zh, this message translates to:
  /// **'铁'**
  String get supplementIron;

  /// No description provided for @supplementFolicAcid.
  ///
  /// In zh, this message translates to:
  /// **'叶酸'**
  String get supplementFolicAcid;

  /// No description provided for @supplementMagnesium.
  ///
  /// In zh, this message translates to:
  /// **'镁'**
  String get supplementMagnesium;

  /// No description provided for @supplementZinc.
  ///
  /// In zh, this message translates to:
  /// **'锌'**
  String get supplementZinc;

  /// No description provided for @onboardingConsentEyebrow.
  ///
  /// In zh, this message translates to:
  /// **'LEGAL & PRIVACY'**
  String get onboardingConsentEyebrow;

  /// No description provided for @onboardingConsentTitle.
  ///
  /// In zh, this message translates to:
  /// **'条款与\n'**
  String get onboardingConsentTitle;

  /// No description provided for @onboardingConsentItalic.
  ///
  /// In zh, this message translates to:
  /// **'隐私协议'**
  String get onboardingConsentItalic;

  /// No description provided for @onboardingConsentIntro.
  ///
  /// In zh, this message translates to:
  /// **'在开始使用 3D Mirror 之前，请确认以下内容：'**
  String get onboardingConsentIntro;

  /// No description provided for @onboardingConsentBullet1.
  ///
  /// In zh, this message translates to:
  /// **'你的身体数据（身高、体重、三围）将用于生成专属 3D 体型模型'**
  String get onboardingConsentBullet1;

  /// No description provided for @onboardingConsentBullet2.
  ///
  /// In zh, this message translates to:
  /// **'体型照片会上传并保存在我们的服务器上，用于生成你的体型模型，并可能由第三方 AI 服务商进行分析，服务商名称见《隐私政策》。'**
  String get onboardingConsentBullet2;

  /// No description provided for @onboardingConsentBullet3.
  ///
  /// In zh, this message translates to:
  /// **'你的数据保存在我们的服务器上，用于提供 3D Mirror 服务。我们不会出售你的个人信息。'**
  String get onboardingConsentBullet3;

  /// No description provided for @onboardingConsentBullet4.
  ///
  /// In zh, this message translates to:
  /// **'预测结果仅为估算，仅供参考，不构成医疗建议'**
  String get onboardingConsentBullet4;

  /// No description provided for @onboardingAcceptTerms.
  ///
  /// In zh, this message translates to:
  /// **'我已阅读并同意《服务条款》'**
  String get onboardingAcceptTerms;

  /// No description provided for @onboardingAcceptTermsSub.
  ///
  /// In zh, this message translates to:
  /// **'Terms of Service'**
  String get onboardingAcceptTermsSub;

  /// No description provided for @onboardingAcceptPrivacy.
  ///
  /// In zh, this message translates to:
  /// **'我已阅读并同意《隐私政策》'**
  String get onboardingAcceptPrivacy;

  /// No description provided for @onboardingAcceptPrivacySub.
  ///
  /// In zh, this message translates to:
  /// **'Privacy Policy — AI Data Usage'**
  String get onboardingAcceptPrivacySub;

  /// No description provided for @onboardingAgeValue.
  ///
  /// In zh, this message translates to:
  /// **'{age} 岁'**
  String onboardingAgeValue(int age);

  /// No description provided for @onboardingHeightPicker.
  ///
  /// In zh, this message translates to:
  /// **'身高 (cm)'**
  String get onboardingHeightPicker;

  /// No description provided for @onboardingWeightPicker.
  ///
  /// In zh, this message translates to:
  /// **'体重 (kg)'**
  String get onboardingWeightPicker;

  /// No description provided for @photoScanEyebrow.
  ///
  /// In zh, this message translates to:
  /// **'BODY SCAN'**
  String get photoScanEyebrow;

  /// No description provided for @photoTitleLead.
  ///
  /// In zh, this message translates to:
  /// **'记录你的\n'**
  String get photoTitleLead;

  /// No description provided for @photoTitleEmphasis.
  ///
  /// In zh, this message translates to:
  /// **'体型'**
  String get photoTitleEmphasis;

  /// No description provided for @photoIntro.
  ///
  /// In zh, this message translates to:
  /// **'拍摄三个角度的照片，帮助 AI 建立更准确的 3D 体型模型。'**
  String get photoIntro;

  /// No description provided for @photoAllDone.
  ///
  /// In zh, this message translates to:
  /// **'全部完成 ✓'**
  String get photoAllDone;

  /// No description provided for @photoProgress.
  ///
  /// In zh, this message translates to:
  /// **'已完成 {count} / 3'**
  String photoProgress(int count);

  /// No description provided for @photoLater.
  ///
  /// In zh, this message translates to:
  /// **'稍后再说'**
  String get photoLater;

  /// No description provided for @photoUploadAndFinish.
  ///
  /// In zh, this message translates to:
  /// **'上传并完成'**
  String get photoUploadAndFinish;

  /// No description provided for @photoSkipRestAndFinish.
  ///
  /// In zh, this message translates to:
  /// **'跳过剩余并完成'**
  String get photoSkipRestAndFinish;

  /// No description provided for @photoUploadFailed.
  ///
  /// In zh, this message translates to:
  /// **'上传失败，请检查网络连接后重试。'**
  String get photoUploadFailed;

  /// No description provided for @photoUploadTimedOut.
  ///
  /// In zh, this message translates to:
  /// **'上传超时，请检查网络连接后重试。'**
  String get photoUploadTimedOut;

  /// No description provided for @photoAngleFront.
  ///
  /// In zh, this message translates to:
  /// **'前视图'**
  String get photoAngleFront;

  /// No description provided for @photoAngleSide.
  ///
  /// In zh, this message translates to:
  /// **'侧视图'**
  String get photoAngleSide;

  /// No description provided for @photoAngleBack.
  ///
  /// In zh, this message translates to:
  /// **'后视图'**
  String get photoAngleBack;

  /// No description provided for @photoHintFront.
  ///
  /// In zh, this message translates to:
  /// **'面向镜头站立'**
  String get photoHintFront;

  /// No description provided for @photoHintSide.
  ///
  /// In zh, this message translates to:
  /// **'侧身 90° 站立'**
  String get photoHintSide;

  /// No description provided for @photoHintBack.
  ///
  /// In zh, this message translates to:
  /// **'背对镜头站立'**
  String get photoHintBack;

  /// No description provided for @analysisStatusOk.
  ///
  /// In zh, this message translates to:
  /// **'体型分析已完成'**
  String get analysisStatusOk;

  /// No description provided for @analysisStatusUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'体型分析暂不可用'**
  String get analysisStatusUnavailable;

  /// No description provided for @analysisStatusFailed.
  ///
  /// In zh, this message translates to:
  /// **'体型分析失败，请稍后重新拍照'**
  String get analysisStatusFailed;

  /// No description provided for @analysisStatusDisabled.
  ///
  /// In zh, this message translates to:
  /// **'AI 分析未开启'**
  String get analysisStatusDisabled;

  /// No description provided for @workoutOther.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get workoutOther;

  /// No description provided for @inputBodyDataTitle.
  ///
  /// In zh, this message translates to:
  /// **'BODY  ·  DATA'**
  String get inputBodyDataTitle;

  /// No description provided for @inputActivityTitle.
  ///
  /// In zh, this message translates to:
  /// **'TODAY\'S ACTIVITY'**
  String get inputActivityTitle;

  /// No description provided for @inputDayLabel.
  ///
  /// In zh, this message translates to:
  /// **'DAY {day}  ·  {date}'**
  String inputDayLabel(int day, String date);

  /// No description provided for @inputPickWeight.
  ///
  /// In zh, this message translates to:
  /// **'体重 (kg)'**
  String get inputPickWeight;

  /// No description provided for @inputPickBodyFat.
  ///
  /// In zh, this message translates to:
  /// **'体脂率 (%)'**
  String get inputPickBodyFat;

  /// No description provided for @inputPickWaist.
  ///
  /// In zh, this message translates to:
  /// **'腰围 (cm)'**
  String get inputPickWaist;

  /// No description provided for @inputPickDuration.
  ///
  /// In zh, this message translates to:
  /// **'训练时长 (min)'**
  String get inputPickDuration;

  /// No description provided for @historyTodayRecord.
  ///
  /// In zh, this message translates to:
  /// **'TODAY  ·  RECORD'**
  String get historyTodayRecord;

  /// No description provided for @historyRecordsTitle.
  ///
  /// In zh, this message translates to:
  /// **'RECORDS'**
  String get historyRecordsTitle;

  /// No description provided for @historyCompareSelect.
  ///
  /// In zh, this message translates to:
  /// **'COMPARE  ·  SELECT'**
  String get historyCompareSelect;

  /// No description provided for @historySelectedTwo.
  ///
  /// In zh, this message translates to:
  /// **'已选 2 项'**
  String get historySelectedTwo;

  /// No description provided for @historySelectMore.
  ///
  /// In zh, this message translates to:
  /// **'再选 {count} 项'**
  String historySelectMore(int count);

  /// No description provided for @historyCompareAction.
  ///
  /// In zh, this message translates to:
  /// **'对比'**
  String get historyCompareAction;

  /// No description provided for @historyVsPrev.
  ///
  /// In zh, this message translates to:
  /// **'vs prev'**
  String get historyVsPrev;

  /// No description provided for @predictTag.
  ///
  /// In zh, this message translates to:
  /// **'预测'**
  String get predictTag;

  /// No description provided for @snapshotMasthead.
  ///
  /// In zh, this message translates to:
  /// **'SNAPSHOTS'**
  String get snapshotMasthead;

  /// No description provided for @snapshotRecordCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} RECORDS'**
  String snapshotRecordCount(int count);

  /// No description provided for @snapshotWeightTrend.
  ///
  /// In zh, this message translates to:
  /// **'WEIGHT  ·  TREND'**
  String get snapshotWeightTrend;

  /// No description provided for @snapshotSessions.
  ///
  /// In zh, this message translates to:
  /// **'记录次数'**
  String get snapshotSessions;

  /// No description provided for @snapshotSessionsUnit.
  ///
  /// In zh, this message translates to:
  /// **'次'**
  String get snapshotSessionsUnit;

  /// No description provided for @snapshotWeightChange.
  ///
  /// In zh, this message translates to:
  /// **'体重变化'**
  String get snapshotWeightChange;

  /// No description provided for @snapshotDaysActive.
  ///
  /// In zh, this message translates to:
  /// **'坚持天数'**
  String get snapshotDaysActive;

  /// No description provided for @snapshotDaysUnit.
  ///
  /// In zh, this message translates to:
  /// **'天'**
  String get snapshotDaysUnit;

  /// No description provided for @snapshotLatest.
  ///
  /// In zh, this message translates to:
  /// **'LATEST'**
  String get snapshotLatest;

  /// No description provided for @compareBodyCompare.
  ///
  /// In zh, this message translates to:
  /// **'BODY  ·  COMPARE'**
  String get compareBodyCompare;

  /// No description provided for @compareOverlay.
  ///
  /// In zh, this message translates to:
  /// **'叠加'**
  String get compareOverlay;

  /// No description provided for @compareDelta.
  ///
  /// In zh, this message translates to:
  /// **'DELTA'**
  String get compareDelta;

  /// No description provided for @comparePredictLabel.
  ///
  /// In zh, this message translates to:
  /// **'预测 · {weeks}W'**
  String comparePredictLabel(int weeks);

  /// No description provided for @predictMasthead.
  ///
  /// In zh, this message translates to:
  /// **'PREDICT'**
  String get predictMasthead;

  /// No description provided for @predictBodyFuture.
  ///
  /// In zh, this message translates to:
  /// **'BODY  ·  FUTURE'**
  String get predictBodyFuture;

  /// No description provided for @predictTimeRange.
  ///
  /// In zh, this message translates to:
  /// **'TIME  ·  RANGE'**
  String get predictTimeRange;

  /// No description provided for @predictWeeks.
  ///
  /// In zh, this message translates to:
  /// **'{weeks} W'**
  String predictWeeks(int weeks);

  /// No description provided for @predictHistoryCompare.
  ///
  /// In zh, this message translates to:
  /// **'HISTORY  ·  COMPARE'**
  String get predictHistoryCompare;

  /// No description provided for @predictedWeight.
  ///
  /// In zh, this message translates to:
  /// **'PREDICTED  ·  WEIGHT'**
  String get predictedWeight;

  /// No description provided for @predictConfidence.
  ///
  /// In zh, this message translates to:
  /// **'置信度'**
  String get predictConfidence;

  /// No description provided for @predictBasedOn.
  ///
  /// In zh, this message translates to:
  /// **'基于 {count} 条记录'**
  String predictBasedOn(int count);

  /// No description provided for @predictNotEnoughTitle.
  ///
  /// In zh, this message translates to:
  /// **'数据不足'**
  String get predictNotEnoughTitle;

  /// No description provided for @predictNotEnoughBody.
  ///
  /// In zh, this message translates to:
  /// **'在相隔至少 7 天的两天记录身体数据后\n预测功能将自动开启'**
  String get predictNotEnoughBody;

  /// No description provided for @predictTrendCapped.
  ///
  /// In zh, this message translates to:
  /// **'已按合理变化速度限制'**
  String get predictTrendCapped;

  /// No description provided for @labelHip.
  ///
  /// In zh, this message translates to:
  /// **'臀围'**
  String get labelHip;

  /// No description provided for @labelShoulder.
  ///
  /// In zh, this message translates to:
  /// **'肩宽'**
  String get labelShoulder;

  /// No description provided for @labelMuscle.
  ///
  /// In zh, this message translates to:
  /// **'肌肉量'**
  String get labelMuscle;

  /// No description provided for @coachMasthead.
  ///
  /// In zh, this message translates to:
  /// **'COACH'**
  String get coachMasthead;

  /// No description provided for @coachGoalTarget.
  ///
  /// In zh, this message translates to:
  /// **'GOAL  ·  TARGET'**
  String get coachGoalTarget;

  /// No description provided for @coachNeedsSession.
  ///
  /// In zh, this message translates to:
  /// **'先记录一次身体数据以开启目标设置'**
  String get coachNeedsSession;

  /// No description provided for @coachSaveTarget.
  ///
  /// In zh, this message translates to:
  /// **'SAVE  ·  TARGET'**
  String get coachSaveTarget;

  /// No description provided for @coachTargetSaved.
  ///
  /// In zh, this message translates to:
  /// **'目标已保存 · 前往 Mirror 查看'**
  String get coachTargetSaved;

  /// No description provided for @coachInsights.
  ///
  /// In zh, this message translates to:
  /// **'THIS WEEK  ·  INSIGHTS'**
  String get coachInsights;

  /// No description provided for @coachLibraryEntry.
  ///
  /// In zh, this message translates to:
  /// **'EXERCISE  ·  LIBRARY'**
  String get coachLibraryEntry;

  /// No description provided for @coachCategoryTraining.
  ///
  /// In zh, this message translates to:
  /// **'TRAINING'**
  String get coachCategoryTraining;

  /// No description provided for @coachCategoryNutrition.
  ///
  /// In zh, this message translates to:
  /// **'NUTRITION'**
  String get coachCategoryNutrition;

  /// No description provided for @coachCategoryRecovery.
  ///
  /// In zh, this message translates to:
  /// **'RECOVERY'**
  String get coachCategoryRecovery;

  /// No description provided for @coachTrainingNotStartedTitle.
  ///
  /// In zh, this message translates to:
  /// **'本周尚未开始训练'**
  String get coachTrainingNotStartedTitle;

  /// No description provided for @coachTrainingNotStartedBody.
  ///
  /// In zh, this message translates to:
  /// **'建议本周完成 3 次训练，从 30 分钟有氧开始。'**
  String get coachTrainingNotStartedBody;

  /// No description provided for @coachTrainingFewDaysTitle.
  ///
  /// In zh, this message translates to:
  /// **'本周已训练 {days} 天'**
  String coachTrainingFewDaysTitle(int days);

  /// No description provided for @coachTrainingFewDaysBody.
  ///
  /// In zh, this message translates to:
  /// **'距离目标还有差距，明天安排一次力量训练效果更佳。'**
  String get coachTrainingFewDaysBody;

  /// No description provided for @coachTrainingOnTrackTitle.
  ///
  /// In zh, this message translates to:
  /// **'本周已训练 {days} 天，保持！'**
  String coachTrainingOnTrackTitle(int days);

  /// No description provided for @coachTrainingOnTrackBody.
  ///
  /// In zh, this message translates to:
  /// **'训练频率良好，注意保留至少1天恢复日。'**
  String get coachTrainingOnTrackBody;

  /// No description provided for @coachWeightStableTitle.
  ///
  /// In zh, this message translates to:
  /// **'体重保持稳定'**
  String get coachWeightStableTitle;

  /// No description provided for @coachWeightStableBody.
  ///
  /// In zh, this message translates to:
  /// **'若目标是减脂，可尝试每日增加 200kcal 热量缺口。'**
  String get coachWeightStableBody;

  /// No description provided for @coachWeightUpTitle.
  ///
  /// In zh, this message translates to:
  /// **'本周体重上升 {delta}kg'**
  String coachWeightUpTitle(String delta);

  /// No description provided for @coachWeightUpBody.
  ///
  /// In zh, this message translates to:
  /// **'检查近期饮食，减少精制碳水和夜间进食。'**
  String get coachWeightUpBody;

  /// No description provided for @coachWeightDownTitle.
  ///
  /// In zh, this message translates to:
  /// **'本周体重下降 {delta}kg'**
  String coachWeightDownTitle(String delta);

  /// No description provided for @coachWeightDownBody.
  ///
  /// In zh, this message translates to:
  /// **'进展良好！确保蛋白质摄入充足（每公斤体重 1.6g）。'**
  String get coachWeightDownBody;

  /// No description provided for @coachDietStartLoggingTitle.
  ///
  /// In zh, this message translates to:
  /// **'开始记录饮食'**
  String get coachDietStartLoggingTitle;

  /// No description provided for @coachDietStartLoggingBody.
  ///
  /// In zh, this message translates to:
  /// **'记录饮食是减脂成功的关键，从今天的一餐开始。'**
  String get coachDietStartLoggingBody;

  /// No description provided for @coachRecoveryAfterStrengthTitle.
  ///
  /// In zh, this message translates to:
  /// **'力量训练后注意恢复'**
  String get coachRecoveryAfterStrengthTitle;

  /// No description provided for @coachRecoveryAfterStrengthBody.
  ///
  /// In zh, this message translates to:
  /// **'训练后 30 分钟内补充蛋白质，睡眠 7-9 小时促进肌肉合成。'**
  String get coachRecoveryAfterStrengthBody;

  /// No description provided for @coachRecoverySleepTitle.
  ///
  /// In zh, this message translates to:
  /// **'睡眠是最好的恢复'**
  String get coachRecoverySleepTitle;

  /// No description provided for @coachRecoverySleepBody.
  ///
  /// In zh, this message translates to:
  /// **'保持每晚 7-9 小时睡眠，有助于体脂代谢和体力恢复。'**
  String get coachRecoverySleepBody;

  /// No description provided for @libraryMasthead.
  ///
  /// In zh, this message translates to:
  /// **'LIBRARY'**
  String get libraryMasthead;

  /// No description provided for @librarySearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索动作或器械…'**
  String get librarySearchHint;

  /// No description provided for @libraryAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get libraryAll;

  /// No description provided for @challengeMasthead.
  ///
  /// In zh, this message translates to:
  /// **'CHALLENGE'**
  String get challengeMasthead;

  /// No description provided for @challengeStarted.
  ///
  /// In zh, this message translates to:
  /// **'挑战已开始！坚持到月底'**
  String get challengeStarted;

  /// No description provided for @challengeStartFailed.
  ///
  /// In zh, this message translates to:
  /// **'设定失败: {error}'**
  String challengeStartFailed(String error);

  /// No description provided for @challengeAbandonTitle.
  ///
  /// In zh, this message translates to:
  /// **'放弃挑战？'**
  String get challengeAbandonTitle;

  /// No description provided for @challengeAbandonBody.
  ///
  /// In zh, this message translates to:
  /// **'本月进度将清空，下月可重新开始。'**
  String get challengeAbandonBody;

  /// No description provided for @challengeAbandonConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认放弃'**
  String get challengeAbandonConfirm;

  /// No description provided for @challengeActionFailed.
  ///
  /// In zh, this message translates to:
  /// **'操作失败: {error}'**
  String challengeActionFailed(String error);

  /// No description provided for @challengeMonthly.
  ///
  /// In zh, this message translates to:
  /// **'MONTHLY  ·  CHALLENGE'**
  String get challengeMonthly;

  /// No description provided for @challengeIntro.
  ///
  /// In zh, this message translates to:
  /// **'设定本月目标，达成后下月订阅享 8 折优惠。'**
  String get challengeIntro;

  /// No description provided for @challengeLocked.
  ///
  /// In zh, this message translates to:
  /// **'目标设定后本月不可修改。'**
  String get challengeLocked;

  /// No description provided for @challengeGoalType.
  ///
  /// In zh, this message translates to:
  /// **'GOAL  ·  TYPE'**
  String get challengeGoalType;

  /// No description provided for @challengeComposite.
  ///
  /// In zh, this message translates to:
  /// **'综合'**
  String get challengeComposite;

  /// No description provided for @challengeTargetValue.
  ///
  /// In zh, this message translates to:
  /// **'TARGET  ·  VALUE'**
  String get challengeTargetValue;

  /// No description provided for @challengeTargetWeight.
  ///
  /// In zh, this message translates to:
  /// **'目标体重 kg'**
  String get challengeTargetWeight;

  /// No description provided for @challengeTargetBodyFat.
  ///
  /// In zh, this message translates to:
  /// **'目标体脂率 %'**
  String get challengeTargetBodyFat;

  /// No description provided for @challengeTargetWaist.
  ///
  /// In zh, this message translates to:
  /// **'目标腰围 cm'**
  String get challengeTargetWaist;

  /// No description provided for @challengeStart.
  ///
  /// In zh, this message translates to:
  /// **'START  ·  CHALLENGE'**
  String get challengeStart;

  /// No description provided for @challengeDaysRemaining.
  ///
  /// In zh, this message translates to:
  /// **'DAYS  ·  REMAINING'**
  String get challengeDaysRemaining;

  /// No description provided for @challengeAchieved.
  ///
  /// In zh, this message translates to:
  /// **'GOAL  ·  ACHIEVED'**
  String get challengeAchieved;

  /// No description provided for @challengeDiscount.
  ///
  /// In zh, this message translates to:
  /// **'下月订阅享 8 折优惠，续费时自动应用。'**
  String get challengeDiscount;

  /// No description provided for @challengeAbandonLink.
  ///
  /// In zh, this message translates to:
  /// **'放弃本月挑战'**
  String get challengeAbandonLink;

  /// No description provided for @challengeNoData.
  ///
  /// In zh, this message translates to:
  /// **'暂无数据'**
  String get challengeNoData;

  /// No description provided for @challengeColMetric.
  ///
  /// In zh, this message translates to:
  /// **'指标'**
  String get challengeColMetric;

  /// No description provided for @challengeColCurrent.
  ///
  /// In zh, this message translates to:
  /// **'当前'**
  String get challengeColCurrent;

  /// No description provided for @challengeColTarget.
  ///
  /// In zh, this message translates to:
  /// **'目标'**
  String get challengeColTarget;

  /// No description provided for @challengeColDelta.
  ///
  /// In zh, this message translates to:
  /// **'差值'**
  String get challengeColDelta;

  /// No description provided for @labelNickname.
  ///
  /// In zh, this message translates to:
  /// **'昵称'**
  String get labelNickname;

  /// No description provided for @nicknameOptional.
  ///
  /// In zh, this message translates to:
  /// **'选填'**
  String get nicknameOptional;

  /// No description provided for @errorMinAge.
  ///
  /// In zh, this message translates to:
  /// **'需年满 {minAge} 岁才能使用'**
  String errorMinAge(int minAge);

  /// No description provided for @errorProfileIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'请先完善个人资料'**
  String get errorProfileIncomplete;

  /// No description provided for @errorTermsNotAccepted.
  ///
  /// In zh, this message translates to:
  /// **'请先同意服务条款和隐私政策'**
  String get errorTermsNotAccepted;

  /// No description provided for @meNicknameHelp.
  ///
  /// In zh, this message translates to:
  /// **'留空则显示默认名称'**
  String get meNicknameHelp;

  /// No description provided for @btnSave.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get btnSave;

  /// No description provided for @meSupplements.
  ///
  /// In zh, this message translates to:
  /// **'MY  ·  SUPPLEMENTS'**
  String get meSupplements;

  /// No description provided for @meSupplementsSub.
  ///
  /// In zh, this message translates to:
  /// **'计划每周哪几天吃哪些补剂'**
  String get meSupplementsSub;

  /// No description provided for @meSupplementsLeft.
  ///
  /// In zh, this message translates to:
  /// **'今日还有 {count} 种未记录'**
  String meSupplementsLeft(int count);

  /// No description provided for @meSupplementsAllDone.
  ///
  /// In zh, this message translates to:
  /// **'今日已全部记录'**
  String get meSupplementsAllDone;

  /// No description provided for @supplementPlanMasthead.
  ///
  /// In zh, this message translates to:
  /// **'MY  SUPPLEMENTS'**
  String get supplementPlanMasthead;

  /// No description provided for @supplementPlanIntro.
  ///
  /// In zh, this message translates to:
  /// **'添加你常吃的补剂和日子。打开应用时，会显示今天还没记录的补剂。'**
  String get supplementPlanIntro;

  /// No description provided for @supplementPlanEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有计划'**
  String get supplementPlanEmpty;

  /// No description provided for @supplementPlanAdd.
  ///
  /// In zh, this message translates to:
  /// **'+ 添加补剂'**
  String get supplementPlanAdd;

  /// No description provided for @supplementPlanAddTitle.
  ///
  /// In zh, this message translates to:
  /// **'添加补剂'**
  String get supplementPlanAddTitle;

  /// No description provided for @supplementPlanEditTitle.
  ///
  /// In zh, this message translates to:
  /// **'编辑补剂'**
  String get supplementPlanEditTitle;

  /// No description provided for @supplementPlanDays.
  ///
  /// In zh, this message translates to:
  /// **'哪几天'**
  String get supplementPlanDays;

  /// No description provided for @supplementEveryDay.
  ///
  /// In zh, this message translates to:
  /// **'每天'**
  String get supplementEveryDay;

  /// No description provided for @supplementPlanDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get supplementPlanDelete;

  /// No description provided for @supplementPlanChooseOne.
  ///
  /// In zh, this message translates to:
  /// **'请选择或填写一种补剂'**
  String get supplementPlanChooseOne;

  /// No description provided for @supplementPlanChooseDay.
  ///
  /// In zh, this message translates to:
  /// **'请至少选择一天'**
  String get supplementPlanChooseDay;

  /// No description provided for @supplementPlanLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'加载失败，点按重试'**
  String get supplementPlanLoadFailed;

  /// No description provided for @errorSupplementPlanDuplicate.
  ///
  /// In zh, this message translates to:
  /// **'该补剂已在计划中'**
  String get errorSupplementPlanDuplicate;

  /// No description provided for @errorSupplementPlanLimit.
  ///
  /// In zh, this message translates to:
  /// **'最多可计划 {max} 种补剂'**
  String errorSupplementPlanLimit(int max);

  /// No description provided for @errorSupplementPlanNotFound.
  ///
  /// In zh, this message translates to:
  /// **'该补剂已不在计划中'**
  String get errorSupplementPlanNotFound;

  /// No description provided for @todaySupplementsTitle.
  ///
  /// In zh, this message translates to:
  /// **'TODAY  ·  SUPPLEMENTS'**
  String get todaySupplementsTitle;

  /// No description provided for @supplementTodayPlanned.
  ///
  /// In zh, this message translates to:
  /// **'TODAY  ·  PLANNED'**
  String get supplementTodayPlanned;

  /// No description provided for @supplementLogAction.
  ///
  /// In zh, this message translates to:
  /// **'记录'**
  String get supplementLogAction;

  /// No description provided for @supplementLoggedToday.
  ///
  /// In zh, this message translates to:
  /// **'今日已记录'**
  String get supplementLoggedToday;

  /// No description provided for @exerciseBenchPress.
  ///
  /// In zh, this message translates to:
  /// **'卧推'**
  String get exerciseBenchPress;

  /// No description provided for @exerciseDumbbellBenchPress.
  ///
  /// In zh, this message translates to:
  /// **'哑铃卧推'**
  String get exerciseDumbbellBenchPress;

  /// No description provided for @exerciseInclineBenchPress.
  ///
  /// In zh, this message translates to:
  /// **'上斜卧推'**
  String get exerciseInclineBenchPress;

  /// No description provided for @exerciseDeclineBenchPress.
  ///
  /// In zh, this message translates to:
  /// **'下斜卧推'**
  String get exerciseDeclineBenchPress;

  /// No description provided for @exerciseDumbbellFly.
  ///
  /// In zh, this message translates to:
  /// **'哑铃飞鸟'**
  String get exerciseDumbbellFly;

  /// No description provided for @exerciseCableFly.
  ///
  /// In zh, this message translates to:
  /// **'绳索飞鸟'**
  String get exerciseCableFly;

  /// No description provided for @exercisePecDeckFly.
  ///
  /// In zh, this message translates to:
  /// **'蝴蝶机夹胸'**
  String get exercisePecDeckFly;

  /// No description provided for @exerciseMachineChestPress.
  ///
  /// In zh, this message translates to:
  /// **'坐姿推胸'**
  String get exerciseMachineChestPress;

  /// No description provided for @exercisePushUp.
  ///
  /// In zh, this message translates to:
  /// **'俯卧撑'**
  String get exercisePushUp;

  /// No description provided for @exerciseDiamondPushUp.
  ///
  /// In zh, this message translates to:
  /// **'钻石俯卧撑'**
  String get exerciseDiamondPushUp;

  /// No description provided for @exercisePullUp.
  ///
  /// In zh, this message translates to:
  /// **'引体向上'**
  String get exercisePullUp;

  /// No description provided for @exerciseBarbellRow.
  ///
  /// In zh, this message translates to:
  /// **'杠铃划船'**
  String get exerciseBarbellRow;

  /// No description provided for @exerciseDumbbellRow.
  ///
  /// In zh, this message translates to:
  /// **'哑铃划船'**
  String get exerciseDumbbellRow;

  /// No description provided for @exerciseTBarRow.
  ///
  /// In zh, this message translates to:
  /// **'T杠划船'**
  String get exerciseTBarRow;

  /// No description provided for @exerciseSeatedMachineRow.
  ///
  /// In zh, this message translates to:
  /// **'坐姿划船'**
  String get exerciseSeatedMachineRow;

  /// No description provided for @exerciseLatPulldown.
  ///
  /// In zh, this message translates to:
  /// **'高位下拉'**
  String get exerciseLatPulldown;

  /// No description provided for @exerciseSeatedCableRow.
  ///
  /// In zh, this message translates to:
  /// **'绳索划船'**
  String get exerciseSeatedCableRow;

  /// No description provided for @exerciseStraightArmPulldown.
  ///
  /// In zh, this message translates to:
  /// **'直臂下压'**
  String get exerciseStraightArmPulldown;

  /// No description provided for @exerciseBentOverReverseFly.
  ///
  /// In zh, this message translates to:
  /// **'俯身飞鸟'**
  String get exerciseBentOverReverseFly;

  /// No description provided for @exerciseDeadlift.
  ///
  /// In zh, this message translates to:
  /// **'硬拉'**
  String get exerciseDeadlift;

  /// No description provided for @exerciseSquat.
  ///
  /// In zh, this message translates to:
  /// **'深蹲'**
  String get exerciseSquat;

  /// No description provided for @exerciseLegPress.
  ///
  /// In zh, this message translates to:
  /// **'腿举'**
  String get exerciseLegPress;

  /// No description provided for @exerciseLegExtension.
  ///
  /// In zh, this message translates to:
  /// **'腿屈伸'**
  String get exerciseLegExtension;

  /// No description provided for @exerciseLegCurl.
  ///
  /// In zh, this message translates to:
  /// **'腿弯举'**
  String get exerciseLegCurl;

  /// No description provided for @exerciseHipThrust.
  ///
  /// In zh, this message translates to:
  /// **'臀推'**
  String get exerciseHipThrust;

  /// No description provided for @exerciseBulgarianSplitSquat.
  ///
  /// In zh, this message translates to:
  /// **'保加利亚深蹲'**
  String get exerciseBulgarianSplitSquat;

  /// No description provided for @exerciseDumbbellLunge.
  ///
  /// In zh, this message translates to:
  /// **'哑铃弓步蹲'**
  String get exerciseDumbbellLunge;

  /// No description provided for @exerciseSumoSquat.
  ///
  /// In zh, this message translates to:
  /// **'相扑深蹲'**
  String get exerciseSumoSquat;

  /// No description provided for @exerciseStandingCalfRaise.
  ///
  /// In zh, this message translates to:
  /// **'站姿提踵'**
  String get exerciseStandingCalfRaise;

  /// No description provided for @exerciseBoxSquat.
  ///
  /// In zh, this message translates to:
  /// **'箱式深蹲'**
  String get exerciseBoxSquat;

  /// No description provided for @exerciseDumbbellShoulderPress.
  ///
  /// In zh, this message translates to:
  /// **'哑铃肩推'**
  String get exerciseDumbbellShoulderPress;

  /// No description provided for @exerciseOverheadPress.
  ///
  /// In zh, this message translates to:
  /// **'杠铃推举'**
  String get exerciseOverheadPress;

  /// No description provided for @exerciseMachineShoulderPress.
  ///
  /// In zh, this message translates to:
  /// **'坐姿推举'**
  String get exerciseMachineShoulderPress;

  /// No description provided for @exerciseArnoldPress.
  ///
  /// In zh, this message translates to:
  /// **'阿诺德推举'**
  String get exerciseArnoldPress;

  /// No description provided for @exerciseLateralRaise.
  ///
  /// In zh, this message translates to:
  /// **'侧平举'**
  String get exerciseLateralRaise;

  /// No description provided for @exerciseFrontRaise.
  ///
  /// In zh, this message translates to:
  /// **'前平举'**
  String get exerciseFrontRaise;

  /// No description provided for @exerciseCableLateralRaise.
  ///
  /// In zh, this message translates to:
  /// **'绳索侧平举'**
  String get exerciseCableLateralRaise;

  /// No description provided for @exerciseCableFrontRaise.
  ///
  /// In zh, this message translates to:
  /// **'绳索前平举'**
  String get exerciseCableFrontRaise;

  /// No description provided for @exerciseRearDeltFly.
  ///
  /// In zh, this message translates to:
  /// **'俯身反飞鸟'**
  String get exerciseRearDeltFly;

  /// No description provided for @exerciseUprightRow.
  ///
  /// In zh, this message translates to:
  /// **'直立划船'**
  String get exerciseUprightRow;

  /// No description provided for @exerciseBarbellCurl.
  ///
  /// In zh, this message translates to:
  /// **'杠铃弯举'**
  String get exerciseBarbellCurl;

  /// No description provided for @exerciseDumbbellCurl.
  ///
  /// In zh, this message translates to:
  /// **'哑铃弯举'**
  String get exerciseDumbbellCurl;

  /// No description provided for @exerciseHammerCurl.
  ///
  /// In zh, this message translates to:
  /// **'锤式弯举'**
  String get exerciseHammerCurl;

  /// No description provided for @exercisePreacherCurl.
  ///
  /// In zh, this message translates to:
  /// **'牧师弯举'**
  String get exercisePreacherCurl;

  /// No description provided for @exerciseReverseCurl.
  ///
  /// In zh, this message translates to:
  /// **'反握弯举'**
  String get exerciseReverseCurl;

  /// No description provided for @exerciseCableCurl.
  ///
  /// In zh, this message translates to:
  /// **'绳索弯举'**
  String get exerciseCableCurl;

  /// No description provided for @exerciseCloseGripBenchPress.
  ///
  /// In zh, this message translates to:
  /// **'窄距卧推'**
  String get exerciseCloseGripBenchPress;

  /// No description provided for @exerciseDips.
  ///
  /// In zh, this message translates to:
  /// **'双杠臂屈伸'**
  String get exerciseDips;

  /// No description provided for @exerciseTricepsPushdown.
  ///
  /// In zh, this message translates to:
  /// **'绳索下压'**
  String get exerciseTricepsPushdown;

  /// No description provided for @exerciseOverheadDumbbellExtension.
  ///
  /// In zh, this message translates to:
  /// **'哑铃臂屈伸'**
  String get exerciseOverheadDumbbellExtension;

  /// No description provided for @exerciseSitUp.
  ///
  /// In zh, this message translates to:
  /// **'仰卧起坐'**
  String get exerciseSitUp;

  /// No description provided for @exerciseCrunch.
  ///
  /// In zh, this message translates to:
  /// **'卷腹'**
  String get exerciseCrunch;

  /// No description provided for @exercisePlank.
  ///
  /// In zh, this message translates to:
  /// **'平板支撑'**
  String get exercisePlank;

  /// No description provided for @exerciseRussianTwist.
  ///
  /// In zh, this message translates to:
  /// **'俄罗斯转体'**
  String get exerciseRussianTwist;

  /// No description provided for @exerciseHangingLegRaise.
  ///
  /// In zh, this message translates to:
  /// **'悬挂举腿'**
  String get exerciseHangingLegRaise;

  /// No description provided for @exerciseObliqueCrunch.
  ///
  /// In zh, this message translates to:
  /// **'侧卷腹'**
  String get exerciseObliqueCrunch;

  /// No description provided for @exerciseDeadBug.
  ///
  /// In zh, this message translates to:
  /// **'死虫式'**
  String get exerciseDeadBug;

  /// No description provided for @exerciseSuperman.
  ///
  /// In zh, this message translates to:
  /// **'超人式'**
  String get exerciseSuperman;

  /// No description provided for @exerciseCableCrunch.
  ///
  /// In zh, this message translates to:
  /// **'绳索卷腹'**
  String get exerciseCableCrunch;

  /// No description provided for @exerciseAbWheelRollout.
  ///
  /// In zh, this message translates to:
  /// **'腹轮'**
  String get exerciseAbWheelRollout;

  /// No description provided for @equipmentBarbell.
  ///
  /// In zh, this message translates to:
  /// **'杠铃'**
  String get equipmentBarbell;

  /// No description provided for @equipmentDumbbell.
  ///
  /// In zh, this message translates to:
  /// **'哑铃'**
  String get equipmentDumbbell;

  /// No description provided for @equipmentBodyweight.
  ///
  /// In zh, this message translates to:
  /// **'自重'**
  String get equipmentBodyweight;

  /// No description provided for @equipmentMachine.
  ///
  /// In zh, this message translates to:
  /// **'器械'**
  String get equipmentMachine;

  /// No description provided for @equipmentCable.
  ///
  /// In zh, this message translates to:
  /// **'绳索'**
  String get equipmentCable;

  /// No description provided for @foodChickenBreast.
  ///
  /// In zh, this message translates to:
  /// **'鸡胸肉'**
  String get foodChickenBreast;

  /// No description provided for @foodLeanBeef.
  ///
  /// In zh, this message translates to:
  /// **'牛肉（瘦）'**
  String get foodLeanBeef;

  /// No description provided for @foodLeanPork.
  ///
  /// In zh, this message translates to:
  /// **'猪肉（瘦）'**
  String get foodLeanPork;

  /// No description provided for @foodSalmon.
  ///
  /// In zh, this message translates to:
  /// **'三文鱼'**
  String get foodSalmon;

  /// No description provided for @foodCannedTuna.
  ///
  /// In zh, this message translates to:
  /// **'金枪鱼罐头'**
  String get foodCannedTuna;

  /// No description provided for @foodShrimp.
  ///
  /// In zh, this message translates to:
  /// **'虾'**
  String get foodShrimp;

  /// No description provided for @foodEgg.
  ///
  /// In zh, this message translates to:
  /// **'鸡蛋'**
  String get foodEgg;

  /// No description provided for @foodEggWhite.
  ///
  /// In zh, this message translates to:
  /// **'鸡蛋白'**
  String get foodEggWhite;

  /// No description provided for @foodSteamedFish.
  ///
  /// In zh, this message translates to:
  /// **'清蒸鱼'**
  String get foodSteamedFish;

  /// No description provided for @foodFriedChickenBreast.
  ///
  /// In zh, this message translates to:
  /// **'炸鸡胸'**
  String get foodFriedChickenBreast;

  /// No description provided for @foodWhiteRice.
  ///
  /// In zh, this message translates to:
  /// **'白米饭'**
  String get foodWhiteRice;

  /// No description provided for @foodOats.
  ///
  /// In zh, this message translates to:
  /// **'燕麦片'**
  String get foodOats;

  /// No description provided for @foodWholeWheatBread.
  ///
  /// In zh, this message translates to:
  /// **'全麦面包'**
  String get foodWholeWheatBread;

  /// No description provided for @foodPasta.
  ///
  /// In zh, this message translates to:
  /// **'意大利面'**
  String get foodPasta;

  /// No description provided for @foodSweetPotato.
  ///
  /// In zh, this message translates to:
  /// **'红薯'**
  String get foodSweetPotato;

  /// No description provided for @foodPotato.
  ///
  /// In zh, this message translates to:
  /// **'土豆'**
  String get foodPotato;

  /// No description provided for @foodCorn.
  ///
  /// In zh, this message translates to:
  /// **'玉米'**
  String get foodCorn;

  /// No description provided for @foodSteamedBun.
  ///
  /// In zh, this message translates to:
  /// **'馒头'**
  String get foodSteamedBun;

  /// No description provided for @foodRicePorridge.
  ///
  /// In zh, this message translates to:
  /// **'米粥'**
  String get foodRicePorridge;

  /// No description provided for @foodMeatBun.
  ///
  /// In zh, this message translates to:
  /// **'包子（肉）'**
  String get foodMeatBun;

  /// No description provided for @foodPorkCabbageDumplings.
  ///
  /// In zh, this message translates to:
  /// **'饺子（猪肉白菜）'**
  String get foodPorkCabbageDumplings;

  /// No description provided for @foodBroccoli.
  ///
  /// In zh, this message translates to:
  /// **'西兰花'**
  String get foodBroccoli;

  /// No description provided for @foodSpinach.
  ///
  /// In zh, this message translates to:
  /// **'菠菜'**
  String get foodSpinach;

  /// No description provided for @foodCucumber.
  ///
  /// In zh, this message translates to:
  /// **'黄瓜'**
  String get foodCucumber;

  /// No description provided for @foodTomato.
  ///
  /// In zh, this message translates to:
  /// **'西红柿'**
  String get foodTomato;

  /// No description provided for @foodCarrot.
  ///
  /// In zh, this message translates to:
  /// **'胡萝卜'**
  String get foodCarrot;

  /// No description provided for @foodNapaCabbage.
  ///
  /// In zh, this message translates to:
  /// **'白菜'**
  String get foodNapaCabbage;

  /// No description provided for @foodGreenSalad.
  ///
  /// In zh, this message translates to:
  /// **'生菜沙拉'**
  String get foodGreenSalad;

  /// No description provided for @foodTomatoEggStirFry.
  ///
  /// In zh, this message translates to:
  /// **'番茄炒蛋'**
  String get foodTomatoEggStirFry;

  /// No description provided for @foodApple.
  ///
  /// In zh, this message translates to:
  /// **'苹果'**
  String get foodApple;

  /// No description provided for @foodBanana.
  ///
  /// In zh, this message translates to:
  /// **'香蕉'**
  String get foodBanana;

  /// No description provided for @foodBlueberries.
  ///
  /// In zh, this message translates to:
  /// **'蓝莓'**
  String get foodBlueberries;

  /// No description provided for @foodOrange.
  ///
  /// In zh, this message translates to:
  /// **'橙子'**
  String get foodOrange;

  /// No description provided for @foodStrawberries.
  ///
  /// In zh, this message translates to:
  /// **'草莓'**
  String get foodStrawberries;

  /// No description provided for @foodWholeMilk.
  ///
  /// In zh, this message translates to:
  /// **'全脂牛奶'**
  String get foodWholeMilk;

  /// No description provided for @foodGreekYogurt.
  ///
  /// In zh, this message translates to:
  /// **'希腊酸奶'**
  String get foodGreekYogurt;

  /// No description provided for @foodSoyMilk.
  ///
  /// In zh, this message translates to:
  /// **'豆浆'**
  String get foodSoyMilk;

  /// No description provided for @foodTofu.
  ///
  /// In zh, this message translates to:
  /// **'豆腐'**
  String get foodTofu;

  /// No description provided for @foodEdamame.
  ///
  /// In zh, this message translates to:
  /// **'毛豆'**
  String get foodEdamame;

  /// No description provided for @foodChickpeas.
  ///
  /// In zh, this message translates to:
  /// **'鹰嘴豆'**
  String get foodChickpeas;

  /// No description provided for @foodAlmonds.
  ///
  /// In zh, this message translates to:
  /// **'杏仁'**
  String get foodAlmonds;

  /// No description provided for @foodPeanuts.
  ///
  /// In zh, this message translates to:
  /// **'花生'**
  String get foodPeanuts;

  /// No description provided for @foodOliveOil.
  ///
  /// In zh, this message translates to:
  /// **'橄榄油'**
  String get foodOliveOil;

  /// No description provided for @foodWheyProtein.
  ///
  /// In zh, this message translates to:
  /// **'乳清蛋白粉'**
  String get foodWheyProtein;

  /// No description provided for @foodAmericano.
  ///
  /// In zh, this message translates to:
  /// **'美式咖啡'**
  String get foodAmericano;

  /// No description provided for @foodWholeMilkLatte.
  ///
  /// In zh, this message translates to:
  /// **'全脂拿铁'**
  String get foodWholeMilkLatte;

  /// No description provided for @foodDarkChocolate.
  ///
  /// In zh, this message translates to:
  /// **'黑巧克力(70%)'**
  String get foodDarkChocolate;

  /// No description provided for @foodEnergyBar.
  ///
  /// In zh, this message translates to:
  /// **'能量棒'**
  String get foodEnergyBar;
}

class _SDelegate extends LocalizationsDelegate<S> {
  const _SDelegate();

  @override
  Future<S> load(Locale locale) {
    return SynchronousFuture<S>(lookupS(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_SDelegate old) => false;
}

S lookupS(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return SEn();
    case 'zh':
      return SZh();
  }

  throw FlutterError(
      'S.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
