import 'package:flutter/material.dart';

/// 让 [child] 里的 `TextField` 不再绘制主题自带的填充与描边。
///
/// 用在「外壳本身就是输入框视觉边界」的胶囊输入框上：全局
/// `AppTheme.inputDecorationTheme`（`lib/core/theme/app_theme.dart`）给所有
/// 输入框加了 `filled: true` 白底 + 各态 `OutlineInputBorder`（r12、1px），
/// 而调用方通常只写 `border: InputBorder.none` —— 它只覆盖 `border`，
/// 实际渲染走 `enabledBorder` / `focusedBorder`，于是胶囊里会再套一圈圆角
/// 输入框（2026-11 备注框、档案页身高/体重/年龄输入框均为此问题）。
///
/// 包一层本组件即可在组件内中和，调用方不必逐个写下 6 个状态边框。
class BorderlessField extends StatelessWidget {
  /// 通常是 `TextField`，也可以是包着它的 `Stack` / `Row`。
  final Widget child;

  const BorderlessField({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
        ),
      ),
      child: child,
    );
  }
}
