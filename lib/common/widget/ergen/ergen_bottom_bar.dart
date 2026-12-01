import 'package:flutter/material.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_size.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';

/// 页面底部操作栏：白底 + 1px `borderSoft` 顶边 + 安全区内边距 12。
///
/// 替代原先的 `BottomBarScaffold`（16 外边距 + r12 + 高斯模糊 + 白色 10% 底）。
/// 浅色主题里「玻璃」不成立：底是白的，再叠半透明白会糊成一片，所以这里
/// 直接做实底 + 细分隔线，内容滚到下面时靠这条线分层。
class ErgenBottomBar extends StatelessWidget {
  const ErgenBottomBar({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(
      ErgenSpacing.page,
      ErgenSpacing.sm,
      ErgenSpacing.page,
      ErgenSpacing.sm,
    ),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: ErgenColors.surfacePrimary,
        border: Border(
          top: BorderSide(color: ErgenColors.borderSoft, width: ErgenSize.hairline),
        ),
      ),
      child: SafeArea(top: false, minimum: padding, child: child),
    );
  }
}
