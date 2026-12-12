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

  /// 本店可售的菜（只读 `dish_sku`，按 `dish.merchant_id` 过滤）。
  ///
  /// 不用服务端过滤是因为 `dish_sku` 上没有 `merchant_id`，
  /// 只能靠嵌套的 `dish` 反查；数据量只有本店几十条，客户端筛更省事。
  Future<List<DishSkuOption>> myDishSkus(String merchantId) async {
    final List<dynamic> rows = await supabase
        .from('dish_sku')
        .select('id, name, price, is_available, dish(name, merchant_id)')
        .eq('is_available', true)
        .order('name');

    return rows
        .map((dynamic e) => e as Map<String, dynamic>)
        .where((Map<String, dynamic> json) {
          final dynamic dishJson = json['dish'];
          return dishJson is Map<String, dynamic> &&
              dishJson['merchant_id'] == merchantId;
        })
        .map(DishSkuOption.fromJson)
        .toList();
  }

  /// 建一个食谱：4 层顺序写，返回 `recipe.id`。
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
          'is_available': true,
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
          'is_available': true,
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
