import 'package:flutter/material.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_empty_state.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_loading_indicator.dart';

import 'load_state.dart';

/// 加载状态容器（loading / empty / error / loaded）。
///
/// - `loading`：品牌叶子加载动画（不铺满全屏）；
/// - `empty`：统一空态，文案可覆盖；
/// - `error`：统一错误态，传 [onRetry] 时显示“重试”；
/// - `success` / `initial` / `null`：渲染 [child]。
///
/// 所有分支共用 [AnimatedSwitcher] 做 240ms 淡入淡出，避免闪烁。
class LoadStatus extends StatelessWidget {
  final Widget child;
  final LoadState? loadState;

  /// 错误态重试回调；为空时不显示按钮（调用方自己处理重试入口）。
  final VoidCallback? onRetry;

  /// 空态文案覆盖。
  final String emptyTitle;
  final String? emptyDescription;
  final IconData emptyIcon;

  /// 错误态文案覆盖。
  final String errorTitle;
  final String errorDescription;

  const LoadStatus({
    super.key,
    this.loadState,
    required this.child,
    this.onRetry,
    this.emptyTitle = '暂无数据',
    this.emptyDescription,
    this.emptyIcon = Icons.inbox_outlined,
    this.errorTitle = '加载失败',
    this.errorDescription = '网络开小差了，请稍后重试',
  });

  @override
  Widget build(BuildContext context) {
    if (loadState == null) {
      return child;
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: _buildChildForState(loadState),
    );
  }

  Widget _buildChildForState(LoadState? currentState) {
    switch (currentState) {
      case LoadState.loading:
        return const KeyedSubtree(
          key: ValueKey('loading'),
          child: Center(child: ErgenLoadingIndicator(size: 40)),
        );
      case LoadState.empty:
        return KeyedSubtree(
          key: const ValueKey('empty'),
          child: ErgenEmptyState(
            icon: emptyIcon,
            title: emptyTitle,
            description: emptyDescription,
          ),
        );
      case LoadState.error:
        return KeyedSubtree(
          key: const ValueKey('error'),
          child: ErgenEmptyState(
            icon: Icons.wifi_off_rounded,
            title: errorTitle,
            description: errorDescription,
            actionLabel: onRetry == null ? null : '重试',
            onAction: onRetry,
          ),
        );
      case LoadState.success:
      case LoadState.initial:
      case null:
        return KeyedSubtree(
          key: const ValueKey('success'),
          child: child,
        );
    }
  }
}
