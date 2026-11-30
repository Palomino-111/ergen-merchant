import 'package:flutter/material.dart';

import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_button.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_dialog_card.dart';

/// ERGEN 统一确认弹窗。
///
/// 视觉基准就是「有未支付的食谱订单」那个弹窗（`unpaid_orders_dialog.dart`），
/// 现在抽出来供全 App 复用（DESIGN §4.9）：
/// - 白底、r20、内边距 24、`ErgenElevation.modal`，最大宽 320 居中；
/// - 标题 18/600 居中（`headlineSm`），说明 14/22 `inkSecondary` 居中；
/// - 底部两个**等宽**按钮并排、间距 12：左次按钮（白底描边）+ 右主按钮（炭黑）；
///   危险操作把右按钮换成 `danger` 样式。
///
/// 取消 / 点遮罩 / 返回键都 pop 出 `null`（不是 `false`）：调用方可能用
/// `showDialog<String>` 之类的返回类型，`false` 会直接抛类型错。
///
/// 取代 Material 默认 `AlertDialog` / iOS `CupertinoAlertDialog`：它们用的是
/// 系统圆角与按钮排布，和产品视觉对不上（2026-11 设置页的「确认退出登录」
/// 还是 iOS 灰底圆角框）。
class ErgenConfirmDialog extends StatelessWidget {
  /// 标题（居中）。
  final String title;

  /// 说明文案（居中、可空）。
  final String? message;

  /// 自定义内容（如输入框），排在说明与按钮之间。
  final Widget? content;

  /// 取消按钮文案；传 null 表示单按钮弹窗（只有确认）。
  final String? cancelLabel;

  /// 确认按钮文案。
  final String confirmLabel;

  /// 确认按钮是否用危险样式（删除 / 退出）。
  final bool destructive;

  /// 自定义「确认」动作；为空时默认 `Navigator.pop(true)`。
  ///
  /// 需要返回值不同（如重命名弹窗 pop 出输入文本）时传它。
  final VoidCallback? onConfirm;

  /// 确认动作进行中：收起取消按钮，确认按钮显示 loading 且不可点。
  ///
  /// 用于「确认后留在弹窗里等异步结果」（如从云端恢复聊天记录）。
  final bool busy;

  const ErgenConfirmDialog({
    super.key,
    required this.title,
    required this.confirmLabel,
    this.message,
    this.content,
    this.cancelLabel = '取消',
    this.destructive = false,
    this.onConfirm,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    return ErgenDialogCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: ErgenType.headlineSm,
          ),
          if (message != null) ...[
            const SizedBox(height: ErgenSpacing.xs),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: ErgenType.bodySmall.copyWith(
                color: ErgenColors.inkSecondary,
              ),
            ),
          ],
          if (content != null) ...[
            const SizedBox(height: ErgenSpacing.xl),
            content!,
          ],
          const SizedBox(height: ErgenSpacing.xl),
          Row(
            children: [
              if (cancelLabel != null && !busy) ...[
                Expanded(
                  child: ErgenButton(
                    label: cancelLabel!,
                    variant: ErgenButtonVariant.secondary,
                    // pop 出 null（而不是 false）：调用方可能用
                    // `showDialog<String>` 等别的返回类型，false 会直接类型错，
                    // 语义上「取消/关闭」本来也是「没有确认结果」。
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                const SizedBox(width: ErgenSpacing.sm),
              ],
              Expanded(
                child: ErgenButton(
                  label: confirmLabel,
                  variant: destructive
                      ? ErgenButtonVariant.danger
                      : ErgenButtonVariant.primary,
                  isLoading: busy,
                  onPressed: busy
                      ? null
                      : (onConfirm ?? () => Navigator.pop(context, true)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 弹一个 [ErgenConfirmDialog]，返回用户是否点了确认。
///
/// 点取消 / 点遮罩 / 返回键都算 `false`。
Future<bool> showErgenConfirmDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  String? message,
  Widget? content,
  String? cancelLabel = '取消',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => ErgenConfirmDialog(
      title: title,
      confirmLabel: confirmLabel,
      message: message,
      content: content,
      cancelLabel: cancelLabel,
      destructive: destructive,
    ),
  );
  return result ?? false;
}
