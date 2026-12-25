import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../../../main.dart';

/// 一天有多少毫秒。`meal.start_time` 用「从 0 开始的毫秒偏移」同时表达
/// 「第几天 + 几点」，约定见 `lib/common/models/meal.dart` 的注释：
///   28800000    = 第 1 天 08:00
///   115200000   = 第 2 天 08:00（= 28800000 + 86400000）
const int kDayMilliseconds = 86400000;

/// 可售的菜（`dish_sku`）：食谱里选的不是 `dish`，是这道菜的某个份量档。
class DishSkuOption {
  // `meal_dish.dish_sku_id`
  final String id;

  // 展示名，形如「西红柿炒鸡蛋-300g」
  final String name;

  // 售价
  final double? price;

  // 所属菜名（`dish.name`），用于在冲突时区分
  final String? dishName;

  DishSkuOption({
    required this.id,
    required this.name,
    this.price,
    this.dishName,
  });

  factory DishSkuOption.fromJson(Map<String, dynamic> json) {
    final dynamic dishJson = json['dish'];
    return DishSkuOption(
      id: json['id'] as String,
      name: (json['name'] ?? '') as String,
      price: json['price'] == null ? null : double.tryParse('${json['price']}'),
      dishName:
          dishJson is Map<String, dynamic> ? dishJson['name'] as String? : null,
    );
  }
}

/// 食谱列表里的一张卡。
class RecipeCard {
  final String id;
  final String name;
  final String? description;
  final double? price;
  final bool isAvailable;

  // 吃几天（由 meal 的最大 start_time 反推）
  final int days;

  RecipeCard({
    required this.id,
    required this.name,
    this.description,
    this.price,
    required this.isAvailable,
    required this.days,
  });
}

/// 保存食谱时每一餐要写的数据。
class MealPlanDraft {
  // `meal.name`，如「早餐」
  final String name;

  // `meal.start_time`：第几天 + 几点
  final int startTime;

  // 这一餐吃哪几个 `dish_sku`，按列表顺序写 `sort_order`
  final List<String> dishSkuIds;

  MealPlanDraft({
    required this.name,
    required this.startTime,
    required this.dishSkuIds,
  });
}

/// 食谱（`recipe`）→ 售卖档（`recipe_sku`）→ 餐次（`meal`）→ 这一餐的菜（`meal_dish`）。
///
/// 链路是四层，保存时只能一层一层插、每层拿 id 再挂下一层——PostgREST
/// 单请求没有跨表事务，中途失败会留下半截数据，所以每一步都单独抛错，
/// 由调用方决定怎么提示。
class RecipeRemoteDs {
  /// 我店里的食谱，带上每一餐的 `start_time` 用来算天数。
  Future<List<RecipeCard>> myRecipes(String merchantId) async {
    final List<dynamic> rows = await supabase
        .from('recipe')
        .select('id, name, description, price, is_available, '
            'recipe_sku(meal(start_time))')
        .eq('merchant_id', merchantId)
        .order('created_at', ascending: false);

    return rows.map((dynamic e) {
      final Map<String, dynamic> json = e as Map<String, dynamic>;
      return RecipeCard(
        id: json['id'] as String,
        name: (json['name'] ?? '') as String,
        description: json['description'] as String?,
        price:
            json['price'] == null ? null : double.tryParse('${json['price']}'),
        isAvailable: (json['is_available'] ?? true) as bool,
        days: _daysOf(json['recipe_sku']),
      );
    }).toList();
  }

  /// 本店可售的菜（`dish_sku` 和所属 `dish` 都必须是已上架）。
  ///
  /// 不用服务端过滤是因为 `dish_sku` 上没有 `merchant_id`，
  /// 只能靠嵌套的 `dish` 反查；数据量只有本店几十条，客户端筛更省事。
  Future<List<DishSkuOption>> myDishSkus(String merchantId) async {
    final List<dynamic> rows = await supabase
        .from('dish_sku')
        .select('id, name, price, is_available, '
            'dish(name, merchant_id, is_available)')
        .eq('is_available', true)
        .order('name');

    return rows
        .map((dynamic e) => e as Map<String, dynamic>)
        .where((Map<String, dynamic> json) {
          final dynamic dishJson = json['dish'];
          return dishJson is Map<String, dynamic> &&
              dishJson['merchant_id'] == merchantId &&
              dishJson['is_available'] == true;
        })
        .map(DishSkuOption.fromJson)
        .toList();
  }

