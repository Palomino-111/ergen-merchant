import 'package:flutter/material.dart';

import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';

/// ERGEN 弹窗的「白卡表面」。
///
/// 只负责卡片本身：白底 `surfacePrimary`、r20（`ErgenRadius.card`）、
/// `ErgenElevation.modal`、圆角裁剪、最大宽 320 居中；不含 `Dialog`。
///
/// - 需要「弹一个弹窗」时用 [ErgenDialogCard]（内部就是它 + `Dialog`）；
/// - 已经有自己的路由 / `showDialog` builder、只想要这张卡时，直接用它。
///
/// 规格见 `DESIGN.md` §4.9：实色白卡 r20 + modal 阴影，无描边、无玻璃、无渐变。
class ErgenDialogSurface extends StatelessWidget {
  /// 卡片内容。
  final Widget child;

  /// 卡片内边距。默认 24；个别弹窗（大号数字输入、整块自绘内容）会覆盖。
  final EdgeInsetsGeometry padding;

  /// 最大宽。默认 320；结果提示小卡等需要更窄时覆盖。
  final double maxWidth;

  /// 卡面底色。默认 `surfacePrimary`；引导流程（`GuidePalette` 有深浅两套）
  /// 这类需要跟随局部色板的场景可以覆盖。
  final Color backgroundColor;

  const ErgenDialogSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(ErgenSpacing.xl),
    this.maxWidth = 320,
    this.backgroundColor = ErgenColors.surfacePrimary,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Container(
        padding: padding,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(ErgenRadius.card),
          boxShadow: ErgenElevation.modal,
        ),
        child: child,
      ),
    );
  }
}

/// ERGEN 统一弹窗容器（`DESIGN.md` §4.9）。
///
/// 全 App 的提示 / 确认 / 选择器弹窗都是这一张卡，视觉基准是「有未支付的
/// 食谱订单」弹窗（`unpaid_orders_dialog.dart`）：
/// - 白底 `surfacePrimary`、r20（`ErgenRadius.card`）、内边距 24、
///   `ErgenElevation.modal`，无描边、无玻璃、无渐变；
/// - 最大宽 320 并居中，平板上不会被拉成又宽又扁的一片；
/// - 水平/垂直 inset 都是 24，长内容由内部滚动负责，不靠缩小边距解决。
///
/// 用法：[ErgenConfirmDialog] 已内置本容器；自定义内容弹窗直接包它即可，
/// 例如 `Dialog` → `ErgenDialogCard(child: ...)`。
class ErgenDialogCard extends StatelessWidget {
  /// 卡片内容。
  final Widget child;

  /// 卡片内边距。个别弹窗（超大号数字输入）需要更贴边时覆盖。
  final EdgeInsetsGeometry padding;

  const ErgenDialogCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(ErgenSpacing.xl),
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: ErgenSpacing.xl,
        vertical: ErgenSpacing.xl,
      ),
      child: ErgenDialogSurface(padding: padding, child: child),
    );
  }
}
