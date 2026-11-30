import 'package:flutter/material.dart';

import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';

/// 细分进度条（今日「本周进度」、订单详情「21 餐进度」）。
///
/// 规格（[DESIGN.md] §4 + v4 [18-visual-hierarchy.md] 规则 ④）：
/// - 高度 4–6，全圆角；
/// - 填充 `brandLime`，轨道 `borderStrong`；
/// - 左侧放标签、右侧放进度文案由调用方负责，本组件只管条。
class ErgenProgressBar extends StatelessWidget {
  const ErgenProgressBar({
    super.key,
    required this.value,
    this.height = 6,
    this.trackColor = ErgenColors.borderStrong,
    this.fillColor = ErgenColors.brandLime,
  }) : assert(value >= 0 && value <= 1, 'value 必须在 0–1 之间');

  /// 0–1。调用方负责先做 clamp，避免除零/越界。
  final double value;

  /// 条高，默认 6（今日/订单详情）；紧凑场景可传 4。
  final double height;

  final Color trackColor;
  final Color fillColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(ErgenRadius.pill),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: trackColor)),
              SizedBox(
                width: constraints.maxWidth * value,
                height: height,
                child: ColoredBox(color: fillColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 分段进度（健康问答 5 步）。
///
/// 已完成段用 `brandLime`，未完成段 `borderStrong`；段间 4 间距。
/// 只表达「第几步 / 共几步」，不显示百分比。
class ErgenStepProgress extends StatelessWidget {
  const ErgenStepProgress({
    super.key,
    required this.current,
    required this.total,
    this.height = 4,
    this.gap = ErgenSpacing.xxs,
  }) : assert(total > 0, 'total 必须大于 0');

  /// 已完成段数（1 起算）：第 1 步时传 1。
  final int current;

  final int total;
  final double height;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final done = current.clamp(0, total);
    return Row(
      children: [
        for (var i = 0; i < total; i++) ...[
          if (i > 0) SizedBox(width: gap),
          Expanded(
            child: Container(
              height: height,
              decoration: BoxDecoration(
                color:
                    i < done ? ErgenColors.brandLime : ErgenColors.borderStrong,
                borderRadius: BorderRadius.circular(ErgenRadius.pill),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
