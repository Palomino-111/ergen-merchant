import 'package:get/get.dart';

import '../../../../common/data/data_source/remote/recipe_remote_ds.dart';

class RecipeListState {
  final RxBool loading = false.obs;

  // 拿列表失败时给用户看的短句，空串表示没错误
  final RxString error = ''.obs;

  final RxList<RecipeCard> recipes = <RecipeCard>[].obs;
}
