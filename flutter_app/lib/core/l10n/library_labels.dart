// Display labels and search for the exercise and food libraries (constants/).
// A library entry's Chinese name is its stable value: the diet log stores a food's Chinese
// name whatever the app language. Only the label shown changes with the language.
// The Chinese ARB values equal these names; test/library_labels_test.dart checks both.

import '../../constants/exercise_library.dart';
import '../../constants/food_library.dart';
import 'app_localizations.dart';

/// An exercise's name in the app language; an unknown name is shown as it is.
String exerciseLabel(S s, String name) => switch (name) {
  '卧推' => s.exerciseBenchPress,
  '哑铃卧推' => s.exerciseDumbbellBenchPress,
  '上斜卧推' => s.exerciseInclineBenchPress,
  '下斜卧推' => s.exerciseDeclineBenchPress,
  '哑铃飞鸟' => s.exerciseDumbbellFly,
  '绳索飞鸟' => s.exerciseCableFly,
  '蝴蝶机夹胸' => s.exercisePecDeckFly,
  '坐姿推胸' => s.exerciseMachineChestPress,
  '俯卧撑' => s.exercisePushUp,
  '钻石俯卧撑' => s.exerciseDiamondPushUp,
  '引体向上' => s.exercisePullUp,
  '杠铃划船' => s.exerciseBarbellRow,
  '哑铃划船' => s.exerciseDumbbellRow,
  'T杠划船' => s.exerciseTBarRow,
  '坐姿划船' => s.exerciseSeatedMachineRow,
  '高位下拉' => s.exerciseLatPulldown,
  '绳索划船' => s.exerciseSeatedCableRow,
  '直臂下压' => s.exerciseStraightArmPulldown,
  '俯身飞鸟' => s.exerciseBentOverReverseFly,
  '硬拉' => s.exerciseDeadlift,
  '深蹲' => s.exerciseSquat,
  '腿举' => s.exerciseLegPress,
  '腿屈伸' => s.exerciseLegExtension,
  '腿弯举' => s.exerciseLegCurl,
  '臀推' => s.exerciseHipThrust,
  '保加利亚深蹲' => s.exerciseBulgarianSplitSquat,
  '哑铃弓步蹲' => s.exerciseDumbbellLunge,
  '相扑深蹲' => s.exerciseSumoSquat,
  '站姿提踵' => s.exerciseStandingCalfRaise,
  '箱式深蹲' => s.exerciseBoxSquat,
  '哑铃肩推' => s.exerciseDumbbellShoulderPress,
  '杠铃推举' => s.exerciseOverheadPress,
  '坐姿推举' => s.exerciseMachineShoulderPress,
  '阿诺德推举' => s.exerciseArnoldPress,
  '侧平举' => s.exerciseLateralRaise,
  '前平举' => s.exerciseFrontRaise,
  '绳索侧平举' => s.exerciseCableLateralRaise,
  '绳索前平举' => s.exerciseCableFrontRaise,
  '俯身反飞鸟' => s.exerciseRearDeltFly,
  '直立划船' => s.exerciseUprightRow,
  '杠铃弯举' => s.exerciseBarbellCurl,
  '哑铃弯举' => s.exerciseDumbbellCurl,
  '锤式弯举' => s.exerciseHammerCurl,
  '牧师弯举' => s.exercisePreacherCurl,
  '反握弯举' => s.exerciseReverseCurl,
  '绳索弯举' => s.exerciseCableCurl,
  '窄距卧推' => s.exerciseCloseGripBenchPress,
  '双杠臂屈伸' => s.exerciseDips,
  '绳索下压' => s.exerciseTricepsPushdown,
  '哑铃臂屈伸' => s.exerciseOverheadDumbbellExtension,
  '仰卧起坐' => s.exerciseSitUp,
  '卷腹' => s.exerciseCrunch,
  '平板支撑' => s.exercisePlank,
  '俄罗斯转体' => s.exerciseRussianTwist,
  '悬挂举腿' => s.exerciseHangingLegRaise,
  '侧卷腹' => s.exerciseObliqueCrunch,
  '死虫式' => s.exerciseDeadBug,
  '超人式' => s.exerciseSuperman,
  '绳索卷腹' => s.exerciseCableCrunch,
  '腹轮' => s.exerciseAbWheelRollout,
  _ => name,
};

/// Exercise equipment in the app language.
String equipmentLabel(S s, String value) => switch (value) {
  '杠铃' => s.equipmentBarbell,
  '哑铃' => s.equipmentDumbbell,
  '自重' => s.equipmentBodyweight,
  '器械' => s.equipmentMachine,
  '绳索' => s.equipmentCable,
  _ => value,
};

