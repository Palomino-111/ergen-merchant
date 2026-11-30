import 'package:flutter/material.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';

/// ERGEN v3 分区标题。
///
/// 样式固定为 `headlineSm`（18/26 600，`DESIGN.md` §3.2/§3.4）：
/// 左侧 4×16 `brandLime` 竖条，上边距 16。
///
/// 不再接受字号覆盖 —— 分区标题一律 18/26，行高由 token 决定。
///
/// 典型用法：
/// ```dart
/// const SectionTitle('阿折评估')
/// SectionTitle('食谱参数', fontWeight: FontWeight.w500)
/// SectionTitle('历史餐食', trailing: TextButton(...))
/// ```
class SectionTitle extends StatelessWidget {
  final String title;
  final FontWeight fontWeight;
  final Color color;

  /// 是否显示左侧青柠竖条（默认显示）。
  final bool showAccent;

  /// 标题右侧插槽（查看全部、编辑等）。
  final Widget? trailing;

  const SectionTitle(
    this.title, {
    super.key,
    this.fontWeight = FontWeight.w600,
    this.color = ErgenColors.ink,
    this.showAccent = true,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final textStyle = ErgenType.headlineSm
        .copyWith(fontWeight: fontWeight, color: color);

    return Container(
      margin: const EdgeInsets.only(top: ErgenSpacing.md),
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          if (showAccent) ...[
            Container(
              width: 4,
              height: 16,
              decoration: BoxDecoration(
                color: ErgenColors.brandLime,
                borderRadius: BorderRadius.circular(ErgenRadius.xs / 2),
              ),
            ),
            const SizedBox(width: ErgenSpacing.xs),
          ],
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyle,
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: ErgenSpacing.xs),
            trailing!,
          ],
        ],
      ),
    );
  }
}