  /// 建一个食谱：4 层顺序写，返回 `recipe.id`。
  ///
  /// 新食谱默认未上架：`recipe` 和 `recipe_sku` 的 `is_available` 都是 false，
  /// 商家在列表里手动上架后顾客才能看到、购买。
  Future<String> createRecipe({
    required String merchantId,
    required String name,
    String? description,
    required double price,
    required int days,
    required List<MealPlanDraft> plans,
  }) async {
    // `recipe` 上除了名字价格还有一堆展示字段（covers/tags/effect 等），
    // 库里都可能带 NOT NULL 约束，这里全部给空值，避免逐列踩雷。
    final Map<String, dynamic> recipeRow = await supabase
        .from('recipe')
        .insert(<String, dynamic>{
          'merchant_id': merchantId,
          'name': name,
          'description': description,
          'price': price,
          'cycle': days,
          'user_count': 1,
          'covers': <dynamic>[],
          'tags': <dynamic>[],
          'suitable_for': <dynamic>[],
          'not_suitable_for': <dynamic>[],
          'parameters': <String, dynamic>{},
          'is_available': false,
        })
        .select('id')
        .single();
    final String recipeId = recipeRow['id'] as String;

    // 一个食谱至少要有一个售卖档，顾客买的是 recipe_sku。
    //
    // `sku_code` 在库里是必填的（老数据形如 `SKU-1500`，按卡路里档位命名），
    // 这里暂时没有卡路里档位的概念，用 recipe.id 前 8 位拼一个唯一编码，
    // 至少不会和别的食谱撞。
    final Map<String, dynamic> skuRow = await supabase
        .from('recipe_sku')
        .insert(<String, dynamic>{
          'recipe_id': recipeId,
          'name': name,
          'sku_code': 'RSKU-${recipeId.substring(0, 8)}',
          'price': price,
          'stock': 100,
          'sort_order': 0,
          'is_available': false,
        })
        .select('id')
        .single();
    final String recipeSkuId = skuRow['id'] as String;

    for (final MealPlanDraft plan in plans) {
      final Map<String, dynamic> mealRow = await supabase
          .from('meal')
          .insert(<String, dynamic>{
            'recipe_sku_id': recipeSkuId,
            'name': plan.name,
            'start_time': plan.startTime,
          })
          .select('id')
          .single();
      final String mealId = mealRow['id'] as String;

      if (plan.dishSkuIds.isEmpty) continue;

      await supabase.from('meal_dish').insert(<Map<String, dynamic>>[
        for (int i = 0; i < plan.dishSkuIds.length; i++)
          <String, dynamic>{
            'meal_id': mealId,
            'dish_sku_id': plan.dishSkuIds[i],
            'sort_order': i,
          },
      ]);
    }

    return recipeId;
  }

