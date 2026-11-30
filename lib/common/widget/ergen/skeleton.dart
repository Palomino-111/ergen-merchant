import 'package:flutter/material.dart';

import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/container_card.dart';

/// 骨架屏基础块：一块灰底圆角占位。
///
/// 只做占位，不含动效；扫光由外层 [SkeletonShimmer] 统一驱动（一块动画扫全部子块，
/// 比每个块各跑一个 `AnimationController` 省得多）。
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 12,
    this.radius = ErgenRadius.sm,
    this.color,
  });

  /// 宽度；null 表示撑满父级（配合 `Expanded` 常用）。
  final double? width;

  final double height;

  /// 圆角，默认 8；卡片级占位传 `ErgenRadius.card`，胶囊状传 `ErgenRadius.pill`。
  final double radius;

  /// 底色，默认 `surfaceSunken`（与卡片描边同一套灰阶）。
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color ?? ErgenColors.surfaceSunken,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// 骨架屏白卡占位：和真实 [ContainerCard] 同规格（白底 + 1px 描边 + r20 + 同 padding）。
///
/// 用真组件而不是自己画一个盒子，是为了让骨架和内容的高度、圆角、描边永远一致，
/// 加载完成时不会跳一下。
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(ErgenSpacing.md),
    this.height,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// 固定高度（例如入口卡）；null 表示由内容撑开。
  final double? height;

  @override
  Widget build(BuildContext context) {
    return ContainerCard(
      padding: padding,
      height: height,
      child: child,
    );
  }
}

/// 骨架扫光：一道高光从左往右扫过所有子块。
///
/// - 系统关了动画（`MediaQuery.disableAnimations`）时退化成静态灰块，不闪；
/// - 用 [ShaderMask] + `srcATop`，只给已绘制的地方提亮，不会把卡片外的空白也涂白。
class SkeletonShimmer extends StatefulWidget {
  const SkeletonShimmer({
    super.key,
    required this.child,
    this.period = const Duration(milliseconds: 1200),
  });

  final Widget child;

  /// 扫一个来回的时长。
  final Duration period;

  @override
  State<SkeletonShimmer> createState() => _SkeletonShimmerState();
}

class _SkeletonShimmerState extends State<SkeletonShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  );

  @override
  void initState() {
    super.initState();
    _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 关掉动画时直接给静态骨架：低功耗模式 / 无障碍设置下不该有循环动画。
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      return widget.child;
    }

    final highlight = ErgenColors.surfacePrimary;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              highlight.withValues(alpha: 0),
              highlight.withValues(alpha: 0.55),
              highlight.withValues(alpha: 0),
            ],
            stops: [
              (t - 0.35).clamp(0.0, 1.0),
              t,
              (t + 0.35).clamp(0.0, 1.0),
            ],
          ).createShader(rect),
          child: child,
        );
      },
    );
  }
}
