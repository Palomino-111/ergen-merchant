import 'package:flutter/material.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/ergen_theme.dart';

/// ERGEN v3 通用卡片。
///
/// 默认规格（`DESIGN.md` §4.4 / §6）：
/// - 白底 `surfacePrimary`、圆角 20、**无描边**、两层中性阴影 `ErgenElevation.card`
///   （深色模式额外保留 `darkBorder` 描边）；
/// - 内边距由调用方决定（本项目大量卡片自带分组内边距，默认不强制 20）。
///
/// 深色模式下通过 [ErgenGlass] 主题扩展自动切换到 `darkCard` / `darkBorder`。
/// 任一显式传入的 `color` / `border` / `borderRadius` / `boxShadow` 优先生效，
/// 传 `boxShadow: []` 可显式去掉阴影。
class ContainerCard extends StatelessWidget {
  final Widget? child;
  final Color? color;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final AlignmentGeometry? alignment;
  final BorderRadiusGeometry? borderRadius;
  final List<BoxShadow>? boxShadow;
  final BoxConstraints? constraints;
  final Decoration? decoration;
  final Decoration? foregroundDecoration;
  final Clip clipBehavior;
  final Matrix4? transform;
  final AlignmentGeometry? transformAlignment;

  /// 自定义描边；亮色默认无描边（深色模式 `darkBorder`）。
  final BoxBorder? border;

  const ContainerCard({
    super.key,
    this.child,
    this.color,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.alignment,
    this.borderRadius,
    this.boxShadow,
    this.constraints,
    this.decoration,
    this.foregroundDecoration,
    this.clipBehavior = Clip.none,
    this.transform,
    this.transformAlignment,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    Decoration? finalDecoration;

    if (decoration != null) {
      finalDecoration = decoration;
    } else {
      final theme = Theme.of(context);
      final glass = theme.extension<ErgenGlass>();
      // 亮色：无描边，靠阴影分层；深色：深底上阴影看不出，保留描边分层。
      final isDark = theme.brightness == Brightness.dark;

      finalDecoration = BoxDecoration(
        color: color ?? glass?.color ?? ErgenColors.surfacePrimary,
        borderRadius: borderRadius ?? BorderRadius.circular(ErgenRadius.card),
        border: border ??
            (isDark
                ? Border.all(color: glass?.border ?? ErgenColors.darkBorder)
                : null),
        boxShadow: boxShadow ?? ErgenElevation.card,
      );
    }

    return Container(
      key: key,
      padding: padding,
      margin: margin,
      width: width,
      height: height,
      alignment: alignment,
      constraints: constraints,
      decoration: finalDecoration,
      foregroundDecoration: foregroundDecoration,
      clipBehavior: clipBehavior,
      transform: transform,
      transformAlignment: transformAlignment,
      child: child,
    );
  }
}
