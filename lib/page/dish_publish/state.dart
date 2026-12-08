import 'package:flutter/widgets.dart';

/// 烹饪方式 → 出成率（`cook_yield`）。
///
/// 数值抄平台口径（《接入营养数据的商家端注意事项》§4.2），商家**只选名字、
/// 不填数字**；真正的营养计算在服务端，这里只负责把选中的出成率带上去。
enum CookMethod {
  cold('凉拌 / 生食', 1.000),
  steamed('清蒸', 1.000),
  blanched('白灼', 0.950),
  stirFried('清炒 / 蒜蓉', 0.850),
  braised('红烧 / 黄焖', 0.750),
  deepFried('油炸', 0.900),
  soup('汤 / 羹', 0.980);

  const CookMethod(this.label, this.cookYield);

  /// 展示文案。
  final String label;

  /// 出成率：成品重 / 生重。
  final double cookYield;
}

/// 配方草稿行：从 `ingredient` 封闭集里选出来的配料 + 商家填的比例。
///
/// 比例是商家直接填的（合计必须 100%），写库时落成 `dish_ingredient.mass_ratio`
/// （0~1 的小数）。`ingredient_id` 是库里真实主键，商家只能选、不能新建。
class IngredientDraft {
  IngredientDraft({
    required this.ingredientId,
    required this.name,
    required double ratio,
    this.isSeasoning = false,
  })  : ratio = ratio,
        ratioController =
            TextEditingController(text: formatPercentInput(ratio));

  final String ingredientId;

  /// 展示用的英文原名（`canonical_name`）。
  final String name;

  /// 比例，0~1。
  double ratio;

  /// 表格里那一格输入框（由草稿行自己持有，随行一起销毁）。
  final TextEditingController ratioController;

  /// 油 / 盐 / 糖 / 酱油 / 蒜 这类算调味料，写 `dish_ingredient.is_seasoning`。
  final bool isSeasoning;

  void dispose() {
    ratioController.dispose();
  }
}

class DishPublishState {
  final TextEditingController nameController = TextEditingController();

  /// 价格（元）。`dish.base_price` 是 NOT NULL，不给值后端起不来。
  final TextEditingController priceController = TextEditingController();

  final TextEditingController servingController = TextEditingController();

  /// 菜名（`onChanged` 回写）。
  String name = '';

  /// 烹饪方式，默认清炒。
  CookMethod cookMethod = CookMethod.stirFried;

  /// 配料草稿，顺序即录入顺序（对应 `dish_ingredient.sort_order`）。
  final List<IngredientDraft> ingredients = <IngredientDraft>[];

  /// 正在写库，按钮转圈防重复点击。
  bool submitting = false;

  void dispose() {
    nameController.dispose();
    priceController.dispose();
    servingController.dispose();
    for (final IngredientDraft draft in ingredients) {
      draft.dispose();
    }
  }
}

/// 比例输入框里的文案：整数不带小数（25 而不是 25.0）。
String formatPercentInput(double ratio) {
  final double percent = ratio * 100;
  if ((percent - percent.roundToDouble()).abs() < 0.0001) {
    return percent.toStringAsFixed(0);
  }
  return percent.toStringAsFixed(1);
}
