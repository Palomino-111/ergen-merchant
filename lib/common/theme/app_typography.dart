import 'package:flutter/material.dart';

import 'app_colors.dart';

/// ERGEN 字体与字阶（Design System v3）。
///
/// 字体策略：
/// - 拉丁字母/数字：Plus Jakarta Sans（可变字体，`assets/fonts/PlusJakartaSans-Variable.ttf`）。
/// - 中文：系统苹方/思源黑体，通过 [fontFamilyFallback] 兜底。
///
/// 使用约定：
/// - 新代码用 [ErgenType] 的语义样式（display/h1/h2/headlineSm/body/...），
///   不要直接写 `TextStyle(fontSize: ...)`。
/// - 金额、热量、倒计时用 [number] / [numberLg] / [numberMd] / [numberSmall] / [numberXs]（等宽数字）。
/// - 正文默认 16，最小 14；辅助统一 12；中文不要出现 10px 及以下（角标数字除外）。
class ErgenType {
  ErgenType._();

  /// 主字体族（可变字体，权重通过 [FontVariation] 显式设置）。
  static const String fontFamily = 'PlusJakartaSans';

  /// 中文兜底字体链。
  static const List<String> fontFamilyFallback = <String>[
    'PingFang SC',
    'Hiragino Sans GB',
    'Noto Sans SC',
    'Microsoft YaHei',
  ];

  /// 等宽数字（金额/热量/倒计时）。
  static const List<FontFeature> tabularFigures = <FontFeature>[
    FontFeature('tnum'),
  ];

  static const List<FontVariation> _w400 = <FontVariation>[
    FontVariation('wght', 400),
  ];
  static const List<FontVariation> _w500 = <FontVariation>[
    FontVariation('wght', 500),
  ];
  static const List<FontVariation> _w600 = <FontVariation>[
    FontVariation('wght', 600),
  ];
  static const List<FontVariation> _w700 = <FontVariation>[
    FontVariation('wght', 700),
  ];

