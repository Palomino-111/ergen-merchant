import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import 'package:zheergen_merchant_end/common/data/data_source/remote/recipe_remote_ds.dart';
import 'package:zheergen_merchant_end/common/exception/showable_exception.dart';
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

  /// 批量操作进行中（上架 / 下架 / 删除）。
  bool get isBusy => state.busyAction.value != null;

  /// 当前 tab 下能看到的食谱：全部 / 已上架 / 未上架。
  List<RecipeCard> get visibleRecipes {
    switch (state.tab.value) {
      case RecipeListTab.all:
        return state.recipes;
      case RecipeListTab.listed:
        return state.recipes
            .where((RecipeCard recipe) => recipe.isAvailable)
            .toList();
      case RecipeListTab.unlisted:
        return state.recipes
            .where((RecipeCard recipe) => !recipe.isAvailable)
            .toList();
    }
  }

  /// 当前 tab 下已勾选的食谱。
  List<RecipeCard> get selectedRecipes {
    final Set<String> selected = state.selectedIds.toSet();
    return visibleRecipes
        .where((RecipeCard recipe) => selected.contains(recipe.id))
        .toList();
  }

  /// 当前 tab 下的食谱是否已经全部勾选。
  bool get isAllSelected {
    final List<RecipeCard> visible = visibleRecipes;
    return visible.isNotEmpty &&
        state.selectedIds.length == visible.length &&
        visible.every(
            (RecipeCard recipe) => state.selectedIds.contains(recipe.id));
  }

  Future<void> load() async {
    state.loading.value = true;
    state.error.value = '';
    try {
      // 页面初始化可能早于登录后的店铺拉取完成，先等店铺信息就绪，
      // 不能把「还没加载完」直接当成错误提示出来。
      final String? merchantId =
          (await MerchantController.to.ensureMerchant())?.id;
      if (merchantId == null || merchantId.isEmpty) {
        // 已登录但没有店铺记录不是加载失败；未登录则提示登录。
        state.error.value =
            MerchantController.to.isSignedIn ? '当前账号还没有开通店铺' : '请先登录';
        return;
      }

      state.recipes.value = await _ds.myRecipes(merchantId);
      // 刷新后可能有的食谱已经被别的设备上下架或删除：当前 tab 看不到的
      // 勾选一并清掉，避免对着看不见的食谱做操作。
      final Set<String> visibleIds =
          visibleRecipes.map((RecipeCard recipe) => recipe.id).toSet();
      state.selectedIds.removeWhere((String id) => !visibleIds.contains(id));
    } on PostgrestException catch (e) {
      // 让用户看到「是权限还是数据」的线索，别只报「加载失败」
      showErrorToast('食谱加载失败', subtitle: '${e.code} · ${e.message}');
      state.error.value = '加载失败，下拉重试';
    } on ShowableException catch (e) {
      // 店铺信息拉取失败（超时等）时给出具体原因，同样可以下拉重试。
      state.error.value = e.message;
    } catch (e, st) {
      print('load recipes, fail, $e, $st');
      state.error.value = '网络不太好，下拉重试';
    } finally {
      state.loading.value = false;
    }
  }

  /// 顶部 tab 切换。正在批量处理时不能切；切了 tab 就退出编辑态，
  /// 免得勾选集合里混着当前看不见的食谱。
  void selectTab(RecipeListTab tab) {
    if (isBusy || state.tab.value == tab) return;
    state.tab.value = tab;
    state.editing.value = false;
    state.selectedIds.clear();
  }

  /// 进入多选操作编辑态（上架 / 下架 / 删除共用）。
  void startEditing() {
    if (isBusy || visibleRecipes.isEmpty) return;
    state.selectedIds.clear();
    state.editing.value = true;
  }

  /// 退出编辑态（取消键 / 批量操作完成后）。请求进行中不允许退出。
  void exitEditing() {
    if (isBusy) return;
    state.editing.value = false;
    state.selectedIds.clear();
  }

  /// 勾选 / 取消勾选一个食谱。
  void toggleSelected(String recipeId) {
    if (isBusy) return;
    if (state.selectedIds.contains(recipeId)) {
      state.selectedIds.remove(recipeId);
    } else {
      state.selectedIds.add(recipeId);
    }
  }

  /// 全选 / 取消全选当前 tab 里看得见的食谱。
  void toggleSelectAll() {
    if (isBusy) return;
    if (isAllSelected) {
      state.selectedIds.clear();
    } else {
      state.selectedIds.value =
          visibleRecipes.map((RecipeCard recipe) => recipe.id).toList();
    }
  }

  /// 当前 tab 下已勾选、且属于已上架 / 未上架的食谱。
  List<RecipeCard> selectedRecipesWhere({required bool isAvailable}) {
    final Set<String> selected = state.selectedIds.toSet();
    return visibleRecipes
        .where((RecipeCard recipe) =>
            selected.contains(recipe.id) && recipe.isAvailable == isAvailable)
        .toList();
  }

  /// 把已勾选、当前是未上架的食谱批量上架。
  Future<void> listSelected() => _setSelectedAvailable(available: true);

  /// 把已勾选、当前是已上架的食谱批量下架。
  Future<void> unlistSelected() => _setSelectedAvailable(available: false);

  Future<void> _setSelectedAvailable({required bool available}) async {
    if (isBusy) return;
    final List<RecipeCard> targets =
        selectedRecipesWhere(isAvailable: !available);
    if (targets.isEmpty) return;

    final String? merchantId = MerchantController.to.merchant.value?.id;
    if (merchantId == null || merchantId.isEmpty) {
      showErrorToast('店铺信息还没加载好，请稍后再试');
      return;
    }

    state.busyAction.value =
        available ? RecipeBatchAction.list : RecipeBatchAction.unlist;
    int handledCount = 0;
    String? firstError;
    final Set<String> handledIds = <String>{};

    try {
      for (final RecipeCard recipe in targets) {
        try {
          await _ds.setRecipesAvailable(
            merchantId: merchantId,
            recipeIds: <String>[recipe.id],
            available: available,
          );
          handledIds.add(recipe.id);
          handledCount++;
        } on PostgrestException catch (e) {
          firstError ??= '${e.code} · ${e.message}';
        } on StateError catch (e) {
          firstError ??= e.message;
        } catch (e, st) {
          print('set recipe ${recipe.id} available=$available, fail, $e, $st');
          firstError ??= '网络不太好，请稍后再试';
        }
      }

      state.selectedIds.removeWhere(handledIds.contains);
      await load();
      if (state.selectedIds.isEmpty) {
        state.editing.value = false;
      }
    } finally {
      state.busyAction.value = null;
    }

    if (firstError == null) {
      if (available) {
        showSuccessToast(
          '已上架 $handledCount 个食谱',
          subtitle: '顾客端现在可以看到并购买了',
        );
      } else {
        showSuccessToast(
          '已下架 $handledCount 个食谱',
          subtitle: '顾客端不再展示，记录仍保留在列表里',
        );
      }
    } else if (handledCount > 0) {
      showErrorToast(
        available ? '部分食谱没有上架成功' : '部分食谱没有下架成功',
        subtitle: firstError,
      );
    } else {
      showErrorToast(
        available ? '上架食谱失败' : '下架食谱失败',
        subtitle: firstError,
      );
    }
  }

  /// 彻底删除已勾选的未上架食谱。
  ///
  /// 已上架的不能直接删：界面会把删除按钮禁用，这里再兜底拒绝一次。
  /// 成功的从勾选里移除，失败的保留勾选以便重试；全部处理完后刷新列表，
  /// 没有勾选就退出编辑态。
  Future<void> deleteSelected() async {
    if (isBusy) return;
    final List<RecipeCard> targets = selectedRecipes;
    if (targets.isEmpty) return;
    if (targets.any((RecipeCard recipe) => recipe.isAvailable)) {
      showErrorToast('已上架的食谱需先下架后才能删除');
      return;
    }

    final String? merchantId = MerchantController.to.merchant.value?.id;
    if (merchantId == null || merchantId.isEmpty) {
      showErrorToast('店铺信息还没加载好，请稍后再试');
      return;
    }

    state.busyAction.value = RecipeBatchAction.delete;
    int handledCount = 0;
    String? firstError;
    final Set<String> handledIds = <String>{};

    try {
      for (final RecipeCard recipe in targets) {
        try {
          await _ds.deleteUnlistedRecipe(
            merchantId: merchantId,
            recipeId: recipe.id,
          );
          handledIds.add(recipe.id);
          handledCount++;
        } on PostgrestException catch (e) {
          firstError ??= '${e.code} · ${e.message}';
        } on StateError catch (e) {
          firstError ??= e.message;
        } catch (e, st) {
          print('delete recipe ${recipe.id}, fail, $e, $st');
          firstError ??= '网络不太好，请稍后再试';
        }
      }

      state.selectedIds.removeWhere(handledIds.contains);
      await load();
      if (state.selectedIds.isEmpty) {
        state.editing.value = false;
      }
    } finally {
      state.busyAction.value = null;
    }

    if (firstError == null) {
      showSuccessToast(
        '已删除 $handledCount 个食谱',
        subtitle: '这些未上架的食谱已从列表中移除',
      );
    } else if (handledCount > 0) {
      showErrorToast('部分食谱没有删除成功', subtitle: firstError);
    } else {
      showErrorToast('删除食谱失败', subtitle: firstError);
    }
  }
}
