import 'package:flutter/material.dart';

import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';

/// 统一的按压反馈：按下缩到 [ErgenMotion.pressScale]，松开回弹。
///
/// 规格见 `DESIGN.md` §4.16：全站只有这一条按压动作，时长
/// [ErgenMotion.press]、曲线 [ErgenMotion.standard]。系统关闭动画时缩回 1。
///
/// 只包「可点」的东西（按钮、Tab、可点卡片）；展示型卡片不要包，
/// 否则整页都在抖。
///
/// 用 [Listener] 而不是 GestureDetector：不参与手势竞技场，
/// 里面的 InkWell / 按钮照常收到点击。
class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    this.enabled = true,
    this.scale = ErgenMotion.pressScale,
  });

  /// 被包裹的内容。
  final Widget child;

  /// 为 false 时完全不响应（禁用态按钮用）。
  final bool enabled;

  /// 按下时的缩放比例。
  final double scale;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _set(bool value) {
    if (!widget.enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1,
        duration: reduceMotion ? Duration.zero : ErgenMotion.press,
        curve: ErgenMotion.standard,
        child: widget.child,
      ),
    );
  }
}