  /// 展示级标题：34/40，700。
  static const TextStyle display = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 34,
    height: 40 / 34,
    fontWeight: FontWeight.w700,
    fontVariations: _w700,
    letterSpacing: -0.4,
    color: ErgenColors.ink,
  );

  /// 装饰性大字：48/57.6，700，-0.5 字距（登录页「Hi~」等欢迎语）。
  /// 不属于常规字阶，只在准入类页面的大问候语上使用。
  static const TextStyle displayLg = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 48,
    height: 57.6 / 48,
    fontWeight: FontWeight.w700,
    fontVariations: _w700,
    letterSpacing: -0.5,
    color: ErgenColors.ink,
  );

  /// 页面主标题：28/34，700。
  static const TextStyle h1 = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 28,
    height: 34 / 28,
    fontWeight: FontWeight.w700,
    fontVariations: _w700,
    letterSpacing: -0.2,
    color: ErgenColors.ink,
  );

  /// 页面主标题：22/30，600。
  static const TextStyle h2 = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 22,
    height: 30 / 22,
    fontWeight: FontWeight.w600,
    fontVariations: _w600,
    letterSpacing: -0.2,
    color: ErgenColors.ink,
  );

  /// Stitch `headline-lg`：26/34，700，-0.02em。用于菜品名、大金额。
  static const TextStyle headlineLg = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 26,
    height: 34 / 26,
    fontWeight: FontWeight.w700,
    fontVariations: _w700,
    letterSpacing: -0.52,
    color: ErgenColors.ink,
  );

  /// Stitch `headline-md`：22/30，600，-0.01em。用于开屏标题、大模块标题。
  static const TextStyle headlineMd = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 22,
    height: 30 / 22,
    fontWeight: FontWeight.w600,
    fontVariations: _w600,
    letterSpacing: -0.22,
    color: ErgenColors.ink,
  );

  /// 卡片标题 / 弹层标题 / 区块标题：18/26，600。
  static const TextStyle headlineSm = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 18,
    height: 26 / 18,
    fontWeight: FontWeight.w600,
    fontVariations: _w600,
    color: ErgenColors.ink,
  );

  /// 小节标题：20/28，600（旧 token，新页面优先 [headlineSm]）。
  static const TextStyle h3 = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w600,
    fontVariations: _w600,
    letterSpacing: -0.1,
    color: ErgenColors.ink,
  );

  /// 正文：16/24，400。
  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    fontVariations: _w400,
    color: ErgenColors.ink,
  );

  /// 正文小一号：14/22，400。
  static const TextStyle bodySmall = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 14,
    height: 22 / 14,
    fontWeight: FontWeight.w400,
    fontVariations: _w400,
    color: ErgenColors.ink,
  );

  /// 说明文字：12/18，400。
  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 12,
    height: 18 / 12,
    fontWeight: FontWeight.w400,
    fontVariations: _w400,
    color: ErgenColors.inkSecondary,
  );

  /// Stitch `label-md`：12/18，500，+0.2 字距。用于胶囊、状态、链接。
  static const TextStyle labelMd = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 12,
    height: 18 / 12,
    fontWeight: FontWeight.w500,
    fontVariations: _w500,
    letterSpacing: 0.2,
    color: ErgenColors.inkSecondary,
  );

  /// Stitch `label-sm`：12/16，500，+0.2 字距。用于小胶囊、Tab 文字。
  static const TextStyle labelSm = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    fontVariations: _w500,
    letterSpacing: 0.2,
    color: ErgenColors.inkTertiary,
  );

  /// 在给定字阶上覆盖字重（变量字体必须同时改 `fontVariations`，
  /// 只写 `fontWeight` 在 Plus Jakarta Sans Variable 上不会变粗）。
  static TextStyle withWeight(TextStyle base, int weight) {
    return base.copyWith(
      fontWeight: switch (weight) {
        <= 400 => FontWeight.w400,
        <= 500 => FontWeight.w500,
        <= 600 => FontWeight.w600,
        _ => FontWeight.w700,
      },
      fontVariations: <FontVariation>[FontVariation('wght', weight.toDouble())],
    );
  }

  /// 按钮：15/20，600。
  static const TextStyle button = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    fontVariations: _w600,
    color: ErgenColors.onAction,
  );

  /// 金额/热量大字：32/40，700，等宽数字。
  static const TextStyle number = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 32,
    height: 40 / 32,
    fontWeight: FontWeight.w700,
    fontVariations: _w700,
    letterSpacing: -0.4,
    fontFeatures: tabularFigures,
    color: ErgenColors.ink,
  );

  /// 金额/指标小字：14/20，600，等宽数字（列表行内的热量、单价）。
  static const TextStyle numberXs = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    fontVariations: _w600,
    fontFeatures: tabularFigures,
    color: ErgenColors.ink,
  );

  /// 金额/指标中字：18/24，600，等宽数字。
  static const TextStyle numberSmall = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w600,
    fontVariations: _w600,
    fontFeatures: tabularFigures,
    color: ErgenColors.ink,
  );

  /// 金额/指标大字：20/28，600，等宽数字（身体数据、BMI 值）。
  /// 详情页/订单主价格（26/32，700，等宽）。
  static const TextStyle numberLg = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 26,
    height: 32 / 26,
    fontWeight: FontWeight.w700,
    fontVariations: _w700,
    letterSpacing: -0.2,
    fontFeatures: tabularFigures,
    color: ErgenColors.ink,
  );

  static const TextStyle numberMd = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w600,
    fontVariations: _w600,
    fontFeatures: tabularFigures,
    color: ErgenColors.ink,
  );

  /// Material [TextTheme] 映射，供 [ThemeData] 使用。
  static const TextTheme textTheme = TextTheme(
    displayLarge: display,
    displayMedium: h1,
    displaySmall: h2,
    headlineLarge: h1,
    headlineMedium: h2,
    headlineSmall: h3,
    titleLarge: h3,
    titleMedium: headlineSm,
    titleSmall: labelMd,
    bodyLarge: body,
    bodyMedium: bodySmall,
    bodySmall: caption,
    labelLarge: button,
    labelMedium: labelMd,
    labelSmall: labelSm,
  );
}
