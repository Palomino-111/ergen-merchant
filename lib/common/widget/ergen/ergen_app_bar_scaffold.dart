import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_size.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/theme/system_ui_overlay.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/material_symbol.dart';

/// ERGEN v3 顶栏（`PreferredSizeWidget`）。
///
/// 规格（`DESIGN.md` §4.1）：
/// - 高 44；背景 `canvas`；无阴影；
/// - 标题居中，字号读 `appBarTheme.titleTextStyle`（当前为 `headlineSm` 18/400）；
/// - 左侧返回 44×44 热区，图标 22；右侧图标 22。
///
/// 兼容说明：
/// - 默认高度从 60 收紧到 44，仍可用 [toolbarHeight] 覆盖（例如首页传 0 表示不使用顶栏）。
/// - [titleStyle] 只覆盖传入的字段，其余沿用主题的顶栏标题样式。
class AppBarScaffold extends StatelessWidget implements PreferredSizeWidget {
  /// 默认顶栏高度 44。
  static const double appBarHeight = ErgenSpacing.appBar;

  final SystemUiOverlayStyle? systemOverlayStyle;
  final Color backgroundColor;
  final double toolbarHeight;
  final double elevation;
  final double titleSpacing;
  final double leadingWidth;
  final Widget? leading;
  final Widget? title;
  final String? titleString;

  /// 覆盖标题默认样式（默认 17/600 主题色）。只在传入的字段上生效。
  final TextStyle? titleStyle;
  final List<Widget>? actions;
  final bool centerTitle;

  const AppBarScaffold({
    super.key,
    this.systemOverlayStyle,
    this.backgroundColor = ErgenColors.canvas,
    this.toolbarHeight = appBarHeight,
    this.elevation = 0,
    this.titleSpacing = 0,
    this.leadingWidth = ErgenSpacing.appBar,
    this.leading,
    this.title,
    this.titleString,
    this.titleStyle,
    this.actions,
    this.centerTitle = true,
  });

  @override
  Size get preferredSize => Size.fromHeight(toolbarHeight);

  @override
  Widget build(BuildContext context) {
    // 高度为 0 的页面（如首页自带大标题）不渲染任何顶栏内容。
    final collapsed = toolbarHeight <= 0;

    return AppBar(
      systemOverlayStyle:
          systemOverlayStyle ?? defaultSystemUiOverlayStyle(context),
      backgroundColor: backgroundColor,
      toolbarHeight: toolbarHeight,
      elevation: elevation,
      scrolledUnderElevation: 0,
      titleSpacing: titleSpacing,
      leadingWidth: leadingWidth,
      centerTitle: centerTitle,
      leading: collapsed ? null : (leading ?? _buildDefaultLeading(context)),
      title: collapsed ? null : (title ?? _buildTitle(context)),
      actions: collapsed ? null : _buildActions(),
    );
  }

  /// 默认返回：44×44 热区、图标 22、距左 16。
  Widget _buildDefaultLeading(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: ErgenSpacing.page),
      child: Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(
          width: ErgenSpacing.appBar,
          height: ErgenSpacing.appBar,
          child: IconButton(
            tooltip: '返回',
            padding: EdgeInsets.zero,
            iconSize: ErgenSize.iconMd,
            splashRadius: ErgenSize.iconMd,
            icon: MaterialSymbol(
              'arrow_back_ios_new',
              size: ErgenSize.iconXs,
              color: Theme.of(context).colorScheme.onSurface,
            ),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
      ),
    );
  }

  /// 默认标题：读主题 `appBarTheme.titleTextStyle`（当前为 `headlineSm` 18/400），
  /// 未设置时 fallback 到 `headlineSm`。单行省略、居中。
  Widget _buildTitle(BuildContext context) {
    if (titleString == null) return const SizedBox.shrink();

    final baseStyle =
        Theme.of(context).appBarTheme.titleTextStyle ?? ErgenType.headlineSm;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: ErgenSpacing.md),
      child: Center(
        child: Text(
          titleString!,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: baseStyle.merge(titleStyle),
        ),
      ),
    );
  }

  /// 右侧占位：宽度至少等于 [leadingWidth]，让标题左右对称居中。
  ///
  /// 没有 actions 时若只留 16 的边距，左 60 / 右 16 不对称，标题会向右偏约 22px。
  List<Widget> _buildActions() {
    final List<Widget>? actions = this.actions;
    if (actions == null || actions.isEmpty) {
      return <Widget>[SizedBox(width: leadingWidth)];
    }
    return <Widget>[
      ConstrainedBox(
        constraints: BoxConstraints(minWidth: leadingWidth),
        child: Align(
          alignment: Alignment.centerRight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ...actions,
              const SizedBox(width: ErgenSpacing.xs),
            ],
          ),
        ),
      ),
    ];
  }
}
