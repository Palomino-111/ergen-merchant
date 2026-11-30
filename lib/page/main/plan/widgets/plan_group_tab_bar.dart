import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/getx/controller/meal_delivery_order_controller/meal_delivery_order_list_controller.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';

/// 生产计划页的分组切换条：白胶囊 + 选中块 ink 实心。
///
/// 跟底栏 [CapsuleTabBar] 是同一套语言，但尺寸小一号（36 高、labelMd 字号），
/// 因为它嵌在内容区顶部，不是全局导航。
///
/// 和原实现（`Container(color: 0xCC000000)` + Material `TabBar`）的区别：
/// - Material TabBar 的 indicator 是一层描边/形状，选中态不够「实」，
///   在浅色底上几乎看不见；这里选中块直接是 ink 填充 + 白字。
/// - 带角标的分组（待制作）把单数直接写进标签，避免 tab 宽度跳来跳去。
class PlanGroupTabBar extends StatelessWidget {
  const PlanGroupTabBar({
    super.key,
    required this.tabController,
    required this.controllers,
  });

  final TabController tabController;
  final List<MealDeliveryOrderListController> controllers;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: tabController,
      builder: (context, _) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: ErgenSpacing.page),
          child: Container(
            padding: const EdgeInsets.all(ErgenSpacing.xxs),
            decoration: BoxDecoration(
              color: ErgenColors.surfacePrimary,
              borderRadius: BorderRadius.circular(ErgenRadius.pill),
              boxShadow: ErgenElevation.card,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < controllers.length; i++)
                  _Segment(
                    controller: controllers[i],
                    selected: tabController.index == i,
                    onTap: () {
                      if (tabController.index == i) return;
                      tabController.animateTo(i);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.controller,
    required this.selected,
    required this.onTap,
  });

  final MealDeliveryOrderListController controller;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final group = controller.group;

    return Semantics(
      button: true,
      selected: selected,
      label: group.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: selected ? null : onTap,
        child: AnimatedContainer(
          duration: ErgenMotion.state,
          curve: ErgenMotion.standard,
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: ErgenSpacing.sm),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? ErgenColors.ink : Colors.transparent,
            borderRadius: BorderRadius.circular(ErgenRadius.pill),
          ),
          child: group.countBadge
              // 只有 countBadge 的分组会把单数写出来，其余保持纯文案：
              // 「在途 0」「已结束 0」这种 0 会让人以为页面坏了。
              ? Obx(
                  () => Text(
                    '${group.label} ${controller.count.value}',
                    maxLines: 1,
                    style: _style,
                  ),
                )
              : Text(group.label, maxLines: 1, style: _style),
        ),
      ),
    );
  }

  TextStyle get _style => ErgenType.bodySmall.copyWith(
        color: selected ? ErgenColors.surfacePrimary : ErgenColors.inkSecondary,
        fontWeight: FontWeight.w600,
      );
}
