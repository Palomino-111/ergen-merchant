import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/data/data_source/remote/dish_remote_ds.dart';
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

import '../../dish_publish/view.dart';
import 'logic.dart';
import 'state.dart';
import 'widgets/dish_status_tab_bar.dart';

/// 菜品列表：我店建了哪些菜、每道菜有哪些售卖档、卖多少钱。
///
/// 顶部三个分类 tab：全部 / 已上架 / 未上架；新建的菜品默认在「未上架」。
/// 右上角「编辑」进入多选态：点卡片勾选，底部按勾选内容批量上架 / 下架 / 删除，
/// 右上角「取消」退出。已上架的只能先下架才能删除；只有未上架的可删，
/// 而且还在食谱里使用的菜品会被远端拒绝删除（只能保持下架）。
class DishListPage extends StatelessWidget {
  DishListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final DishListLogic logic = Get.put(DishListLogic());

    return PageScaffold(
      backgroundColor: ErgenColors.canvas,
      extendBody: false,
      extendBodyBehindAppBar: false,
      appBar: AppBarScaffold(
        titleString: '菜品',
        actions: <Widget>[
          Obx(() {
            final bool editing = logic.state.editing.value;
            final bool busy = logic.isBusy;
            // 当前分类没有菜品时不需要「编辑」入口（包括还没加载完的首次加载）
            if (!editing && logic.visibleDishes.isEmpty) {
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
        if (logic.state.loading.value && logic.state.dishes.isEmpty) {
          return const Center(child: ErgenLoadingIndicator());
        }
        if (logic.state.dishes.isEmpty) {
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
                      iconName: 'restaurant_menu',
                      title: logic.state.error.value.isEmpty
                          ? '还没有菜品，点击下方新建'
                          : '暂时看不到菜品',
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

        final List<DishCard> visibleDishes = logic.visibleDishes;

        return Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                ErgenSpacing.page,
                ErgenSpacing.sm,
                ErgenSpacing.page,
                0,
              ),
              child: DishStatusTabBar(
                selected: logic.state.tab.value,
                onSelected: logic.selectTab,
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: logic.load,
                child: visibleDishes.isEmpty
                    ? _buildTabEmpty(logic)
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          ErgenSpacing.page,
                          ErgenSpacing.sm,
                          ErgenSpacing.page,
                          ErgenSpacing.bottomBarSpace,
                        ),
                        itemCount: visibleDishes.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: ErgenSpacing.sm),
                        itemBuilder: (BuildContext context, int index) {
                          final DishCard dish = visibleDishes[index];
                          // 卡片自己包一层 Obx：List 的 itemBuilder 不是在这个外层 Obx
                          // 的构建过程里同步执行的，勾选状态变化不会被外层 Obx 订阅到，
                          // 只有把读取放到卡片自己的 Obx 里才会即时重建。
                          return Obx(() {
                            final bool editing = logic.state.editing.value;
                            final bool selected =
                                logic.state.selectedIds.contains(dish.id);
                            final bool busy = logic.isBusy;

                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: editing && !busy
                                  ? () => logic.toggleSelected(dish.id)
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
                                              dish.name,
                                              style: ErgenType.body.copyWith(
                                                color: ErgenColors.ink,
                                                fontWeight: FontWeight.w600,
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (!dish.isAvailable)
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
                                          Expanded(
                                            child: Text(
                                              dish.skus.isEmpty
                                                  ? '还没有售卖档'
                                                  : '共 ${dish.skus.length} 个售卖档',
                                              style:
                                                  ErgenType.bodySmall.copyWith(
                                                color: ErgenColors.inkSecondary,
                                              ),
                                            ),
                                          ),
                                          if (dish.basePrice != null)
                                            Text(
                                              '¥${dish.basePrice!.toStringAsFixed(2)}',
                                              style: ErgenType.number.copyWith(
                                                color: ErgenColors.ink,
                                              ),
                                            ),
                                        ],
                                      ),
                                      if (dish.skus.isNotEmpty) ...<Widget>[
                                        const SizedBox(
                                            height: ErgenSpacing.xxs),
                                        Text(
                                          dish.skus
                                              .map((DishSkuBrief sku) => sku
                                                          .price ==
                                                      null
                                                  ? sku.name
                                                  : '${sku.name} ¥${sku.price!.toStringAsFixed(2)}')
                                              .join(' · '),
                                          style: ErgenType.caption.copyWith(
                                            color: ErgenColors.inkTertiary,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                      if ((dish.description ?? '')
                                          .trim()
                                          .isNotEmpty) ...<Widget>[
                                        const SizedBox(height: ErgenSpacing.xs),
                                        Text(
                                          dish.description!.trim(),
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
          final DishBatchAction? action = logic.state.busyAction.value;
          final bool busy = action != null;
          final List<DishCard> selected = logic.selectedDishes;
          final int selectedCount = selected.length;
          final int listedCount =
              selected.where((DishCard dish) => dish.isAvailable).length;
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
                        '已上架的菜品需先下架后才能删除',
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
                        isLoading: action == DishBatchAction.list,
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
                        isLoading: action == DishBatchAction.unlist,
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
                        isLoading: action == DishBatchAction.delete,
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
            label: '新建菜品',
            expand: true,
            onPressed: () =>
                Get.to(DishPublishPage())?.then((_) => logic.load()),
          ),
        );
      }),
    );
  }

  /// 当前分类没有菜品时的空态（顶部 tab 仍在，可切回其它分类）。
  Widget _buildTabEmpty(DishListLogic logic) {
    final DishListTab tab = logic.state.tab.value;
    final Widget empty = tab == DishListTab.listed
        ? ErgenEmptyState(
            iconName: 'storefront',
            title: '还没有已上架的菜品',
            description: '去「未上架」里选中菜品，点右上角「编辑」后多选上架。',
            actionLabel: '去未上架看看',
            onAction: () => logic.selectTab(DishListTab.unlisted),
          )
        : ErgenEmptyState(
            iconName: 'inventory_2',
            title: '没有未上架的菜品',
            description: '新创建的菜品会先放在这里，上架后才会展示给顾客。',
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
    DishListLogic logic,
  ) async {
    if (logic.isBusy) return;
    final List<DishCard> selectedDishes = logic.selectedDishes;
    if (selectedDishes.isEmpty) return;
    if (selectedDishes.any((DishCard dish) => dish.isAvailable)) {
      showErrorToast('已上架的菜品需先下架后才能删除');
      return;
    }

    final int count = selectedDishes.length;
    final bool confirmed = await showErgenConfirmDialog(
      context,
      title: count == 1 ? '删除菜品' : '删除 $count 个菜品',
      message: count == 1
          ? '确定删除「${selectedDishes.first.name}」吗？\n仅未上架的菜品可以删除，删除后不可恢复。'
          : '确定删除选中的 $count 个未上架菜品吗？\n删除后不可恢复，菜品和售卖档、规格等会一起移除。',
      confirmLabel: '删除',
      destructive: true,
    );
    if (!confirmed) return;
    await logic.deleteSelected();
  }
}
