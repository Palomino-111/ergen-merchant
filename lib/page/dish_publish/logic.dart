import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import 'package:zheergen_merchant_end/common/exception/showable_exception.dart';
import 'package:zheergen_merchant_end/common/getx/controller/merchant_controller.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/toast/toast_utils.dart';

import '../../../main.dart';
import 'state.dart';

/// 新建菜品（保存后先放在「未上架」）：配料填比例 → 选烹饪方式 → 写库。
///
/// 比例由商家直接填（合计必须 100%），写库时落成 `dish_ingredient.mass_ratio`。
/// 写库顺序严格按平台文档 §3：
///   ② insert `dish`（业务字段 + `cook_yield`，**不含任何营养列**）
///   ③ insert `dish_ingredient`（N 行，`mass_ratio` 合计正好 1.0）
///   ④ insert `dish_specification` + `dish_specification_option`
///      + `dish_sku_specification`（`value` 必须是「数字+单位」）
/// 营养列（`*_per_g` / `nutrients_per_g`）由平台侧回填（文档 ⑤），前端一个数字都不写。
class DishPublishLogic extends GetxController {
  final DishPublishState state = DishPublishState();

  /// 比例合计，0~1。
  double get ratioSum => state.ingredients.fold<double>(
        0,
        (double sum, IngredientDraft draft) => sum + draft.ratio,
      );

  /// 比例合计是否正好 100%（平台文档 §2.4 的硬约束）。
  bool get ratioValid => (ratioSum - 1).abs() < 0.001;

  /// 还没分配出去的比例，0~1（用来给新加的配料预填）。
  double get ratioRemaining {
    final double left = 1 - ratioSum;
    return left < 0 ? 0 : left;
  }

  /// 一份多少克：没填就按 0 处理（只影响份量选项文案，不影响配方比例）。
  double get servingGrams =>
      double.tryParse(state.servingController.text.trim()) ?? 0;

  /// 价格（元）。
  double get basePrice =>
      double.tryParse(state.priceController.text.trim()) ?? 0;

  @override
  void onClose() {
    state.dispose();
    super.onClose();
  }

  void selectCookMethod(CookMethod method) {
    if (state.cookMethod == method) return;
    state.cookMethod = method;
    update();
  }

  /// 加一行配料；同一配料重复加会被拦下（`dish_ingredient` 主键是 (dish_id, ingredient_id)）。
  bool addIngredient(IngredientDraft draft) {
    final bool exists = state.ingredients
        .any((IngredientDraft e) => e.ingredientId == draft.ingredientId);
    if (exists) {
      showErrorToast('「${draft.name}」已经加过了，改比例就行');
      draft.dispose();
      return false;
    }
    state.ingredients.add(draft);
    update();
    return true;
  }

  void removeIngredient(int index) {
    if (index < 0 || index >= state.ingredients.length) return;
    state.ingredients.removeAt(index).dispose();
    update();
  }

  /// 表格里改比例：输入的是百分数（0~100），落成 0~1。
  void updateRatio(IngredientDraft draft, String text) {
    final double percent = double.tryParse(text.trim()) ?? 0;
    draft.ratio = (percent.clamp(0, 100)) / 100;
    update();
  }

  /// 返回第一条错误文案；全部通过返回 null。
  String? validate() {
    if (state.name.trim().isEmpty) {
      return '先给菜起个名字';
    }
    if (basePrice <= 0) {
      return '填一下价格（元），后端要求必填';
    }
    if (servingGrams <= 0) {
      return '填一下一份多少克，份量选项要用它';
    }
    if (state.ingredients.isEmpty) {
      return '至少加一样配料，不然算不出营养';
    }
    for (final IngredientDraft draft in state.ingredients) {
      if (draft.ratio <= 0) {
        return '「${draft.name}」的比例要大于 0';
      }
    }
    if (!ratioValid) {
      return '比例合计是 ${(ratioSum * 100).toStringAsFixed(1)}%，要正好 100%';
    }
    return null;
  }

  /// 组装 `dish_ingredient` 的行。
  ///
  /// 每一行先四舍五入到 6 位，最后一行用 `1 - 前面之和` 兜底，保证
  /// `mass_ratio` 合计**正好**等于 1.0（文档 §2.4 的硬约束，误差 < 0.001）。
  List<Map<String, dynamic>> _ingredientRows(String dishId) {
    final List<IngredientDraft> drafts = state.ingredients;
    final List<Map<String, dynamic>> rows = <Map<String, dynamic>>[];
    double used = 0;
    for (int i = 0; i < drafts.length; i++) {
      final bool isLast = i == drafts.length - 1;
      final double ratio = isLast
          ? double.parse((1 - used).toStringAsFixed(6))
          : double.parse(drafts[i].ratio.toStringAsFixed(6));
      if (!isLast) used += ratio;
      rows.add(<String, dynamic>{
        'dish_id': dishId,
        'ingredient_id': drafts[i].ingredientId,
        'mass_ratio': ratio,
        'is_seasoning': drafts[i].isSeasoning,
        'sort_order': i,
      });
    }
    return rows;
  }

