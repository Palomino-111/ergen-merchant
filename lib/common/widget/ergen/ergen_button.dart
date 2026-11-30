import 'package:flutter/material.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/pressable_scale.dart';

/// ERGEN v3 按钮风格。
enum ErgenButtonVariant {
  /// 主操作：炭黑底 + 白字（提交、确认、支付）。
  primary,

  /// 次操作：白底 + 1px 强描边（取消、次要操作）。
  secondary,

  /// 文字操作：深绿 14/600（“查看全部”“修改”）。
  ghost,

  /// 危险操作：浅红底 + 危险色文字/描边（删除、退出）。
  danger,
}

/// ERGEN v3 统一按钮。
///
/// 规格（`DESIGN.md` §4.3）：
/// - primary / secondary / danger：高 48、r16、15/600；
/// - ghost：高 44、14/600、无底色；
/// - 禁用：`disabled` 底 + 半透明白字（次要风格降到 `surfaceMuted` + `inkTertiary`）；
/// - 最小点击区 44×44；并排时由调用方用等宽 + 12 间距排布。
///
/// 铁律：主按钮永远炭黑白字，不使用青柠底白字。
class ErgenButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final ErgenButtonVariant variant;

  /// 文案左侧图标（可选）。
  final IconData? icon;

  /// 文案左侧的自定义图形（可选，优先级高于 [icon]）。
  ///
  /// 用于 `SvgPicture` 这类不是 [IconData] 的资产；颜色需调用方自己按 variant 处理。
  final Widget? leading;

  /// 是否占满可用宽度。
  final bool expand;

  /// 加载中：显示 18 圆环并禁用点击。
  final bool isLoading;

  /// 覆盖默认高度（primary/secondary/danger 48，ghost 44）。
  final double? height;

  /// 覆盖默认左右内边距（默认 20）；窄容器内可收到 12。
  final EdgeInsetsGeometry? contentPadding;

  /// 覆盖文案字阶（默认 primary/secondary/danger 用 `labelSm` 12/600、
  /// ghost 用 `bodySmall` 14/400）。准入页等大按钮传 `ErgenType.headlineSm`
  /// 或 `ErgenType.button`（15/600）；颜色仍按 variant 覆盖。
  final TextStyle? labelStyle;

  const ErgenButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = ErgenButtonVariant.primary,
    this.icon,
    this.leading,
    this.expand = false,
    this.isLoading = false,
    this.height,
    this.contentPadding,
    this.labelStyle,
  });

  bool get _enabled => onPressed != null && !isLoading;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = _resolvePalette(isDark);

    final resolvedHeight = height ??
        (variant == ErgenButtonVariant.ghost
            ? ErgenSpacing.appBar
            : ErgenSpacing.button);

    final textStyle =
        (labelStyle ??
                (variant == ErgenButtonVariant.ghost
                    ? ErgenType.bodySmall
                    : ErgenType.labelSm))
            .copyWith(
      color: palette.foreground,
      fontWeight: labelStyle?.fontWeight ?? FontWeight.w600,
    );

    final leadingWidget = isLoading
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(palette.foreground),
            ),
          )
        : (leading ??
            (icon == null
                ? null
                : Icon(icon, size: 20, color: palette.foreground)));

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (leadingWidget != null) ...[
          leadingWidget,
          const SizedBox(width: ErgenSpacing.xs),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textStyle,
          ),
        ),
      ],
    );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ErgenRadius.button),
      side: palette.border,
    );

    Widget button = SizedBox(
      height: resolvedHeight,
      child: Material(
        color: palette.background,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _enabled ? onPressed : null,
          child: Padding(
            padding: contentPadding ??
                const EdgeInsets.symmetric(horizontal: ErgenSpacing.lg),
            child: Center(child: content),
          ),
        ),
      ),
    );

    if (expand) {
      button = SizedBox(width: double.infinity, child: button);
    }

    return Semantics(
      button: true,
      enabled: _enabled,
      child: PressableScale(enabled: _enabled, child: button),
    );
  }

  _ErgenButtonPalette _resolvePalette(bool isDark) {
    if (!_enabled) {
      return _ErgenButtonPalette(
        background: variant == ErgenButtonVariant.primary
            ? ErgenColors.disabled
            : ErgenColors.surfaceMuted,
        foreground: variant == ErgenButtonVariant.primary
            ? ErgenColors.onAction.withValues(alpha: 0.5)
            : ErgenColors.inkTertiary,
        border: variant == ErgenButtonVariant.secondary
            ? const BorderSide(color: ErgenColors.borderSoft)
            : BorderSide.none,
      );
    }

    switch (variant) {
      case ErgenButtonVariant.primary:
        return _ErgenButtonPalette(
          background: isDark ? ErgenColors.brandLime : ErgenColors.action,
          foreground: isDark ? ErgenColors.brandOnLime : ErgenColors.onAction,
          border: BorderSide.none,
        );
      case ErgenButtonVariant.secondary:
        return _ErgenButtonPalette(
          background:
              isDark ? ErgenColors.darkCard : ErgenColors.surfacePrimary,
          foreground: isDark ? ErgenColors.darkTextPrimary : ErgenColors.ink,
          border: BorderSide(
            color: isDark ? ErgenColors.darkBorder : ErgenColors.borderStrong,
          ),
        );
      case ErgenButtonVariant.ghost:
        return _ErgenButtonPalette(
          background: Colors.transparent,
          foreground:
              isDark ? ErgenColors.brandSoftStrong : ErgenColors.brandInk,
          border: BorderSide.none,
        );
      case ErgenButtonVariant.danger:
        return _ErgenButtonPalette(
          background: isDark
              ? ErgenColors.danger.withValues(alpha: 0.16)
              : ErgenColors.dangerSoft,
          foreground: ErgenColors.danger,
          border: BorderSide(
            color: ErgenColors.danger.withValues(alpha: 0.24),
          ),
        );
    }
  }
}

class _ErgenButtonPalette {
  final Color background;
  final Color foreground;
  final BorderSide border;

  const _ErgenButtonPalette({
    required this.background,
    required this.foreground,
    required this.border,
  });
}
