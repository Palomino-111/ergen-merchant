import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../common/data/data_source/remote/recipe_remote_ds.dart';

/// 固定三餐。`offset` 与平台约定一致：第 1 天 08:00 = 28800000 毫秒，
/// 第 N 天就在这个基础上加 (N-1) 个 86400000。
enum MealSlot {
  breakfast('早餐', 28800000),
  lunch('午餐', 43200000),
  dinner('晚餐', 64800000);

  const MealSlot(this.label, this.offset);

  final String label;

  // 第 1 天的时间偏移（毫秒）
  final int offset;

  /// 第 [day] 天（从 1 开始）这一餐的 `meal.start_time`
  int startTimeOf(int day) => (day - 1) * 86400000 + offset;
}

class RecipeEditState {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController priceController = TextEditingController();

  // 吃几天，1~30
  final RxInt days = 3.obs;

  // key = '第几天-餐次下标'，value = 这一餐选的菜
  final RxMap<String, List<DishSkuOption>> picks =
      <String, List<DishSkuOption>>{}.obs;

  // 本店可售的菜，进页面时拉一次
  final RxList<DishSkuOption> skus = <DishSkuOption>[].obs;

  final RxBool loading = false.obs;
  final RxBool submitting = false.obs;

  double get price => double.tryParse(priceController.text.trim()) ?? 0;

  static String keyOf(int day, MealSlot slot) => '$day-${slot.index}';

  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    priceController.dispose();
  }
}