/// A food's name in the app language; an unknown name is shown as it is.
String foodLabel(S s, String name) => switch (name) {
  '鸡胸肉' => s.foodChickenBreast,
  '牛肉（瘦）' => s.foodLeanBeef,
  '猪肉（瘦）' => s.foodLeanPork,
  '三文鱼' => s.foodSalmon,
  '金枪鱼罐头' => s.foodCannedTuna,
  '虾' => s.foodShrimp,
  '鸡蛋' => s.foodEgg,
  '鸡蛋白' => s.foodEggWhite,
  '清蒸鱼' => s.foodSteamedFish,
  '炸鸡胸' => s.foodFriedChickenBreast,
  '白米饭' => s.foodWhiteRice,
  '燕麦片' => s.foodOats,
  '全麦面包' => s.foodWholeWheatBread,
  '意大利面' => s.foodPasta,
  '红薯' => s.foodSweetPotato,
  '土豆' => s.foodPotato,
  '玉米' => s.foodCorn,
  '馒头' => s.foodSteamedBun,
  '米粥' => s.foodRicePorridge,
  '包子（肉）' => s.foodMeatBun,
  '饺子（猪肉白菜）' => s.foodPorkCabbageDumplings,
  '西兰花' => s.foodBroccoli,
  '菠菜' => s.foodSpinach,
  '黄瓜' => s.foodCucumber,
  '西红柿' => s.foodTomato,
  '胡萝卜' => s.foodCarrot,
  '白菜' => s.foodNapaCabbage,
  '生菜沙拉' => s.foodGreenSalad,
  '番茄炒蛋' => s.foodTomatoEggStirFry,
  '苹果' => s.foodApple,
  '香蕉' => s.foodBanana,
  '蓝莓' => s.foodBlueberries,
  '橙子' => s.foodOrange,
  '草莓' => s.foodStrawberries,
  '全脂牛奶' => s.foodWholeMilk,
  '希腊酸奶' => s.foodGreekYogurt,
  '豆浆' => s.foodSoyMilk,
  '豆腐' => s.foodTofu,
  '毛豆' => s.foodEdamame,
  '鹰嘴豆' => s.foodChickpeas,
  '杏仁' => s.foodAlmonds,
  '花生' => s.foodPeanuts,
  '橄榄油' => s.foodOliveOil,
  '乳清蛋白粉' => s.foodWheyProtein,
  '美式咖啡' => s.foodAmericano,
  '全脂拿铁' => s.foodWholeMilkLatte,
  '黑巧克力(70%)' => s.foodDarkChocolate,
  '能量棒' => s.foodEnergyBar,
  _ => name,
};

final _languages = [for (final l in S.supportedLocales) lookupS(l)];

/// Trimmed, runs of whitespace folded to one space, lower case.
String _key(String text) => text.trim().split(RegExp(r'\s+')).join(' ').toLowerCase();

/// True when [key] is part of [value] or of its label in any language.
bool _matches(String key, String value, String Function(S, String) label) =>
    value.toLowerCase().contains(key) ||
    _languages.any((s) => label(s, value).toLowerCase().contains(key));

/// Exercises whose name or equipment contains [query] in either language, whatever the
/// app language, in library order. Optional [muscleGroup] (a MuscleGroupValue) pre-filters.
List<ExerciseItem> searchExercises(String query, {String? muscleGroup}) {
  final list = muscleGroup != null ? exercisesByGroup(muscleGroup) : kExerciseLibrary;
  final key = _key(query);
  if (key.isEmpty) return list;
  return list
      .where((e) => _matches(key, e.name, exerciseLabel) ||
                    _matches(key, e.equipment, equipmentLabel))
      .toList();
}

/// Foods whose name contains [query] in either language, in library order.
List<FoodItem> searchFood(String query) {
  final key = _key(query);
  if (key.isEmpty) return kFoodLibrary;
  return kFoodLibrary.where((f) => _matches(key, f.name, foodLabel)).toList();
}

/// The library food whose Chinese name or label in either language is [typed] (trimmed,
/// spaces folded, case ignored), or null. Typing or keeping "Banana" stores 香蕉, so the
/// diet log keeps one value per food whatever the app language.
String? foodPresetFor(String typed) {
  final key = _key(typed);
  if (key.isEmpty) return null;
  for (final f in kFoodLibrary) {
    if (_key(f.name) == key || _languages.any((s) => _key(foodLabel(s, f.name)) == key)) {
      return f.name;
    }
  }
  return null;
}