  /// `dish_specification_option.value` 必须是「数字 + 单位」，
  /// 写成「标准份」这类文案顾客端解析不出克数，该菜会永远显示「—」。
  String _gramLabel(double grams) => '${_gramNumber(grams)}克';

  /// 克数的纯数字部分：整数不带小数点，非整数留 1 位。
  String _gramNumber(double grams) => grams == grams.roundToDouble()
      ? grams.toStringAsFixed(0)
      : grams.toStringAsFixed(1);

  /// 出错时告诉用户卡在哪张表。
  String _stageLabel(String stage) {
    switch (stage) {
      case 'dish':
        return '建菜失败';
      case 'dish_ingredient':
        return '配方写入失败';
      case 'dish_specification':
      case 'dish_specification_option':
        return '份量写入失败';
      case 'dish_sku':
        return '卖品写入失败';
      case 'dish_sku_specification':
        return '份量关联失败';
      default:
        return '保存菜品失败';
    }
  }

  /// 保存菜品（默认未上架）：先写 `dish` 拿 id，再写 `dish_ingredient`。
  ///
  /// 不写任何营养列——`dish.calories_per_g` 等由平台侧计算回填，商家端只负责
  /// 把「配料 + 比例 + 出成率」写对。
  Future<void> submit() async {
    if (state.submitting) return;

    final String? error = validate();
    if (error != null) {
      showErrorToast(error);
      return;
    }

    final String? merchantId = MerchantController.to.merchant.value?.id;
    if (merchantId == null) {
      showErrorToast('店铺信息还没加载好，稍后再试');
      return;
    }

    state.submitting = true;
    update();

    // 出错时报清楚是哪一步挂的：建菜 / 写配方。
    String stage = 'dish';
    try {
      final Map<String, dynamic> dishPayload = <String, dynamic>{
        'merchant_id': merchantId,
        'name': state.name.trim(),
        'base_price': basePrice,
        'cook_yield': state.cookMethod.cookYield,
        // 新菜先落「未上架」，之后在菜品列表里手动上架，顾客才能看到。
        'is_available': false,
      };
      print('submit dish, payload, $dishPayload');

      final Map<String, dynamic> dishRow =
          await supabase.from('dish').insert(dishPayload).select('id').single();

      final String dishId = dishRow['id'] as String;
      stage = 'dish_ingredient';
      final List<Map<String, dynamic>> rows = _ingredientRows(dishId);
      print('submit dish, ingredient rows, $rows');
      await supabase.from('dish_ingredient').insert(rows);

      // ④ 份量三表：分类 1 行 → 选项 1 行 → SKU 关联。
      stage = 'dish_specification';
      final Map<String, dynamic> specRow = await supabase
          .from('dish_specification')
          .insert(<String, dynamic>{
            'dish_id': dishId,
            'name': '份量',
            'is_multiple': false,
            'additional_price': 0,
          })
          .select('id')
          .single();
      final String specificationId = specRow['id'] as String;

      stage = 'dish_specification_option';
      final Map<String, dynamic> optionRow = await supabase
          .from('dish_specification_option')
          .insert(<String, dynamic>{
            'dish_specification_id': specificationId,
            'value': _gramLabel(servingGrams),
            'sort_order': 0,
          })
          .select('id')
          .single();
      final String optionId = optionRow['id'] as String;

      // 一份量档位对应一条 `dish_sku`（现有数据里是「菜名-300g / SKU-300」这种），
      // 再把 SKU 和份量选项关联起来。
      stage = 'dish_sku';
      final String gramText = _gramNumber(servingGrams);
      final Map<String, dynamic> skuRow = await supabase
          .from('dish_sku')
          .insert(<String, dynamic>{
            'dish_id': dishId,
            'name': '${state.name.trim()}-${gramText}g',
            'sku_code': 'SKU-$gramText',
            'price': basePrice,
            'sales_volume': 0,
            // 售卖档和菜品主表一起进「未上架」，列表里审核后再手动上架。
            'is_available': false,
            'sort_order': 0,
          })
          .select('id')
          .single();
      final String skuId = skuRow['id'] as String;

      stage = 'dish_sku_specification';
      await supabase.from('dish_sku_specification').insert(<String, dynamic>{
        'sku_id': skuId,
        'specification_option_id': optionId,
      });

      print('submit dish, ok, dish_id=$dishId, rows=${rows.length}');

      state.submitting = false;
      update();
      showSuccessToast(
        '菜品已保存到「未上架」',
        subtitle: '去菜品列表手动上架后，顾客才能看到',
      );
      Get.back();
    } on PostgrestException catch (e) {
      state.submitting = false;
      update();
      print('submit dish, stage=$stage, postgrest, code=${e.code}, '
          'message=${e.message}, details=${e.details}, hint=${e.hint}');
      showErrorToast(
        _stageLabel(stage),
        subtitle: '${e.code ?? '-'} · ${e.message}',
      );
    } on ShowableException catch (e) {
      state.submitting = false;
      update();
      showErrorToast(e.message);
    } catch (e, st) {
      print('submit dish, stage=$stage, fail, $e, $st');
      state.submitting = false;
      update();
      showErrorToast(
        '保存菜品失败',
        subtitle: 'stage=$stage · ${e.runtimeType}',
      );
    }
  }
}
