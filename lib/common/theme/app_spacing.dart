import 'package:flutter/material.dart';

import 'app_colors.dart';

/// ERGEN 间距系统（4pt 基准）。
///
/// 页面左右 16、卡片内边距 20、模块间距 20；不要写魔法数字。
class ErgenSpacing {
  ErgenSpacing._();

  /// 4。
  static const double xxs = 4;

  /// 8。
  static const double xs = 8;

  /// 12。
  static const double sm = 12;

  /// 16。
  static const double md = 16;

  /// 20。
  static const double lg = 20;

  /// 24。
  static const double xl = 24;

  /// 32。
  static const double xxl = 32;

  /// 40。
  static const double xxxl = 40;

  /// 48。
  static const double huge = 48;

  /// 64。
  static const double giant = 64;

  /// 页面左右安全边距 16。
  static const double page = md;

  /// 模块间距 20。
  static const double section = lg;

  /// 卡片内边距 20。
  static const double card = lg;

  /// 顶部 AppBar 高度 44。
  static const double appBar = 56;

  /// 普通按钮高度 40。
  static const double normalButton = 40;

  /// 主按钮高度 48。
  static const double button = 48;

  /// 准入页（登录/协议）主按钮高度 52：与输入框同高，字号 18/600。
  static const double buttonLg = 52;

  /// 输入框高度 52。
  static const double input = 52;

  /// 底部操作栏页面的内容底部留白 84（DESIGN §4.8）。
  static const double bottomBarSpace = 84;
}

/// ERGEN 圆角系统。
class ErgenRadius {
  ErgenRadius._();

  /// 4：发丝级容器。
  static const double xs = 4;

  /// 8：标签/小图。
  static const double sm = 8;

  /// 12：图片/内层卡。
  static const double md = 12;

  /// 16：按钮/常规卡。
  static const double lg = 16;

  /// 20：大卡/主卡。
  static const double xl = 20;

  /// 24：弹层/大面板。
  static const double xxl = 24;

  /// 999：胶囊。
  static const double pill = 999;

  /// 卡片 20。
  static const double card = xl;

  /// 输入框 12（4pt 梯度：控件 12 < 操作 16 < 容器 20 < 弹层 24）。
  static const double input = md;

  /// 按钮 16。
  static const double button = lg;

  /// 底部弹层 24。
  static const double sheet = xxl;

  /// 标签 999。
  static const double tag = pill;
}

/// ERGEN 阴影系统。
///
/// 只给“浮起”的元素用；页面底/普通列表不加阴影。
class ErgenElevation {
  ErgenElevation._();

  /// 卡片（无描边，纯阴影分层）：两层中性黑阴影。
  /// - 近层 0 1 3，4%：贴边的接触阴影，勾出卡片轮廓；
  /// - 远层 0 8 24 spread -4，6%：大面积柔和扩散，负扩散避免左右溢出把相邻卡糊在一起。
  /// 页面底是 [ErgenColors.canvas] 冷调浅灰，白卡靠这组阴影浮起。
  static const List<BoxShadow> card = <BoxShadow>[
    BoxShadow(
      color: ErgenColors.cardShadowSoft,
      blurRadius: 3,
      offset: Offset(0, 1),
    ),
    BoxShadow(
      color: ErgenColors.cardShadow,
      blurRadius: 24,
      spreadRadius: -4,
      offset: Offset(0, 8),
    ),
  ];

  /// 浮动面板：0 12 32，12% 中性黑。
  static const List<BoxShadow> floating = <BoxShadow>[
    BoxShadow(
      color: ErgenColors.modalShadow,
      blurRadius: 32,
      offset: Offset(0, 12),
    ),
  ];

  /// 弹窗：0 16 40，12% 中性黑。
  static const List<BoxShadow> modal = <BoxShadow>[
    BoxShadow(
      color: ErgenColors.modalShadow,
      blurRadius: 40,
      offset: Offset(0, 16),
    ),
  ];
}

/// ERGEN 动效系统。
///
/// 只有三条时长与两条曲线；其余动效一律从这里取，不要各页自定。
/// `MediaQuery.disableAnimations` 为真时，调用方应把时长归零。
class ErgenMotion {
  ErgenMotion._();

  /// 按压反馈 120ms。
  static const Duration press = Duration(milliseconds: 120);

  /// 状态变化（颜色/透明度）200ms。
  static const Duration state = Duration(milliseconds: 200);

  /// 弹层与展开 280ms。
  static const Duration sheet = Duration(milliseconds: 280);

  /// 进度环/进度条首次生长 600ms（只跑一次，不循环）。
  static const Duration grow = Duration(milliseconds: 600);

  /// 标准曲线：减速进入。
  static const Curve standard = Curves.easeOutCubic;

  /// 强调曲线：快进慢出，用于弹层与进度生长。
  static const Curve emphasized = Cubic(0.2, 0, 0, 1);

  /// 按压缩放：移动端比桌面克制（0.97 而非 0.95）。
  static const double pressScale = 0.97;
}
