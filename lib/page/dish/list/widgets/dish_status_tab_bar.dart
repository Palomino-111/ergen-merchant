import 'package:flutter/material.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';

import '../state.dart';

/// 菜品列表顶部的分类切换条：全部 / 已上架 / 未上架。
///
/// 和食谱列表的切换条同一套语言：白胶囊容器 + 选中块 ink 实心 + 白字。
/// 三个 tab 等分整行，切换 tab 时的编辑态处理由 `DishListLogic.selectTab` 负责。
class DishStatusTabBar extends StatelessWidget {
  const DishStatusTabBar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final DishListTab selected;
  final ValueChanged<DishListTab> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(ErgenSpacing.xxs),
      decoration: BoxDecoration(
        color: ErgenColors.surfacePrimary,
        borderRadius: BorderRadius.circular(ErgenRadius.pill),
        boxShadow: ErgenElevation.card,
      ),
      child: Row(
        children: <Widget>[
          for (final DishListTab tab in DishListTab.values)
            Expanded(
              child: _Segment(
                label: tab.label,
                selected: tab == selected,
                onTap: tab == selected ? null : () => onSelected(tab),
              ),
            ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: ErgenMotion.state,
          curve: ErgenMotion.standard,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? ErgenColors.ink : Colors.transparent,
            borderRadius: BorderRadius.circular(ErgenRadius.pill),
          ),
          child: Text(
            label,
            maxLines: 1,
            style: ErgenType.bodySmall.copyWith(
              color: selected
                  ? ErgenColors.surfacePrimary
                  : ErgenColors.inkSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
