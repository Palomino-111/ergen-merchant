import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/pressable_scale.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/material_symbol.dart';

/// 浮动胶囊底栏的总高（不含底部安全区）：上下各 12 + 胶囊 56。
///
/// 与 `MainPage` 的 `bottomNavigationBar` 实际占位一致；页面自己加底部内边距、
/// 或测试断言栏高时用这个常量，不要再写 80 之类的裸数字。
const double kFloatingBottomBarHeight =
    ErgenSpacing.sm * 2 + CapsuleTabBar.capsuleHeight;

/// 胶囊里的一个真 tab。
///
/// [icon] 是 Material Symbols Outlined 的连字名（如 `'inventory_2'`、`'person'`），
/// 渲染走 [MaterialSymbol]，颜色由底栏按选中态传入。
///
/// 商家端不用消费端的自绘 SVG 图标集（D1 决策）：不引入 `flutter_svg`、不打包
/// `assets/icon/*.svg`，图标统一走已随包分发的 Material Symbols 字体。
class CapsuleTabItem {
  const CapsuleTabItem({required this.icon, required this.label});

  final String icon;
  final String label;
}

/// 白底大胶囊：装 2~4 个真 tab，选中态是炭黑胶囊块，切换时滑过去。
///
/// 规格见 `DESIGN.md` §4.2（云端 D-075 方案）与 §12.4（本仓库落地值）：
/// - 胶囊高 56、圆角 pill、白底 + 双层 `ErgenElevation.card`，无描边；
/// - 每段默认 88 宽（窄屏会按可用宽度收缩，最低 [minSegmentWidth]），内边距 4；
/// - 段内 = 图标 18 + 间隙 4 + 文字 12/600，选中 `surfacePrimary`、未选中 `inkTertiary`；
/// - 选中块 200ms（`ErgenMotion.state`）滑到目标段。
///
/// 宽度自适应：外层用 `Flexible` 包住即可，[LayoutBuilder] 会按剩余宽度算段宽，
/// 避免 360dp 屏上「3 段 × 88 + AI 圆钮」横向溢出。
class CapsuleTabBar extends StatelessWidget {
  const CapsuleTabBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  }) : assert(items.length >= 2);

  final List<CapsuleTabItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// 胶囊高度。
  static const double capsuleHeight = 56;

  /// 单段最大宽度（宽屏上限）。
  static const double maxSegmentWidth = 88;

  /// 单段最小宽度（窄屏下限，再小文字就挤了）。
  static const double minSegmentWidth = 64;

  /// 选中块与胶囊边缘的间隙。
  static const double innerGap = 4;

  /// 选中块高度：56 − 4×2 = 48。
  static const double _indicatorHeight = capsuleHeight - innerGap * 2;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth;
        final segmentWidth = available.isFinite
            ? math.min(
                maxSegmentWidth,
                math.max(
                  minSegmentWidth,
                  (available - innerGap * 2) / items.length,
                ),
              )
            : maxSegmentWidth;

        return DecoratedBox(
          decoration: BoxDecoration(
            color: ErgenColors.surfacePrimary,
            borderRadius: BorderRadius.circular(ErgenRadius.pill),
            boxShadow: ErgenElevation.card,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(ErgenRadius.pill),
            child: Material(
              type: MaterialType.transparency,
              child: SizedBox(
                width: segmentWidth * items.length + innerGap * 2,
                height: capsuleHeight,
                child: Stack(
                  children: [
                    AnimatedPositioned(
                      duration: ErgenMotion.state,
                      curve: ErgenMotion.standard,
                      left: innerGap + selectedIndex * segmentWidth,
                      top: innerGap,
                      width: segmentWidth,
                      height: _indicatorHeight,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: ErgenColors.ink,
                          borderRadius: BorderRadius.circular(ErgenRadius.pill),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < items.length; i++)
                          _buildSegment(
                            context,
                            index: i,
                            width: segmentWidth,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSegment(
    BuildContext context, {
    required int index,
    required double width,
  }) {
    final item = items[index];
    final selected = index == selectedIndex;
    // 选中段是炭黑块，字/图标反过来用白（surfacePrimary）；
    // 未选中用 inkTertiary：青柠在白底只有 2.6:1，不能做文字色。
    final color =
        selected ? ErgenColors.surfacePrimary : ErgenColors.inkTertiary;

    return SizedBox(
      width: width,
      height: capsuleHeight,
      child: Semantics(
        button: true,
        selected: selected,
        label: item.label,
        child: InkWell(
          onTap: selected ? null : () => onSelected(index),
          // 选中段不要 splash：炭黑块已经是"按下过"的视觉。
          splashFactory: selected ? NoSplash.splashFactory : null,
          child: PressableScale(
            enabled: !selected,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                MaterialSymbol(item.icon, size: 18, color: color),
                const SizedBox(width: ErgenSpacing.xxs),
                Flexible(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ErgenType.labelMd.copyWith(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 深绿渐变正圆：AI（轻禾）的独立入口，不占 tab。
///
/// 规格见 `DESIGN.md` §4.2：⌀56、`brandDeep → ink` 渐变底、1px 青柠 20% 内描边、
/// 青柠 18% 柔光投影、图标 24 用 `brandLime`。点它 push 全屏 `/ai-chat`。
class AiCapsuleButton extends StatelessWidget {
  const AiCapsuleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.label = '轻禾',
  });

  /// Material Symbols 连字名。
  final String icon;
  final VoidCallback onTap;

  /// 无障碍读屏文案（圆钮没有可见文字）。
  final String label;

  /// 圆钮直径。
  static const double size = 56;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [ErgenColors.brandDeep, ErgenColors.ink],
          ),
          border: Border.all(
            color: ErgenColors.brandLime.withValues(alpha: 0.20),
          ),
          boxShadow: [
            BoxShadow(
              color: ErgenColors.brandLime.withValues(alpha: 0.18),
              blurRadius: 16,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: PressableScale(
              child: SizedBox(
                width: size,
                height: size,
                child: Center(
                  child: MaterialSymbol(
                    icon,
                    size: 24,
                    color: ErgenColors.brandLime,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
