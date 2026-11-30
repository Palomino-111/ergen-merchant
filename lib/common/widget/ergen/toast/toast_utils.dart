/// ERGEN Toast 的唯一入口。
///
/// 全库的轻提示都从这里出：一个模块、一个卡片（`ErgenToastCard`）、一个 overlay
/// 通道（`BotToast`）、一套 token。页面里**不要再**手写 `SnackBar`、
/// 不要再包 `ScaffoldMessenger`、也不要自己拼 `OverlayEntry` 做 toast。
///
/// 入口按语义分三族（形态差异全部收敛在 `ErgenToastKind`）：
/// - 文本：[showTextToast] + [showSuccessToast] / [showErrorToast] / [showInfoToast]
/// - 等待：[showPleaseWaitLoading]（阻塞，必须配 [closeAllLoading]）
/// - 推送：[showPushToast]（顶部、可点、可滑动关闭）
///
/// 注意：这些函数都不需要 `BuildContext` —— toast 挂在全局 overlay 上，
/// 生命周期与当前页面无关（所以才能在「弹完 toast 立刻跳页」的场景里存活）。
library;

import 'dart:math';

import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/toast/ergen_toast_card.dart';

// =============================================================================
// 文本提示（非阻塞，2 秒自动消失）
// =============================================================================

/// 普通提示：炭黑底 + 白字 12 + r12，底部悬浮 16。
///
/// [subtitle] 非空时显示两行（主标白、副标 70% 白）。
/// [icon] 非空时在标题上方显示一枚字体图标。
showTextToast(
  String text, {
  String? subtitle,
  IconData? icon,
  Color? iconColor,
  Duration duration = const Duration(seconds: 2),
}) {
  BotToast.showCustomText(
    align: Alignment.bottomCenter,
    duration: duration,
    toastBuilder: (cancelFunc) => ErgenToastCard(
      kind: ErgenToastKind.message,
      title: text,
      subtitle: subtitle,
      icon: icon,
      iconColor: iconColor,
    ),
  );
}

/// 成功态：对勾图标（白色，保证炭黑底上的对比度）。
showSuccessToast(String text, {String? subtitle}) {
  showTextToast(
    text,
    subtitle: subtitle,
    icon: Icons.check_circle_rounded,
    iconColor: ErgenColors.onAction,
  );
}

/// 失败态：感叹号图标（白色，同上）。
showErrorToast(String text, {String? subtitle}) {
  showTextToast(
    text,
    subtitle: subtitle,
    icon: Icons.error_rounded,
    iconColor: ErgenColors.onAction,
  );
}

/// 提示态：中性信息图标（如「没有更多数据了哦」）。
showInfoToast(String text, {String? subtitle}) {
  showTextToast(
    text,
    subtitle: subtitle,
    icon: Icons.info_rounded,
    iconColor: ErgenColors.onAction,
  );
}

// =============================================================================
// 推送横幅（顶部、8 秒、可点、可滑动关闭）
// =============================================================================

/// 前台收到推送时的横幅：与文本提示同一张卡片，改为顶部滑入。
///
/// [onTap] 非空时整卡可点：先收起横幅再回调（通常是路由跳转）。
/// 横滑 / 上滑都可关闭，符合通知的肌肉记忆。
showPushToast(
  String title, {
  String? subtitle,
  IconData? icon,
  VoidCallback? onTap,
  Duration duration = const Duration(seconds: 8),
}) {
  BotToast.showCustomNotification(
    align: Alignment.topCenter,
    duration: duration,
    enableSlideOff: true,
    dismissDirections: const [
      DismissDirection.horizontal,
      DismissDirection.up,
    ],
    toastBuilder: (cancelFunc) {
      final card = ErgenToastCard(
        kind: ErgenToastKind.push,
        title: title,
        subtitle: subtitle,
        icon: icon,
      );
      if (onTap == null) return card;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          cancelFunc();
          onTap();
        },
        child: card,
      );
    },
  );
}

// =============================================================================
// 等待提示（阻塞，不自动消失）
// =============================================================================

/// Loading 文案池：每次弹窗随机抽一条，让等待不再单调。
///
/// 文案统一偏短（4~8 字），因为卡片里用打字机动画，
/// 每个字符间隔一档 [Duration]；太长会来不及打完就被关闭。
const _loadingPhrases = <String>[
  '请稍等...',
  '马上就好...',
  '稍等我一下..',
  '正在努力奔跑...',
  '慢慢来，不急...',
  '飞速加载中...',
  '正在准备...',
  '奋力赶来中...',
  '冲刺中，稍候...',
  '马上就好啦...',
];

final _random = Random();

String _randomLoadingPhrase() =>
    _loadingPhrases[_random.nextInt(_loadingPhrases.length)];

/// 阻塞式等待提示：白卡 r24 + 品牌 loading + 打字机随机文案，居中。
///
/// 遮罩用 [ErgenColors.overlay]（与 `showDialog` 同源），不再用 bot_toast 默认的
/// `black26`。**必须**在异步流程结束后调用 [closeAllLoading]。
showPleaseWaitLoading({bool clickClose = false}) {
  BotToast.showCustomLoading(
    align: Alignment.center,
    clickClose: clickClose,
    backgroundColor: ErgenColors.overlay,
    toastBuilder: (cancelFunc) => ErgenToastCard(
      kind: ErgenToastKind.waiting,
      title: _randomLoadingPhrase(),
    ),
  );
}

/// 关闭所有等待提示。对已经关闭的加载无副作用，可以放心重复调用。
closeAllLoading() {
  BotToast.closeAllLoading();
}
