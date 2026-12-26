import 'package:flutter/material.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_size.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/container_card.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/material_symbol.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/section_title.dart';

/// 设置 / 详情类页面的一行。
///
/// 统一 52 高、左图标 + 文案 +（可选）值 +（可选）箭头，行间由
/// [ErgenListCard] 插 1px `borderSoft` 分隔线，缩进 48 让开图标位。
///
/// 这是 `DESIGN.md` §3.5「列表行 52」的落地实现 —— 页面里不要再自己拼
/// `Row + Icon + Text` 做行，也不要用 `ListTile`（高度/字号会被主题改掉）。
class ErgenListRow extends StatelessWidget {
  const ErgenListRow({
    super.key,
    required this.label,
    this.icon,
    this.value,
    this.onTap,
    this.showChevron = true,
    this.trailing,
    this.height = 52,
  });

  /// 行文案。
  final String label;

  /// Material Symbols 连字名，如 `storefront`。
  final String? icon;

  /// 右侧值（灰色小字，超宽省略）。
  final String? value;

  /// 点击；为 null 时整行不可点。
  final VoidCallback? onTap;

  /// 是否显示右箭头。只是展示信息时置 false。
  final bool showChevron;

  /// 完全自定义的右侧插槽，优先于 [value] 与箭头。
  final Widget? trailing;

  final double height;

  @override
  Widget build(BuildContext context) {
    final content = SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: ErgenSpacing.md),
        child: Row(
          children: [
            if (icon != null) ...[
              MaterialSymbol(icon!, size: ErgenSize.iconMd, color: ErgenColors.inkTertiary),
              const SizedBox(width: ErgenSpacing.sm),
            ],
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ErgenType.body,
              ),
            ),
            if (trailing != null)
              trailing!
            else ...[
              if (value != null) ...[
                const SizedBox(width: ErgenSpacing.sm),
                // 必须用 Expanded：Flexible 是松约束，短值只会占自身宽度，
                // 剩下的空间被留在行尾，文字看起来就没有贴右。撑满分到的
                // 空间后，textAlign.end 才能让长短不同的值对齐同一条右边界。
                Expanded(
                  child: Text(
                    value!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: ErgenType.bodySmall.copyWith(color: ErgenColors.inkTertiary),
                  ),
                ),
              ],
              if (showChevron) ...[
                const SizedBox(width: ErgenSpacing.xxs),
                const MaterialSymbol('chevron_right', size: ErgenSize.iconXs, color: ErgenColors.inkFaint),
              ],
            ],
          ],
        ),
      ),
    );

    if (onTap == null) return content;

    return Material(
      color: ErgenColors.surfacePrimary,
      child: InkWell(
        onTap: onTap,
        splashColor: ErgenColors.surfaceMuted,
        highlightColor: ErgenColors.surfaceMuted,
        child: content,
      ),
    );
  }
}

/// 把若干 [ErgenListRow] 装进一张白卡，行间自动插分隔线。
class ErgenListCard extends StatelessWidget {
  const ErgenListCard({
    super.key,
    required this.rows,
    this.margin = const EdgeInsets.fromLTRB(
      ErgenSpacing.page,
      ErgenSpacing.sm,
      ErgenSpacing.page,
      0,
    ),
  });

  final List<Widget> rows;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var i = 0; i < rows.length; i++) {
      if (i > 0) {
        children.add(
          const Divider(
            height: 1,
            thickness: 1,
            indent: 48,
            color: ErgenColors.borderSoft,
          ),
        );
      }
      children.add(rows[i]);
    }

    return ContainerCard(
      margin: margin,
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

/// 分区标题 + 页面左右边距。`SectionTitle` 自身带 `top: 16`。
class ErgenSectionTitle extends StatelessWidget {
  const ErgenSectionTitle(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: ErgenSpacing.page),
      child: SectionTitle(title, trailing: trailing),
    );
  }
}

/// 卡片里的「标签 + 多行值」块，用于地址、备注这类不适合挤在一行里的字段。
class ErgenInfoBlock extends StatelessWidget {
  const ErgenInfoBlock({
    super.key,
    required this.label,
    required this.value,
    this.trailing,
  });

  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(ErgenSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: ErgenType.labelMd.copyWith(color: ErgenColors.inkSecondary),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: ErgenSpacing.xxs),
          Text(value, style: ErgenType.body),
        ],
      ),
    );
  }
}
