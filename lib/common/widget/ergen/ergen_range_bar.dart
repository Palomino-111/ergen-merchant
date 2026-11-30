import 'package:flutter/material.dart';

import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';

/// 区间条：把「推荐档落在能量区间内」画成一条带标记点的条。
///
/// 用在「你的方案」的结论卡与「套餐详情」的能量规格卡
/// （见 [18-visual-hierarchy.md] 规则 ④ 的变体：进度条的形态表达区间位置）。
///
/// - 轨道 `brandSoftStrong`，标记点 `brandLime` + 白描边；
/// - 点位按 [markerRatio] 真实比例放（1600 在 1450–1700 是 0.6）；
/// - 标签排一行：左低值、标记点正下方推荐值、右高值。
class ErgenRangeBar extends StatelessWidget {
  const ErgenRangeBar({
    super.key,
    required this.lowLabel,
    required this.highLabel,
    this.markerLabel,
    this.markerRatio = 0.6,
    this.height = 6,
  }) : assert(markerRatio >= 0 && markerRatio <= 1, 'markerRatio 必须在 0–1 之间');

  final String lowLabel;
  final String highLabel;

  /// 标记点下方的文案，如 `推荐 1600`；为空时只画两条端点标签。
  final String? markerLabel;

  final double markerRatio;
  final double height;

  @override
  Widget build(BuildContext context) {
    // Alignment.x = 0 → 居中；0.6 的比例对应 0.2。
    final alignX = markerRatio * 2 - 1;
    const labelStyle = ErgenType.labelSm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 14,
          child: Stack(
            alignment: Alignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(ErgenRadius.pill),
                child: Container(
                  width: double.infinity,
                  height: height,
                  color: ErgenColors.brandSoftStrong,
                ),
              ),
              Align(
                alignment: Alignment(alignX, 0),
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: ErgenColors.brandLime,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: ErgenColors.surfacePrimary,
                      width: 2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: ErgenSpacing.xxs),
        SizedBox(
          height: 16,
          child: Stack(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  lowLabel,
                  style: labelStyle.copyWith(color: ErgenColors.inkTertiary),
                ),
              ),
              if (markerLabel != null)
                Align(
                  alignment: Alignment(alignX, 0),
                  child: Text(
                    markerLabel!,
                    style: labelStyle.copyWith(
                      color: ErgenColors.brandInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  highLabel,
                  style: labelStyle.copyWith(color: ErgenColors.inkTertiary),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
