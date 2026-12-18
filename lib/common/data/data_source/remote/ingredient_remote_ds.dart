import '../../../../main.dart';

/// 配料库（只读，平台从 USDA 导入的封闭集）。
///
/// 商家端**永远只引用 id，不新建行**：100 个商家各自建一个「西红柿」，
/// 营养口径就会碎成 100 份，这是平台文档明令禁止的事。
class Ingredient {
  final String id;

  /// 英文原名（USDA 描述）。
  final String canonicalName;

  /// 中文名（`name_zh`，平台补充的）。
  final String? nameZh;

  /// 食物大类，如 `Vegetables and Vegetable Products`。
  final String? foodGroup;

  Ingredient({
    required this.id,
    required this.canonicalName,
    this.nameZh,
    this.foodGroup,
  });

  /// 界面展示用：优先中文，没有才回退英文。
  String get displayName =>
      (nameZh != null && nameZh!.isNotEmpty) ? nameZh! : canonicalName;

  factory Ingredient.fromJson(Map<String, dynamic> json) {
    return Ingredient(
      id: json['id'] as String,
      canonicalName: (json['canonical_name'] ?? '') as String,
      nameZh: json['name_zh'] as String?,
      foodGroup: json['food_group'] as String?,
    );
  }
}

/// 配料库查询（只读）。
///
/// 全库 8217 条，不能一次全拉；搜索走 RPC `search_ingredients`，
/// 支持中文关键词。
class IngredientRemoteDs {
  /// 按名称模糊搜索配料。
  ///
  /// 关键词为空时直接返回空列表，避免把整张表拉下来。
  Future<List<Ingredient>> search(String keyword) async {
    final String trimmed = keyword.trim();
    if (trimmed.isEmpty) return <Ingredient>[];

    final List<dynamic> rows = await supabase.rpc(
      'search_ingredients',
      params: {'keyword': trimmed},
    );

    return rows
        .map((dynamic e) => Ingredient.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
