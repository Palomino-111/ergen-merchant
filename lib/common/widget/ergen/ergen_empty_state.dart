import 'package:flutter/material.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';

import 'ergen_button.dart';
import 'material_symbol.dart';

/// ERGEN v3 空态 / 错误态。
///
/// 规格（`DESIGN.md` §4.10）：
/// 96 图标区（浅底圆 + 线性图标）+ 15/600 标题 + 13 说明 + 一个主按钮，整体居中。
/// 图标优先用 [iconName]（Material Symbols 名称，`DESIGN.md:139` 要求）；
/// [icon] 只为历史调用点保留，新代码不要再传。
class ErgenEmptyState extends StatelessWidget {
  /// Material Symbols 图标名，如 `'inbox'`、`'wifi_off'`。
  final String? iconName;

  /// 旧口径（`Icons.*`）；[iconName] 为空时才使用。
  final IconData icon;
  final String title;

  /// 说明文字；为空时不渲染。
  final String? description;

  /// 主按钮文案；与 [onAction] 同时非空才显示。
  final String? actionLabel;
  final VoidCallback? onAction;

  /// 紧凑模式（用于卡片内嵌空态）：图标区 64。
  final bool compact;

  const ErgenEmptyState({
    super.key,
    this.iconName,
    this.icon = Icons.inbox_outlined,
    required this.title,
    this.description,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final iconBox = compact ? 64.0 : 96.0;
    final iconSize = compact ? 30.0 : 44.0;
    final showAction = actionLabel != null && onAction != null;

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: ErgenSpacing.xl,
          vertical: compact ? ErgenSpacing.lg : ErgenSpacing.xxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: iconBox,
              height: iconBox,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: ErgenColors.surfaceMuted,
                shape: BoxShape.circle,
              ),
              child: iconName != null
                  ? MaterialSymbol(
                      iconName!,
                      size: iconSize,
                      color: ErgenColors.inkTertiary,
                    )
                  : Icon(
                      icon,
                      size: iconSize,
                      color: ErgenColors.inkTertiary,
                    ),
            ),
            SizedBox(height: compact ? ErgenSpacing.md : ErgenSpacing.lg),
            Text(
              title,
              textAlign: TextAlign.center,
              style: ErgenType.body.copyWith(
                fontWeight: FontWeight.w600,
                color: ErgenColors.ink,
              ),
            ),
            if (description != null && description!.isNotEmpty) ...[
              const SizedBox(height: ErgenSpacing.xs),
              Text(
                description!,
                textAlign: TextAlign.center,
                style: ErgenType.caption,
              ),
            ],
            if (showAction) ...[
              const SizedBox(height: ErgenSpacing.xl),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 160),
                child: ErgenButton(
                  label: actionLabel!,
                  onPressed: onAction,
                  expand: true,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
