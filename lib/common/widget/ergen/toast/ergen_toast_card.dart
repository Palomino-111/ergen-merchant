import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:flutter/material.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_loading_indicator.dart';

/// Toast 的三种形态。
///
/// **这是全库唯一允许分叉的地方**：三种形态的差异只允许写进 [_ToastStyle]，
/// 入口函数（`toast_utils.dart`）不得再自带配色、圆角、字阶、内边距。
///
/// 之所以要三种，是**语义互斥**，不是造型偏好：
/// - [message]：不阻塞、2 秒自己走。告诉用户"刚才那件事成了/没成"。
/// - [waiting]：阻塞、不自动消失。占住屏幕等异步结果（支付、云端恢复）。
///   并进 [message] 会让支付等待 2 秒就自己消失，用户能点穿遮罩。
/// - [push]：顶部、长时、可点。承载推送这种"需要跳转"的横幅。
///   并进 [message] 会丢掉点击跳转与 8 秒停留。
///
/// 三者共用同一张卡片、同一个 overlay 通道、同一套 token，
/// 所以是「一套实现 + 三个 preset」，不是三套实现。
enum ErgenToastKind {
  /// 普通提示：`ink` 底、白字 12、r12，底部悬浮 16。
  message,

  /// 等待提示：白卡 r24、品牌 loading + 打字机文案，居中，靠 `closeAllLoading()` 关闭。
  waiting,

  /// 推送横幅：`ink` 底、顶部滑入、标题 14/600，可点、可滑动关闭。
  push,
}

/// 全库唯一的 Toast 卡片。
///
/// 布局、圆角、阴影、字阶、内边距全部来自 [_ToastStyle]，调用点不需要也无法覆盖；
/// 需要新造型时加 [ErgenToastKind]，不要在页面里手搓第二个 Toast。
class ErgenToastCard extends StatelessWidget {
  const ErgenToastCard({
    super.key,
    required this.kind,
    required this.title,
    this.subtitle,
    this.icon,
    this.iconColor,
    this.speed = const Duration(milliseconds: 300),
    this.pause = const Duration(milliseconds: 1000),
  });

  /// 卡片容器（底色/圆角/阴影所在的那层）的固定 Key，供测试断言令牌，不参与布局。
  static const Key surfaceKey = ValueKey('ergen-toast-surface');

  final ErgenToastKind kind;

  /// 主文案；[ErgenToastKind.waiting] 下是打字机循环播放的那句等待语。
  final String title;

  /// 副文案，仅 [ErgenToastKind.message] / [ErgenToastKind.push] 使用。
  final String? subtitle;

  /// 可选字体图标，显示在标题上方（[ErgenToastKind.waiting] 不使用）。
  final IconData? icon;

  /// 图标颜色，默认跟随形态的前景色。
  final Color? iconColor;

  /// 仅 [ErgenToastKind.waiting] 生效：打字机每个字的间隔。
  final Duration speed;

  /// 仅 [ErgenToastKind.waiting] 生效：两轮动画之间的停顿。
  final Duration pause;