  /// 批量把本店的食谱及其售卖档置为上架 / 下架（`is_available`）。
  ///
  /// 只改 [recipeIds] 里的食谱，并带上 `merchant_id` 限制；更新后核对行数，
  /// 少改了（权限不足 / 不属于本店）就抛 [StateError]，不静默当成功。
  ///
  /// 上下架分两步写，没有跨表事务：
  /// - 上架时先改售卖档、最后改食谱，中途失败顾客也看不到；
  /// - 下架时先改食谱、最后改售卖档，中途失败顾客也看不到。
  Future<void> setRecipesAvailable({
    required String merchantId,
    required List<String> recipeIds,
    required bool available,
  }) async {
    if (recipeIds.isEmpty) return;

    Future<void> updateSkus() async {
      final List<dynamic> skuRows = await supabase
          .from('recipe_sku')
          .select('id')
          .inFilter('recipe_id', recipeIds);
      final List<String> skuIds = skuRows
          .map((dynamic e) => (e as Map<String, dynamic>)['id'] as String)
          .toList();
      if (skuIds.isEmpty) {
        throw StateError('这些食谱还没有可售的售卖档，请稍后再试');
      }
      final List<dynamic> updatedSkus = await supabase
          .from('recipe_sku')
          .update(<String, dynamic>{'is_available': available})
          .inFilter('id', skuIds)
          .select('id');
      if (updatedSkus.length != skuIds.length) {
        throw StateError(available ? '食谱的售卖档没有全部上架，请重试' : '食谱的售卖档没有全部下架，请重试');
      }
    }

    Future<void> updateRecipes() async {
      final List<dynamic> updated = await supabase
          .from('recipe')
          .update(<String, dynamic>{'is_available': available})
          .inFilter('id', recipeIds)
          .eq('merchant_id', merchantId)
          .select('id');
      if (updated.length != recipeIds.length) {
        throw StateError('食谱不存在、不属于当前店铺，或没有修改权限');
      }
    }

    if (available) {
      await updateSkus();
      await updateRecipes();
    } else {
      await updateRecipes();
      await updateSkus();
    }
  }

  /// 彻底删除一个「未上架」的食谱，连同售卖档、餐次、规格等子数据。
  ///
  /// 已上架的不能直接删：界面会禁用删除按钮，这里再兜底要求先下架。
  /// 有历史订单（`recipe_order`）或配送记录（`meal_delivery_order`）的食谱
  /// 不删，抛 [StateError] 告诉商家只能保持下架。
  ///
  /// 不假设数据库一定配置了 ON DELETE CASCADE：先尝试只删主表（配了级联就是
  /// 一步原子删除）；被外键拦住时再按「叶子 → 根」手工清理子表。手工清理前
  /// 先核对有没有历史订单 / 配送记录；查询本身失败也按有历史处理，宁可不删。
  Future<void> deleteUnlistedRecipe({
    required String merchantId,
    required String recipeId,
  }) async {
    final Map<String, dynamic>? recipe = await supabase
        .from('recipe')
        .select('id, is_available')
        .eq('id', recipeId)
        .eq('merchant_id', merchantId)
        .maybeSingle();
    if (recipe == null) {
      throw StateError('食谱不存在，或不属于当前店铺');
    }
    if (recipe['is_available'] == true) {
      throw StateError('已上架的食谱需先下架后才能删除');
    }

    // 1. 先尝试只删主表：数据库若配置了级联删除，这一步就是原子的。
    try {
      final List<dynamic> deleted = await supabase
          .from('recipe')
          .delete()
          .eq('id', recipeId)
          .eq('merchant_id', merchantId)
          .eq('is_available', false)
          .select('id');
      if (deleted.isEmpty) {
        throw StateError('食谱没有删除成功，可能没有删除权限');
      }
      return;
    } on PostgrestException catch (e) {
      if (e.code != '23503') rethrow;
      final String ref = '${e.message} ${e.details} ${e.hint}';
      if (ref.contains('recipe_order') || ref.contains('meal_delivery_order')) {
        throw StateError('这个食谱有历史订单或配送记录，不能删除，只能保持下架');
      }
      // 只是子表没配级联：走下面的手工清理。
    }

    // 先查清楚子数据 id；meal 用于核对配送记录，避免删到一半被外键拦住。
    final List<dynamic> skuRows = await supabase
        .from('recipe_sku')
        .select('id')
        .eq('recipe_id', recipeId);
    final List<String> skuIds = skuRows
        .map((dynamic e) => (e as Map<String, dynamic>)['id'] as String)
        .toList();
    final List<dynamic> mealRows = skuIds.isEmpty
        ? <dynamic>[]
        : await supabase
            .from('meal')
            .select('id')
            .inFilter('recipe_sku_id', skuIds);
    final List<String> mealIds = mealRows
        .map((dynamic e) => (e as Map<String, dynamic>)['id'] as String)
        .toList();

    final bool hasHistory = await _hasRecipeHistory(
      merchantId: merchantId,
      skuIds: skuIds,
      mealIds: mealIds,
    );
    if (hasHistory) {
      throw StateError('这个食谱有历史订单或配送记录，不能删除，只能保持下架');
    }

    // 2. 从叶子往根删：meal_dish → meal；规格选项 → 规格；售卖档 → 主表。
    if (mealIds.isNotEmpty) {
      await supabase.from('meal_dish').delete().inFilter('meal_id', mealIds);
      await supabase.from('meal').delete().inFilter('id', mealIds);
    }

    final List<dynamic> specRows = await supabase
        .from('recipe_specification')
        .select('id')
        .eq('recipe_id', recipeId);
    final List<String> specIds = specRows
        .map((dynamic e) => (e as Map<String, dynamic>)['id'] as String)
        .toList();
    if (specIds.isNotEmpty) {
      final List<dynamic> optionRows = await supabase
          .from('recipe_specification_option')
          .select('id')
          .inFilter('recipe_specification_id', specIds);
      final List<String> optionIds = optionRows
          .map((dynamic e) => (e as Map<String, dynamic>)['id'] as String)
          .toList();
      if (optionIds.isNotEmpty) {
        await supabase
            .from('recipe_sku_specification')
            .delete()
            .inFilter('specification_option_id', optionIds);
      }
      await supabase
          .from('recipe_specification_option')
          .delete()
          .inFilter('recipe_specification_id', specIds);
      await supabase
          .from('recipe_specification')
          .delete()
          .eq('recipe_id', recipeId);
    }

    if (skuIds.isNotEmpty) {
      await supabase
          .from('recipe_sku_specification')
          .delete()
          .inFilter('sku_id', skuIds);
      await supabase.from('recipe_sku').delete().inFilter('id', skuIds);
    }

    final List<dynamic> deleted = await supabase
        .from('recipe')
        .delete()
        .eq('id', recipeId)
        .eq('merchant_id', merchantId)
        .eq('is_available', false)
        .select('id');
    if (deleted.isEmpty) {
      throw StateError('食谱没有删除成功，可能没有删除权限');
    }
  }

