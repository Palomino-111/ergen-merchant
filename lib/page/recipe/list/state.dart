import 'package:get/get.dart';

import '../../../../common/data/data_source/remote/recipe_remote_ds.dart';

/// 食谱列表顶部的分类 tab。
enum RecipeListTab {
  all('全部'),
  listed('已上架'),
  unlisted('未上架');

  const RecipeListTab(this.label);

  final String label;
}

/// 编辑态下正在进行的批量操作：按钮加载态和禁用态都看它。
enum RecipeBatchAction { list, unlist, delete }

class RecipeListState {
  final RxBool loading = false.obs;

  // 拿列表失败时给用户看的短句，空串表示没错误
  final RxString error = ''.obs;

  final RxList<RecipeCard> recipes = <RecipeCard>[].obs;

  // 当前顶部分类 tab，默认看全部
  final Rx<RecipeListTab> tab = RecipeListTab.all.obs;

  // 是否处于「多选操作」编辑态（上架 / 下架 / 删除共用）
  final RxBool editing = false.obs;

  // 编辑态下已勾选的食谱 id（只属于当前 tab 的可见列表）
  final RxList<String> selectedIds = <String>[].obs;

  // 正在进行的批量操作；null 表示空闲，期间不能点卡片 / 切 tab / 退出
  final Rxn<RecipeBatchAction> busyAction = Rxn<RecipeBatchAction>();
}
