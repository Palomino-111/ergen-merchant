import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/container_card.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_bottom_bar.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_button.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_empty_state.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_loading_indicator.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/pressable_scale.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/tag_pill.dart';
import 'package:zheergen_merchant_end/common/data/data_source/remote/recipe_remote_ds.dart';

import '../edit/view.dart';
import 'logic.dart';

/// 食谱列表：我店做了哪些套餐，各自吃几天、卖多少钱。
///
/// 顾客下单买的是这里的 `recipe_sku`，不是单点的 `dish_sku`，
/// 所以「上架菜品」之后必须再建食谱，否则顾客那一侧看不到套餐。
class RecipeListPage extends StatelessWidget {
  RecipeListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final RecipeListLogic logic = Get.put(RecipeListLogic());

    return PageScaffold(
      backgroundColor: ErgenColors.canvas,
      extendBody: false,
      extendBodyBehindAppBar: false,
      appBar: const AppBarScaffold(titleString: '食谱'),
      body: Obx(() {
        if (logic.state.loading.value && logic.state.recipes.isEmpty) {
          return const Center(child: ErgenLoadingIndicator());
        }
        if (logic.state.recipes.isEmpty) {
          return ErgenEmptyState(
            iconName: 'menu_book',
            title: logic.state.error.value.isEmpty ? '还没有食谱' : '暂时看不到食谱',
            description: logic.state.error.value.isEmpty
                ? '食谱 = 早中晚吃什么 + 吃几天。先把菜上架，再回来搭配。'
                : logic.state.error.value,
            actionLabel: '新建食谱',
            onAction: () => Get.to(RecipeEditPage()),
          );
        }

        return RefreshIndicator(
          onRefresh: logic.load,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              ErgenSpacing.page,
              ErgenSpacing.sm,
              ErgenSpacing.page,
              ErgenSpacing.bottomBarSpace,
            ),
            itemCount: logic.state.recipes.length,
            separatorBuilder: (_, __) =>
                const SizedBox(height: ErgenSpacing.sm),
            itemBuilder: (BuildContext context, int index) {
              final RecipeCard recipe = logic.state.recipes[index];
              return PressableScale(
                child: ContainerCard(
                  padding: const EdgeInsets.all(ErgenSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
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
                              '已下架',
                              backgroundColor: ErgenColors.surfaceMuted,
                              textColor: ErgenColors.inkTertiary,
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
              );
            },
          ),
        );
      }),
      bottomNavigationBar: ErgenBottomBar(
        child: ErgenButton(
          label: '新建食谱',
          expand: true,
          onPressed: () => Get.to(RecipeEditPage())?.then((_) => logic.load()),
        ),
      ),
    );
  }
}
