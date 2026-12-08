import '../../../../main.dart';

// 配料库（只读，平台从 USDA 导入的封闭集）
//
// 商家端**永远只引用 id，不新建行**：100 个商家各自建一个「西红柿」，
// 营养口径就会碎成 100 份，这是平台文档明令禁止的事。
//
// 名称只有英文原名 `canonical_name`（如 `Tomatoes, red, ripe, raw, year round average`），
// 平台还没有中文名/别名列，所以搜索只能打英文关键词。
class Ingredient {
  // 主键，写 dish_ingredient 时用这个
  final String id;

  // 英文原名（USDA 描述）
  final String canonicalName;

  // 食物大类，如 `Vegetables and Vegetable Products`
  final String? foodGroup;

  Ingredient({
    required this.id,
    required this.canonicalName,
    this.foodGroup,
  });

  factory Ingredient.fromJson(Map<String, dynamic> json) {
    return Ingredient(
      id: json['id'] as String,
      canonicalName: (json['canonical_name'] ?? '') as String,
      foodGroup: json['food_group'] as String?,
    );
  }
}

// 配料库查询（只读）
//
// 全库 8217 条，不能一次全拉，只能按关键词模糊查。
class IngredientRemoteDs {
  // 限流 20 条够了：商家搜「tomato」时前 20 个里一定有关键词，
  // 一次拉 8000 条既慢又没人看。
  static const int _pageSize = 20;

  /// 按名称模糊搜索配料
  ///
  /// 关键词为空时直接返回空列表，避免把整张表拉下来。
  Future<List<Ingredient>> search(String keyword) async {
    final String trimmed = keyword.trim();
    if (trimmed.isEmpty) return <Ingredient>[];

    // 转义 PostgREST 的模糊匹配通配符，否则商家输入 % 会匹配全表
    final String escaped = trimmed
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');

    final List<dynamic> rows = await supabase
        .from('ingredient')
        .select('id, canonical_name, food_group')
        .ilike('canonical_name', '%$escaped%')
        .order('canonical_name')
        .limit(_pageSize);

    return rows
        .map((dynamic e) => Ingredient.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