  @override
  Widget build(BuildContext context) {
    final style = _ToastStyle.of(kind, hasSubtitle: subtitle != null);
    final card = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: style.maxWidth),
      child: Container(
        key: surfaceKey,
        padding: style.padding,
        decoration: BoxDecoration(
          color: style.background,
          borderRadius: BorderRadius.circular(style.radius),
          boxShadow: style.elevation,
        ),
        child: _buildBody(style),
      ),
    );

    // 居中形态自带四周留白；贴边形态按方向留安全区。
    if (kind == ErgenToastKind.waiting) {
      return Padding(padding: const EdgeInsets.all(ErgenSpacing.md), child: card);
    }
    final isTop = kind == ErgenToastKind.push;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        ErgenSpacing.md,
        isTop ? ErgenSpacing.md : 0,
        ErgenSpacing.md,
        isTop ? 0 : ErgenSpacing.md,
      ),
      child: SafeArea(top: isTop, bottom: !isTop, child: card),
    );
  }

  Widget _buildBody(_ToastStyle style) {
    if (kind == ErgenToastKind.waiting) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ErgenLoadingIndicator(size: 64),
          const SizedBox(height: ErgenSpacing.md),
          AnimatedTextKit(
            animatedTexts: [
              TyperAnimatedText(
                title,
                textAlign: TextAlign.center,
                textStyle: style.titleStyle,
                speed: speed,
                curve: Curves.fastEaseInToSlowEaseOut,
              ),
            ],
            pause: pause,
            repeatForever: true,
            stopPauseOnTap: false,
            displayFullTextOnTap: false,
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 22, color: iconColor ?? style.foreground),
          const SizedBox(height: ErgenSpacing.xs),
        ],
        Text(title, textAlign: TextAlign.center, style: style.titleStyle),
        if (subtitle != null) ...[
          const SizedBox(height: ErgenSpacing.xs),
          Text(subtitle!, textAlign: TextAlign.center, style: style.subtitleStyle),
        ],
      ],
    );
  }
}

/// 形态 → 令牌的唯一映射表。
///
/// 新增形态只改这里；`_ToastStyle` 之外的任何地方都不该出现颜色/圆角/字号字面量。
class _ToastStyle {
  const _ToastStyle({
    required this.background,
    required this.foreground,
    required this.radius,
    required this.maxWidth,
    required this.padding,
    required this.elevation,
    required this.titleStyle,
    required this.subtitleStyle,
  });

  final Color background;
  final Color foreground;
  final double radius;
  final double maxWidth;
  final EdgeInsetsGeometry padding;
  final List<BoxShadow> elevation;
  final TextStyle titleStyle;
  final TextStyle subtitleStyle;

  static _ToastStyle of(ErgenToastKind kind, {required bool hasSubtitle}) {
    const white = ErgenColors.onAction;
    final muted = white.withValues(alpha: 0.7);
    switch (kind) {
      case ErgenToastKind.message:
        return _ToastStyle(
          background: ErgenColors.ink,
          foreground: white,
          radius: ErgenRadius.md,
          maxWidth: 361,
          padding: EdgeInsets.symmetric(
            horizontal: ErgenSpacing.md,
            vertical: hasSubtitle ? ErgenSpacing.lg : ErgenSpacing.md,
          ),
          elevation: ErgenElevation.floating,
          titleStyle: ErgenType.caption.copyWith(
            color: white,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.none,
          ),
          subtitleStyle: ErgenType.caption.copyWith(
            color: muted,
            decoration: TextDecoration.none,
          ),
        );
      case ErgenToastKind.waiting:
        return _ToastStyle(
          background: ErgenColors.surfacePrimary,
          foreground: ErgenColors.ink,
          radius: ErgenRadius.xxl,
          maxWidth: 320,
          padding: const EdgeInsets.all(ErgenSpacing.xl),
          elevation: ErgenElevation.modal,
          titleStyle: ErgenType.body.copyWith(fontWeight: FontWeight.w600),
          subtitleStyle: ErgenType.caption.copyWith(color: ErgenColors.inkSecondary),
        );
      case ErgenToastKind.push:
        return _ToastStyle(
          background: ErgenColors.ink,
          foreground: white,
          radius: ErgenRadius.md,
          maxWidth: 361,
          padding: const EdgeInsets.symmetric(
            horizontal: ErgenSpacing.md,
            vertical: ErgenSpacing.md,
          ),
          elevation: ErgenElevation.floating,
          titleStyle: ErgenType.bodySmall.copyWith(
            color: white,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.none,
          ),
          subtitleStyle: ErgenType.caption.copyWith(
            color: muted,
            decoration: TextDecoration.none,
          ),
        );
    }
  }
}
