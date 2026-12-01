import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_size.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';

/// ERGEN 输入框：白底、52 高、r12、1px `borderStrong`，聚焦 1.5 `focusRing`。
///
/// `DESIGN.md` §3.5「输入 52/r12/borderStrong，聚焦 1.5 focusRing」。
/// 表单里不要再用裸 `TextField`：主题的 `inputDecorationTheme` 是
/// `useMaterial3: false` 的下划线样式，视觉上和卡片语言对不上。
class ErgenTextField extends StatelessWidget {
  const ErgenTextField({
    super.key,
    this.controller,
    this.hintText,
    this.label,
    this.keyboardType,
    this.obscureText = false,
    this.maxLines = 1,
    this.minLines,
    this.onChanged,
    this.textInputAction,
    this.inputFormatters,
    this.suffix,
    this.enabled = true,
    this.focusNode,
    this.autofocus = false,
  });

  final TextEditingController? controller;
  final String? hintText;

  /// 输入框上方的标签（`labelMd`，灰色）。
  final String? label;

  final TextInputType? keyboardType;
  final bool obscureText;
  final int maxLines;
  final int? minLines;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final Widget? suffix;
  final bool enabled;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      autofocus: autofocus,
      keyboardType: keyboardType,
      obscureText: obscureText,
      maxLines: obscureText ? 1 : maxLines,
      minLines: minLines,
      onChanged: onChanged,
      inputFormatters: inputFormatters,
      textInputAction: textInputAction,
      style: ErgenType.body.copyWith(
        color: enabled ? ErgenColors.ink : ErgenColors.inkTertiary,
      ),
      cursorColor: ErgenColors.focusRing,
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: enabled ? ErgenColors.surfacePrimary : ErgenColors.surfaceMuted,
        hintText: hintText,
        hintStyle: ErgenType.body.copyWith(color: ErgenColors.inkFaint),
        suffixIcon: suffix,
        suffixIconColor: ErgenColors.inkTertiary,
        contentPadding: EdgeInsets.symmetric(
          horizontal: ErgenSpacing.md,
          vertical: maxLines > 1 ? ErgenSpacing.sm : 14,
        ),
        enabledBorder: _border(ErgenColors.borderStrong, ErgenSize.hairline),
        border: _border(ErgenColors.borderStrong, ErgenSize.hairline),
        disabledBorder: _border(ErgenColors.borderSoft, ErgenSize.hairline),
        focusedBorder: _border(ErgenColors.focusRing, ErgenSize.borderThin),
      ),
    );

    if (label == null) return field;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label!,
          style: ErgenType.labelMd.copyWith(color: ErgenColors.inkSecondary),
        ),
        const SizedBox(height: ErgenSpacing.xs),
        field,
      ],
    );
  }

  static OutlineInputBorder _border(Color color, double width) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(ErgenRadius.input),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
