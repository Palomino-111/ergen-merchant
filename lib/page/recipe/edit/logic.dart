import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import 'package:zheergen_merchant_end/common/data/data_source/remote/recipe_remote_ds.dart';
import 'package:zheergen_merchant_end/common/getx/controller/merchant_controller.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/toast/toast_utils.dart';

import 'state.dart';

class RecipeEditLogic extends GetxController {
  final RecipeEditState state = RecipeEditState();

  final RecipeRemoteDs _ds = RecipeRemoteDs();

  @override
  void onInit() {
    super.onInit();
    _loadSkus();
  }

  @override
  void onClose() {
    state.dispose();
    super.onClose();
  }

  Future<void> _loadSkus() async {
    final String? merchantId = MerchantController.to.merchant.value?.id;
    if (merchantId == null || merchantId.isEmpty) return;

    state.loading.value = true;
    try {
      state.skus.value = await _ds.myDishSkus(merchantId);
    } on PostgrestException catch (e) {
      showErrorToast('菜品加载失败', subtitle: '${e.code} · ${e.message}');
    } catch (e, st) {
      print('load dish_sku, fail, $e, $st');
      showErrorToast('菜品加载失败，检查一下网络');
    } finally {
      state.loading.value = false;
    }
  }

  /// 本店一个可售的菜都没有时，选菜弹窗没法给东西，先说清楚下一步。
  void showNeedDishesToast() {
    showErrorToast(
      '还没有上架的菜品',
      subtitle: '先到「菜品」新建并上架一道菜，再回来配食谱',
    );
  }

  List<DishSkuOption> picksOf(int day, MealSlot slot) =>
      state.picks[RecipeEditState.keyOf(day, slot)] ?? const <DishSkuOption>[];

  void setPicks(int day, MealSlot slot, List<DishSkuOption> value) {
    state.picks[RecipeEditState.keyOf(day, slot)] = value;
    state.picks.refresh();
  }

  /// 天数只能 1~30：超过 30 天就是月卡了，meal 行数会到 90 条，
  /// 一次提交的网络请求条数也跟着涨，先卡住上限。
  void setDays(int value) {
    final int next = value.clamp(1, 30);
    state.days.value = next;
  }

  /// 30 天 × 3 餐手点一遍不现实，按第 1 天复制是唯一的省事办法。
  void copyFirstDayToAll() {
    for (int day = 2; day <= state.days.value; day++) {
      for (final MealSlot slot in MealSlot.values) {
        setPicks(day, slot, picksOf(1, slot));
      }
    }
    showSuccessToast('已按第 1 天复制', subtitle: '之后可以单独改某一天');
  }

  int get _filledMeals {
    int count = 0;
    for (int day = 1; day <= state.days.value; day++) {
      for (final MealSlot slot in MealSlot.values) {
        if (picksOf(day, slot).isNotEmpty) count++;
      }
    }
    return count;
  }

  String? validate() {
    if (state.nameController.text.trim().isEmpty) {
      return '先给食谱起个名字';
    }
    if (state.price <= 0) {
      return '填一下价格（元）';
    }
    for (int day = 1; day <= state.days.value; day++) {
      for (final MealSlot slot in MealSlot.values) {
        if (picksOf(day, slot).isEmpty) {
          return '第 $day 天${slot.label}还没选菜';
        }
      }
    }
    if (_filledMeals == 0) {
      return '至少给一餐选个菜';
    }
    return null;
  }

  Future<void> submit() async {
    if (state.submitting.value) return;

    final String? error = validate();
    if (error != null) {
      showErrorToast(error);
      return;
    }

    final String? merchantId = MerchantController.to.merchant.value?.id;
    if (merchantId == null || merchantId.isEmpty) {
      showErrorToast('店铺信息还没加载好，稍后再试');
      return;
    }

    final List<MealPlanDraft> plans = <MealPlanDraft>[
      for (int day = 1; day <= state.days.value; day++)
        for (final MealSlot slot in MealSlot.values)
          MealPlanDraft(
            name: slot.label,
            startTime: slot.startTimeOf(day),
            dishSkuIds: picksOf(day, slot)
                .map((DishSkuOption option) => option.id)
                .toList(),
          ),
    ];

    state.submitting.value = true;
    try {
      final String recipeId = await _ds.createRecipe(
        merchantId: merchantId,
        name: state.nameController.text.trim(),
        description: state.descriptionController.text.trim().isEmpty
            ? null
            : state.descriptionController.text.trim(),
        price: state.price,
        days: state.days.value,
        plans: plans,
      );
      print('create recipe, ok, recipe_id=$recipeId, meals=${plans.length}');
      showSuccessToast('食谱已保存到「未上架」', subtitle: '去食谱列表手动上架后，顾客才能看到');
      Get.back();
    } on PostgrestException catch (e) {
      print('create recipe, postgrest, code=${e.code}, message=${e.message}, '
          'details=${e.details}, hint=${e.hint}');
      showErrorToast('食谱保存失败', subtitle: '${e.code} · ${e.message}');
    } catch (e, st) {
      print('create recipe, fail, $e, $st');
      showErrorToast('食谱保存失败，检查一下网络');
    } finally {
      state.submitting.value = false;
    }
  }
}
