import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../../../main.dart';

/// 菜品列表里一个售卖档（`dish_sku`），只带列表展示需要的字段。
class DishSkuBrief {
  /// `dish_sku.id`（`meal_dish.dish_sku_id` 引用的就是它）。
  final String id;

  /// 展示名，形如「西红柿炒蛋-300g」。
  final String name;

  /// 售价。
  final double? price;

  /// 售卖档自己的上下架状态。
  final bool isAvailable;

  /// `dish_sku.sort_order`，排序用。
  final int sortOrder;

  DishSkuBrief({
    required this.id,
    required this.name,
    this.price,
    required this.isAvailable,
    required this.sortOrder,
  });

  factory DishSkuBrief.fromJson(Map<String, dynamic> json) {
    return DishSkuBrief(
      id: json['id'] as String,
      name: (json['name'] ?? '') as String,
      price: json['price'] == null ? null : double.tryParse('${json['price']}'),
      isAvailable: (json['is_available'] ?? true) as bool,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

/// 菜品列表里的一张卡。
class DishCard {
  final String id;
  final String name;
  final String? description;
  final double? basePrice;
  final bool isAvailable;

  /// 这道菜下面的售卖档（`dish_sku`）。
  final List<DishSkuBrief> skus;

  DishCard({
    required this.id,
    required this.name,
    this.description,
    this.basePrice,
    required this.isAvailable,
    required this.skus,
  });

  factory DishCard.fromJson(Map<String, dynamic> json) {
    final dynamic skuJson = json['dish_sku'];
    final List<DishSkuBrief> skus = skuJson is List
        ? skuJson
            .map(
                (dynamic e) => DishSkuBrief.fromJson(e as Map<String, dynamic>))
            .toList()
        : <DishSkuBrief>[];
    // 接口返回的嵌套数组没有顺序保证，按 sort_order 排一下；
    // 同一顺序再按名字兜底，保证每次刷新展示稳定。
    skus.sort((DishSkuBrief a, DishSkuBrief b) {
      final int byOrder = a.sortOrder.compareTo(b.sortOrder);
      return byOrder != 0 ? byOrder : a.name.compareTo(b.name);
    });

    return DishCard(
      id: json['id'] as String,
      name: (json['name'] ?? '') as String,
      description: json['description'] as String?,
      basePrice: json['base_price'] == null
          ? null
          : double.tryParse('${json['base_price']}'),
      isAvailable: (json['is_available'] ?? true) as bool,
      skus: skus,
    );
  }
}

/// 菜品（`dish`）→ 售卖档（`dish_sku`）→ 规格（`dish_specification`）→
/// 规格选项（`dish_specification_option`）→ SKU 规格关联
/// （`dish_sku_specification`），另带配料（`dish_ingredient`）。
///
/// 上下架和删除的逻辑与 `RecipeRemoteDs` 对齐：
/// - 上下架同时改 `dish` 和其下所有 `dish_sku`；上架时先改售卖档、下架时
///   先改主表，中途失败顾客也看不到「能买但列表里没有」的半截状态；
/// - 只有未上架的菜品可以删；
/// - 还在食谱 `meal_dish` 里被引用的菜品不删，只能保持下架。
class DishRemoteDs {
  /// 该菜品还在食谱里使用时给商家看的提示。
  static const String _usedInRecipeMessage = '这个菜品还在食谱里使用，不能删除，只能保持下架';

  /// 我店里的菜品，连同每个售卖档的展示信息。
  Future<List<DishCard>> myDishes(String merchantId) async {
    final List<dynamic> rows = await supabase
        .from('dish')
        .select('id, name, description, base_price, is_available, '
            'dish_sku(id, name, price, sort_order, is_available)')
        .eq('merchant_id', merchantId)
        .order('created_at', ascending: false);

    return rows
        .map((dynamic e) => DishCard.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// 批量把本店的菜品及其售卖档置为上架 / 下架（`is_available`）。
  ///
  /// 只改 [dishIds] 里的菜品，并带上 `merchant_id` 限制；更新后核对行数，
  /// 少改了（权限不足 / 不属于本店）就抛 [StateError]，不静默当成功。
  ///
  /// 上下架分两步写，没有跨表事务：
  /// - 上架时先改售卖档、最后改菜品，中途失败顾客也看不到；
  /// - 下架时先改菜品、最后改售卖档，中途失败顾客也看不到。
  Future<void> setDishesAvailable({
    required String merchantId,
    required List<String> dishIds,
    required bool available,
  }) async {
    if (dishIds.isEmpty) return;

    Future<void> updateSkus() async {
      final List<dynamic> skuRows = await supabase
          .from('dish_sku')
          .select('id')
          .inFilter('dish_id', dishIds);
      final List<String> skuIds = skuRows
          .map((dynamic e) => (e as Map<String, dynamic>)['id'] as String)
          .toList();
      if (skuIds.isEmpty) {
        throw StateError('这些菜品还没有可售的售卖档，请稍后再试');
      }
      final List<dynamic> updatedSkus = await supabase
          .from('dish_sku')
          .update(<String, dynamic>{'is_available': available})
          .inFilter('id', skuIds)
          .select('id');
      if (updatedSkus.length != skuIds.length) {
        throw StateError(available ? '菜品的售卖档没有全部上架，请重试' : '菜品的售卖档没有全部下架，请重试');
      }
    }

    Future<void> updateDishes() async {
      final List<dynamic> updated = await supabase
          .from('dish')
          .update(<String, dynamic>{'is_available': available})
          .inFilter('id', dishIds)
          .eq('merchant_id', merchantId)
          .select('id');
      if (updated.length != dishIds.length) {
        throw StateError('菜品不存在、不属于当前店铺，或没有修改权限');
      }
    }

    if (available) {
      await updateSkus();
      await updateDishes();
    } else {
      await updateDishes();
      await updateSkus();
    }
  }

  /// 彻底删除一个「未上架」的菜品，连同售卖档、规格、配料等子数据。
  ///
  /// 已上架的不能直接删：界面会禁用删除按钮，这里再兜底要求先下架。
  /// 还被食谱 `meal_dish` 引用的也不删：先下架菜品并不等于把它从已有食谱里
  /// 移除，悄悄删掉关联会让食谱内容跟着变，所以直接拒绝并提示只能保持下架。
  ///
  /// 不假设数据库一定配置了 ON DELETE CASCADE：先尝试只删主表（配了级联就是
  /// 一步原子删除）；被外键拦住时再按「叶子 → 根」手工清理子表。
  Future<void> deleteUnlistedDish({
    required String merchantId,
    required String dishId,
  }) async {
    final Map<String, dynamic>? dish = await supabase
        .from('dish')
        .select('id, is_available')
        .eq('id', dishId)
        .eq('merchant_id', merchantId)
        .maybeSingle();
    if (dish == null) {
      throw StateError('菜品不存在，或不属于当前店铺');
    }
    if (dish['is_available'] == true) {
      throw StateError('已上架的菜品需先下架后才能删除');
    }

    final List<dynamic> skuRows =
        await supabase.from('dish_sku').select('id').eq('dish_id', dishId);
    final List<String> skuIds = skuRows
        .map((dynamic e) => (e as Map<String, dynamic>)['id'] as String)
        .toList();

    if (await _isDishUsedInRecipes(skuIds)) {
      throw StateError(_usedInRecipeMessage);
    }

    // 1. 先尝试只删主表：数据库若配置了级联删除，这一步就是原子的。
    try {
      final List<dynamic> deleted = await supabase
          .from('dish')
          .delete()
          .eq('id', dishId)
          .eq('merchant_id', merchantId)
          .eq('is_available', false)
          .select('id');
      if (deleted.isEmpty) {
        throw StateError('菜品没有删除成功，可能没有删除权限');
      }
      return;
    } on PostgrestException catch (e) {
      if (e.code != '23503') rethrow;
      final String ref = '${e.message} ${e.details} ${e.hint}';
      if (ref.contains('meal_dish')) {
        throw StateError(_usedInRecipeMessage);
      }
      // 只是子表没配级联：走下面的手工清理。
    }

    // 先查清规格 / 选项 id，手工清理时按「叶子 → 根」删。
    final List<dynamic> specRows = await supabase
        .from('dish_specification')
        .select('id')
        .eq('dish_id', dishId);
    final List<String> specIds = specRows
        .map((dynamic e) => (e as Map<String, dynamic>)['id'] as String)
        .toList();
    List<String> optionIds = <String>[];
    if (specIds.isNotEmpty) {
      final List<dynamic> optionRows = await supabase
          .from('dish_specification_option')
          .select('id')
          .inFilter('dish_specification_id', specIds);
      optionIds = optionRows
          .map((dynamic e) => (e as Map<String, dynamic>)['id'] as String)
          .toList();
    }

    if (optionIds.isNotEmpty) {
      await supabase
          .from('dish_sku_specification')
          .delete()
          .inFilter('specification_option_id', optionIds);
    }
    if (specIds.isNotEmpty) {
      await supabase
          .from('dish_specification_option')
          .delete()
          .inFilter('dish_specification_id', specIds);
      await supabase
          .from('dish_specification')
          .delete()
          .inFilter('id', specIds);
    }

    await supabase.from('dish_ingredient').delete().eq('dish_id', dishId);

    if (skuIds.isNotEmpty) {
      await supabase
          .from('dish_sku_specification')
          .delete()
          .inFilter('sku_id', skuIds);
      await supabase.from('dish_sku').delete().inFilter('id', skuIds);
    }

    final List<dynamic> deleted = await supabase
        .from('dish')
        .delete()
        .eq('id', dishId)
        .eq('merchant_id', merchantId)
        .eq('is_available', false)
        .select('id');
    if (deleted.isEmpty) {
      throw StateError('菜品没有删除成功，可能没有删除权限');
    }
  }

  /// 这道菜是否还被某个食谱的餐次引用（`meal_dish.dish_sku_id`）。
  ///
  /// 查询报错（例如没权限看 `meal_dish`）时也按「有引用」处理，宁可保留数据。
  Future<bool> _isDishUsedInRecipes(List<String> skuIds) async {
    if (skuIds.isEmpty) return false;
    try {
      final List<dynamic> rows = await supabase
          .from('meal_dish')
          .select('meal_id')
          .inFilter('dish_sku_id', skuIds)
          .limit(1);
      return rows.isNotEmpty;
    } on PostgrestException {
      return true;
    }
  }
}
