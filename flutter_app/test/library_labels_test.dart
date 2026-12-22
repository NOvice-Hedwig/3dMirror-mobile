// Batch 6 (§8.2 #9): exercise and food library names in both languages. The Chinese names
// stay the stored values; search works in either language; a typed food label stores the
// Chinese name.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mirror_3d/constants/exercise_library.dart';
import 'package:mirror_3d/constants/food_library.dart';
import 'package:mirror_3d/core/l10n/app_localizations.dart';
import 'package:mirror_3d/core/l10n/library_labels.dart';
import 'package:mirror_3d/models/log_values.dart';

final _zh = lookupS(const Locale('zh'));
final _en = lookupS(const Locale('en'));
final _cjk = RegExp(r'[　-〿一-鿿＀-￯]');

List<String> _names(List<ExerciseItem> items) => [for (final e in items) e.name];

void main() {
  group('labels', () {
    test('every exercise: the Chinese label is the stored name; English is unique', () {
      expect(kExerciseLibrary, hasLength(60));
      final en = <String>{};
      for (final e in kExerciseLibrary) {
        expect(exerciseLabel(_zh, e.name), e.name);
        final label = exerciseLabel(_en, e.name);
        expect(label, isNot(e.name), reason: e.name);
        expect(_cjk.hasMatch(label), isFalse, reason: label);
        expect(en.add(label.toLowerCase()), isTrue, reason: 'duplicate: $label');
        expect(MuscleGroupValue.all, contains(e.group));
      }
    });

    test('every equipment value has a label in both languages', () {
      final values = {for (final e in kExerciseLibrary) e.equipment};
      expect(values, hasLength(5));
      for (final v in values) {
        expect(equipmentLabel(_zh, v), v);
        expect(_cjk.hasMatch(equipmentLabel(_en, v)), isFalse, reason: v);
      }
      expect(equipmentLabel(_en, '杠铃'), 'Barbell');
      expect(equipmentLabel(_en, '自重'), 'Bodyweight');
    });

    test('every food: the Chinese label is the stored name; English is unique', () {
      expect(kFoodLibrary, hasLength(48));
      final en = <String>{};
      for (final f in kFoodLibrary) {
        expect(foodLabel(_zh, f.name), f.name);
        final label = foodLabel(_en, f.name);
        expect(label, isNot(f.name), reason: f.name);
        expect(_cjk.hasMatch(label), isFalse, reason: label);
        expect(en.add(label.toLowerCase()), isTrue, reason: 'duplicate: $label');
      }
    });

    test('approved names for entries that were ambiguous', () {
      expect(exerciseLabel(_en, '俯身飞鸟'), 'Bent-over reverse fly');
      expect(exerciseLabel(_en, '俯身反飞鸟'), 'Rear delt fly');
      expect(exerciseLabel(_en, '绳索划船'), 'Seated cable row');
      expect(exerciseLabel(_en, '坐姿划船'), 'Seated machine row');
      expect(exerciseLabel(_en, '哑铃臂屈伸'), 'Overhead dumbbell extension');
      expect(foodLabel(_en, '燕麦片'), 'Oats');
      expect(foodLabel(_en, '豆浆'), 'Soy milk (unsweetened)');
      expect(foodLabel(_en, '饺子（猪肉白菜）'), 'Pork & cabbage dumplings');
      expect(foodLabel(_en, '黑巧克力(70%)'), 'Dark chocolate (70%)');
    });

    test('an unknown name is shown as it is', () {
      expect(exerciseLabel(_en, '自创动作'), '自创动作');
      expect(foodLabel(_en, 'Glutamine bar'), 'Glutamine bar');
      expect(equipmentLabel(_en, '壶铃'), '壶铃');
    });
  });

  group('exercise search, in either language', () {
    const squats = ['深蹲', '保加利亚深蹲', '相扑深蹲', '箱式深蹲'];

    test('English and Chinese queries find the same exercises', () {
      expect(_names(searchExercises('squat')), squats);
      expect(_names(searchExercises('深蹲')), squats);
      expect(_names(searchExercises('  SQUAT ')), squats);
    });

    test('equipment in either language', () {
      final barbell = _names(kExerciseLibrary.where((e) => e.equipment == '杠铃').toList());
      expect(_names(searchExercises('barbell')), containsAll(barbell));
      expect(_names(searchExercises('杠铃')), containsAll(barbell));
      expect(_names(searchExercises('cable')),
          containsAll(kExerciseLibrary.where((e) => e.equipment == '绳索').map((e) => e.name)));
    });

    test('spaces are folded and the muscle group still filters', () {
      expect(_names(searchExercises('dumbbell   bench')), ['哑铃卧推']);
      expect(searchExercises('squat', muscleGroup: MuscleGroupValue.chest), isEmpty);
      expect(_names(searchExercises('row', muscleGroup: MuscleGroupValue.shoulders)), ['直立划船']);
    });

    test('an empty query keeps the library order', () {
      expect(searchExercises(''), kExerciseLibrary);
      expect(searchExercises('  ', muscleGroup: MuscleGroupValue.back),
          exercisesByGroup(MuscleGroupValue.back));
      expect(exercisesByGroup(MuscleGroupValue.back).first.name, '引体向上');
    });
  });

  group('food search, in either language', () {
    List<String> names(List<FoodItem> l) => [for (final f in l) f.name];

    test('English and Chinese queries', () {
      expect(names(searchFood('chicken')), ['鸡胸肉', '炸鸡胸']);
      expect(names(searchFood('鸡')), ['鸡胸肉', '鸡蛋', '鸡蛋白', '炸鸡胸']);
      expect(names(searchFood('MILK')), ['全脂牛奶', '豆浆', '全脂拿铁']);
      expect(names(searchFood('congee')), ['米粥']);
    });

    test('an empty query gives the whole library in order', () {
      expect(searchFood(''), kFoodLibrary);
      expect(searchFood('zzz'), isEmpty);
    });
  });

  group('typed food names store the Chinese name', () {
    test('a label in either language, any case and spacing', () {
      expect(foodPresetFor('banana '), '香蕉');
      expect(foodPresetFor('BANANA'), '香蕉');
      expect(foodPresetFor(' 香蕉 '), '香蕉');
      expect(foodPresetFor('chicken   breast'), '鸡胸肉');
      expect(foodPresetFor('beef (lean)'), '牛肉（瘦）');
      expect(foodPresetFor('牛肉（瘦）'), '牛肉（瘦）');
    });

    test('every food is found by its name and both labels', () {
      for (final f in kFoodLibrary) {
        expect(foodPresetFor(f.name), f.name);
        expect(foodPresetFor(foodLabel(_en, f.name).toUpperCase()), f.name);
      }
    });

    test('anything else stays as typed', () {
      expect(foodPresetFor('Chicken breast, grilled'), isNull);
      expect(foodPresetFor('Soy milk'), isNull);    // the label is "Soy milk (unsweetened)"
      expect(foodPresetFor('chicken'), isNull);
      expect(foodPresetFor(''), isNull);
      expect(foodPresetFor('   '), isNull);
    });
  });
}
