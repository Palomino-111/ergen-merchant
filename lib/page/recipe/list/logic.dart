import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import 'package:zheergen_merchant_end/common/data/data_source/remote/recipe_remote_ds.dart';
import 'package:zheergen_merchant_end/common/getx/controller/merchant_controller.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/toast/toast_utils.dart';

import 'state.dart';

class RecipeListLogic extends GetxController {
  final RecipeListState state = RecipeListState();

  final RecipeRemoteDs _ds = RecipeRemoteDs();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    final String? merchantId = MerchantController.to.merchant.value?.id;
    if (merchantId == null || merchantId.isEmpty) {
      state.error.value = '店铺信息还没加载好，下拉重试';
      return;
    }

    state.loading.value = true;
    state.error.value = '';
    try {
      state.recipes.value = await _ds.myRecipes(merchantId);
    } on PostgrestException catch (e) {
      // 让用户看到「是权限还是数据」的线索，别只报「加载失败」
      showErrorToast('食谱加载失败', subtitle: '${e.code} · ${e.message}');
      state.error.value = '加载失败，下拉重试';
    } catch (e, st) {
      print('load recipes, fail, $e, $st');
      state.error.value = '网络不太好，下拉重试';
    } finally {
      state.loading.value = false;
    }
  }
}