  /// 查这个食谱是否还被订单 / 配送记录引用。
  ///
  /// 查询报错（例如没权限看订单表）时也按「有历史」处理，宁可保留数据也不硬删。
  Future<bool> _hasRecipeHistory({
    required String merchantId,
    required List<String> skuIds,
    required List<String> mealIds,
  }) async {
    try {
      if (skuIds.isNotEmpty) {
        final List<dynamic> orders = await supabase
            .from('recipe_order')
            .select('id')
            .inFilter('recipe_sku_id', skuIds)
            .limit(1);
        if (orders.isNotEmpty) return true;
      }
      if (mealIds.isNotEmpty) {
        final List<dynamic> deliveries = await supabase
            .from('meal_delivery_order')
            .select('id')
            .eq('merchant_id', merchantId)
            .inFilter('meal_id', mealIds)
            .limit(1);
        if (deliveries.isNotEmpty) return true;
      }
      return false;
    } on PostgrestException {
      return true;
    }
  }

  /// 从 `recipe_sku(meal(start_time))` 里算出「吃几天」。
  static int _daysOf(dynamic recipeSkus) {
    if (recipeSkus is! List) return 0;
    int maxStart = 0;
    for (final dynamic sku in recipeSkus) {
      if (sku is! Map<String, dynamic>) continue;
      final dynamic meals = sku['meal'];
      if (meals is! List) continue;
      for (final dynamic meal in meals) {
        if (meal is! Map<String, dynamic>) continue;
        final int start = (meal['start_time'] as num?)?.toInt() ?? 0;
        if (start > maxStart) maxStart = start;
      }
    }
    return maxStart ~/ kDayMilliseconds + 1;
  }
}
