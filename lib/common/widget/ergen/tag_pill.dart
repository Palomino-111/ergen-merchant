import 'package:flutter/material.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/material_symbol.dart';

/// ERGEN v3 标签胶囊，用于食谱/菜品标签（如“高蛋白”“低脂”）。
///
/// 默认规格（`DESIGN.md` §4.5）：高 24、r999、`brandSoft` 底、`brandInk` 字、12/500。
/// 警告/危险等语义可直接覆盖颜色：
/// `TagPill('待支付', backgroundColor: ErgenColors.warningSoft, textColor: ErgenColors.warning)`。
/// 需要前置图标时传 Material Symbols 名称（`DESIGN.md:139`，不要用 `Icons.*`）。
///
/// 胶囊不是按钮；可点击操作用 48 高的 `ErgenButton`。
class TagPill extends StatelessWidget {
  final String text;

  /// 前置图标（Material Symbols 连字名，可选）。
  final String? icon;

  /// 高度，默认 24（§4.5）。紧凑行（如订单卡里一行要放三个胶囊）可降到 20。
  final double height;

  /// 自定义底色，默认 `brandSoft`。
  final Color? backgroundColor;

  /// 自定义文字色，默认 `brandInk`。
  final Color? textColor;

  const TagPill(
    this.text, {
    super.key,
    this.icon,
    this.height = 24,
    this.backgroundColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = textColor ?? ErgenColors.brandInk;
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: ErgenSpacing.sm),
      decoration: BoxDecoration(
        color: backgroundColor ?? ErgenColors.brandSoft,
        borderRadius: BorderRadius.circular(ErgenRadius.tag),
      ),
      // 用 Row(mainAxisSize.min) 而不是 alignment：后者会让胶囊在
      // 有界宽度里（如 Wrap 子项）撑满整行。
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            MaterialSymbol(icon!, size: 12, color: foreground),
            const SizedBox(width: ErgenSpacing.xxs),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ErgenType.labelMd.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}
