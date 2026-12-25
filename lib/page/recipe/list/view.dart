import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/container_card.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_bottom_bar.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_button.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_confirm_dialog.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_empty_state.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_loading_indicator.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/pressable_scale.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/tag_pill.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/toast/toast_utils.dart';
import 'package:zheergen_merchant_end/common/data/data_source/remote/recipe_remote_ds.dart';

import '../edit/view.dart';
import 'logic.dart';
import 'state.dart';
import 'widgets/recipe_status_tab_bar.dart';

/// 食谱列表：我店做了哪些套餐，各自吃几天、卖多少钱。
///
/// 顾客下单买的是这里的 `recipe_sku`，不是单点的 `dish_sku`，
/// 所以「上架菜品」之后必须再建食谱，否则顾客那一侧看不到套餐。
///
/// 顶部三个分类 tab：全部 / 已上架 / 未上架；新建的食谱默认在「未上架」。
/// 右上角「编辑」进入多选态：点卡片勾选，底部按勾选内容批量上架 / 下架 / 删除，
/// 右上角「取消」退出。已上架的只能先下架才能删除；只有未上架的可删。
class RecipeListPage extends StatelessWidget {
  RecipeListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final RecipeListLogic logic = Get.put(RecipeListLogic());

    return PageScaffold(
      backgroundColor: ErgenColors.canvas,
      extendBody: false,
      extendBodyBehindAppBar: false,
      appBar: AppBarScaffold(
        titleString: '食谱',
        actions: <Widget>[
          Obx(() {
            final bool editing = logic.state.editing.value;
            final bool busy = logic.isBusy;
            // 当前分类没有食谱时不需要「编辑」入口（包括还没加载完的首次加载）
            if (!editing && logic.visibleRecipes.isEmpty) {
              return const SizedBox.shrink();
            }
            return ErgenButton(
              label: editing ? '取消' : '编辑',
              variant: ErgenButtonVariant.ghost,
              height: ErgenSpacing.appBar,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: ErgenSpacing.xs),
              onPressed: busy
                  ? null
                  : (editing ? logic.exitEditing : logic.startEditing),
            );
          }),
        ],
      ),
      body: Obx(() {
        if (logic.state.loading.value && logic.state.recipes.isEmpty) {
          return const Center(child: ErgenLoadingIndicator());
        }
        if (logic.state.recipes.isEmpty) {
          // 空态 / 加载失败也要能下拉刷新（原来的空态不在滚动区内，
          // 出错后提示「下拉重试」却根本下拉不了）。
          return RefreshIndicator(
            onRefresh: logic.load,
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: SizedBox(
                    height: constraints.maxHeight,
                    child: ErgenEmptyState(
                      iconName: 'menu_book',
                      title: logic.state.error.value.isEmpty
                          ? '还没有食谱，点击下方新建'
                          : '暂时看不到食谱',
                      description: logic.state.error.value.isEmpty
                          ? null
                          : logic.state.error.value,
                    ),
                  ),
                );
              },
            ),
          );
        }

        final List<RecipeCard> visibleRecipes = logic.visibleRecipes;

        return Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                ErgenSpacing.page,
                ErgenSpacing.sm,
                ErgenSpacing.page,
                0,
              ),
              child: RecipeStatusTabBar(
                selected: logic.state.tab.value,
                onSelected: logic.selectTab,
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: logic.load,
                child: visibleRecipes.isEmpty
                    ? _buildTabEmpty(logic)
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          ErgenSpacing.page,
                          ErgenSpacing.sm,
                          ErgenSpacing.page,
                          ErgenSpacing.bottomBarSpace,
                        ),
                        itemCount: visibleRecipes.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: ErgenSpacing.sm),
                        itemBuilder: (BuildContext context, int index) {
                          final RecipeCard recipe = visibleRecipes[index];
                          // 卡片自己包一层 Obx：List 的 itemBuilder 不是在这个外层 Obx
                          // 的构建过程里同步执行的，勾选状态变化不会被外层 Obx 订阅到，
                          // 只有把读取放到卡片自己的 Obx 里才会即时重建。
                          return Obx(() {
                            final bool editing = logic.state.editing.value;
                            final bool selected =
                                logic.state.selectedIds.contains(recipe.id);
                            final bool busy = logic.isBusy;

                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: editing && !busy
                                  ? () => logic.toggleSelected(recipe.id)
                                  : null,
                              child: PressableScale(
                                enabled: editing && !busy,
                                child: ContainerCard(
                                  padding:
                                      const EdgeInsets.all(ErgenSpacing.md),
                                  border: selected
                                      ? Border.all(
                                          color: ErgenColors.brandLimeText,
                                          width: 1.5,
                                        )
                                      : null,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Row(
                                        children: <Widget>[
                                          if (editing) ...<Widget>[
                                            Icon(
                                              selected
                                                  ? Icons.check_circle_rounded
                                                  : Icons
                                                      .radio_button_unchecked,
                                              size: 22,
                                              color: selected
                                                  ? ErgenColors.brandLimeText
                                                  : ErgenColors.inkFaint,
                                            ),
                                            const SizedBox(
                                                width: ErgenSpacing.xs),
                                          ],
                                          Expanded(
                                            child: Text(
                                              recipe.name,
                                              style: ErgenType.body.copyWith(
                                                color: ErgenColors.ink,
                                                fontWeight: FontWeight.w600,
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (!recipe.isAvailable)
                                            TagPill(
                                              '未上架',
                                              backgroundColor:
                                                  ErgenColors.surfaceMuted,
                                              textColor:
                                                  ErgenColors.inkTertiary,
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: ErgenSpacing.xs),
                                      Row(
                                        children: <Widget>[
                                          Text(
                                            '吃 ${recipe.days} 天 · 每天 3 餐',
                                            style: ErgenType.bodySmall.copyWith(
                                              color: ErgenColors.inkSecondary,
                                            ),
                                          ),
                                          const Spacer(),
                                          if (recipe.price != null)
                                            Text(
                                              '¥${recipe.price!.toStringAsFixed(2)}',
                                              style: ErgenType.number.copyWith(
                                                color: ErgenColors.ink,
                                              ),
                                            ),
                                        ],
                                      ),
                                      if ((recipe.description ?? '')
                                          .trim()
                                          .isNotEmpty) ...<Widget>[
                                        const SizedBox(height: ErgenSpacing.xs),
                                        Text(
                                          recipe.description!.trim(),
                                          style: ErgenType.bodySmall.copyWith(
                                            color: ErgenColors.inkTertiary,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            );
                          });
                        },
                      ),
              ),
            ),
          ],
        );
      }),
      bottomNavigationBar: Obx(() {
        if (logic.state.editing.value) {
          final RecipeBatchAction? action = logic.state.busyAction.value;
          final bool busy = action != null;
          final List<RecipeCard> selected = logic.selectedRecipes;
          final int selectedCount = selected.length;
          final int listedCount =
              selected.where((RecipeCard r) => r.isAvailable).length;
          final int unlistedCount = selectedCount - listedCount;
          final bool allSelected = logic.isAllSelected;

          final bool canList = !busy && unlistedCount > 0;
          final bool canUnlist = !busy && listedCount > 0;
          final bool canDelete = !busy && selectedCount > 0 && listedCount == 0;

          return ErgenBottomBar(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    ErgenButton(
                      label: allSelected ? '取消全选' : '全选',
                      variant: ErgenButtonVariant.ghost,
                      height: ErgenSpacing.button,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: ErgenSpacing.sm,
                      ),
                      onPressed: busy ? null : logic.toggleSelectAll,
                    ),
                    const Spacer(),
                    Text(
                      selectedCount == 0 ? '点击卡片勾选' : '已选 $selectedCount 个',
                      style: ErgenType.caption,
                    ),
                  ],
                ),
                if (listedCount > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: ErgenSpacing.xxs),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '已上架的食谱需先下架后才能删除',
                        style: ErgenType.caption,
                      ),
                    ),
                  ),
                const SizedBox(height: ErgenSpacing.xs),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: ErgenButton(
                        label: '上架',
                        variant: ErgenButtonVariant.secondary,
                        expand: true,
                        isLoading: action == RecipeBatchAction.list,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: ErgenSpacing.xs,
                        ),
                        onPressed: canList ? logic.listSelected : null,
                      ),
                    ),
                    const SizedBox(width: ErgenSpacing.xs),
                    Expanded(
                      child: ErgenButton(
                        label: '下架',
                        variant: ErgenButtonVariant.secondary,
                        expand: true,
                        isLoading: action == RecipeBatchAction.unlist,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: ErgenSpacing.xs,
                        ),
                        onPressed: canUnlist ? logic.unlistSelected : null,
                      ),
                    ),
                    const SizedBox(width: ErgenSpacing.xs),
                    Expanded(
                      child: ErgenButton(
                        label: '删除',
                        variant: ErgenButtonVariant.danger,
                        expand: true,
                        isLoading: action == RecipeBatchAction.delete,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: ErgenSpacing.xs,
                        ),
                        onPressed: canDelete
                            ? () => _confirmDeleteSelected(context, logic)
                            : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }

        return ErgenBottomBar(
          child: ErgenButton(
            label: '新建食谱',
            expand: true,
            onPressed: () =>
                Get.to(RecipeEditPage())?.then((_) => logic.load()),
          ),
        );
      }),
    );
  }

  /// 当前分类没有食谱时的空态（顶部 tab 仍在，可切回其它分类）。
  Widget _buildTabEmpty(RecipeListLogic logic) {
    final RecipeListTab tab = logic.state.tab.value;
    final Widget empty = tab == RecipeListTab.listed
        ? ErgenEmptyState(
            iconName: 'storefront',
            title: '还没有已上架的食谱',
            description: '去「未上架」里选中食谱，点右上角「编辑」后多选上架。',
            actionLabel: '去未上架看看',
            onAction: () => logic.selectTab(RecipeListTab.unlisted),
          )
        : ErgenEmptyState(
            iconName: 'inventory_2',
            title: '没有未上架的食谱',
            description: '新创建的食谱会先放在这里，上架后才会展示给顾客。',
          );

    // 空态也放进可滚动区域，保留下拉刷新。
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: constraints.maxHeight,
            child: empty,
          ),
        );
      },
    );
  }

  /// 批量删除前的确认弹窗：取消就留在编辑态、保留勾选。
  Future<void> _confirmDeleteSelected(
    BuildContext context,
    RecipeListLogic logic,
  ) async {
    if (logic.isBusy) return;
    final List<RecipeCard> selectedRecipes = logic.selectedRecipes;
    if (selectedRecipes.isEmpty) return;
    if (selectedRecipes.any((RecipeCard recipe) => recipe.isAvailable)) {
      showErrorToast('已上架的食谱需先下架后才能删除');
      return;
    }

    final int count = selectedRecipes.length;
    final bool confirmed = await showErgenConfirmDialog(
      context,
      title: count == 1 ? '删除食谱' : '删除 $count 个食谱',
      message: count == 1
          ? '确定删除「${selectedRecipes.first.name}」吗？\n仅未上架的食谱可以删除，删除后不可恢复。'
          : '确定删除选中的 $count 个未上架食谱吗？\n删除后不可恢复，食谱和餐次安排会一起移除。',
      confirmLabel: '删除',
      destructive: true,
    );
    if (!confirmed) return;
    await logic.deleteSelected();
  }
}
