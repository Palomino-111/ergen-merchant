import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// ERGEN 版下拉头 / 上拉尾。
///
/// 替换掉模板自带的两处：
/// - `PhoenixHeader/PhoenixFooter`：读 `colorScheme.primary` 做天空色，浅色主题下
///   会变成 `brandInk` 深绿方块，和 canvas 打架；
/// - `MaterialHeader/MaterialFooter`：阴影太重，且用的是中性灰。
///
/// 这里的取法：透明底 + `inkTertiary` 文案 + 细进度环，指示器默认落在
/// `canvas` 上，不加阴影、不加底色，和列表卡片保持同一层。
class ErgenRefresh {
  const ErgenRefresh._();

  static const IconThemeData _iconTheme = IconThemeData(
    color: ErgenColors.inkTertiary,
    size: 18,
  );

  static ClassicHeader header({
    IndicatorPosition position = IndicatorPosition.above,
    String dragText = '下拉刷新',
    String armedText = '松开刷新',
    String readyText = '刷新中…',
    String noMoreText = '没有更多',
  }) {
    return ClassicHeader(
      position: position,
      triggerOffset: ErgenSpacing.appBar,
      backgroundColor: const Color(0x00000000),
      showMessage: false,
      dragText: dragText,
      armedText: armedText,
      readyText: readyText,
      processingText: readyText,
      processedText: '已刷新',
      failedText: '刷新失败',
      noMoreText: noMoreText,
      textStyle: ErgenType.labelSm,
      iconTheme: _iconTheme,
      progressIndicatorSize: 18,
      progressIndicatorStrokeWidth: 2,
      spacing: ErgenSpacing.xs,
    );
  }

  static ClassicFooter footer({
    IndicatorPosition position = IndicatorPosition.above,
    String dragText = '上拉加载',
    String armedText = '松开加载',
    String readyText = '加载中…',
    String noMoreText = '没有更多数据了',
  }) {
    return ClassicFooter(
      position: position,
      triggerOffset: ErgenSpacing.appBar,
      backgroundColor: const Color(0x00000000),
      showMessage: false,
      dragText: dragText,
      armedText: armedText,
      readyText: readyText,
      processingText: readyText,
      processedText: '加载完成',
      failedText: '加载失败',
      noMoreText: noMoreText,
      textStyle: ErgenType.labelSm,
      iconTheme: _iconTheme,
      progressIndicatorSize: 18,
      progressIndicatorStrokeWidth: 2,
      spacing: ErgenSpacing.xs,
    );
  }
}
