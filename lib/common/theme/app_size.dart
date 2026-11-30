/// ERGEN 组件尺寸系统。
///
/// 与 [ErgenSpacing]（间距 / 页面留白）和 [ErgenRadius]（圆角）并列，
/// 这里只放**元素自身的尺寸**：图标、图片、按钮高度、描边粗细。
///
/// 命名：`icon*` 图标边长、`image*` 图片边长、`button*` 按钮高度、`hairline` / `border*` 描边宽度。
/// 间距请用 `ErgenSpacing`，圆角请用 `ErgenRadius`，不要混用。
class ErgenSize {
  ErgenSize._();

  // ===== 图标 =====

  /// 16：行内小图标（列表右箭头、单位前缀）。
  static const double iconXs = 16;

  /// 24：常规图标（列表项、操作按钮）。
  static const double iconMd = 24;

  /// 32：强调图标（空态、卡片主图标）。
  static const double iconLg = 32;

  /// 48：大图标（空态插画、引导页）。
  static const double iconXl = 48;

  /// 40：圆形图标按钮的直径（聊天发送键、悬浮按钮）。
  static const double iconButton = 40;

  // ===== 图片 =====

  /// 32：小缩略图（头像、列表缩略）。
  static const double imageSm = 32;

  /// 88：中缩略图（菜品/食谱卡片缩略）。
  static const double imageMd = 88;

  /// 104：大缩略图（聊天食物卡封面，正方）。
  static const double imageLg = 104;

  // ===== 按钮高度 =====
  //
  // 常规按钮 48 用 [ErgenSpacing.button]；准入页 52 用 [ErgenSpacing.buttonLg]。
  // 下面两档是营销位/大 CTA 用的更高按钮。

  /// 60：次级大按钮。
  static const double buttonSm = 60;

  /// 72：页脚大 CTA。
  static const double buttonLg = 72;

  // ===== 描边 =====

  /// 1：发丝线（分割线、内层容器描边）。
  static const double hairline = 1;

  /// 1.5：强调描边（输入框聚焦、选中卡）。
  static const double borderThin = 1.5;

  // ===== 特殊容器 / 轨道 =====

  /// 220：地图卡高度（送达状态页、配送轨迹地图）。
  static const double mapHeight = 220;

  /// 2：进度/量尺轨道粗细（比发丝线粗，用于强调路径）。
  static const double trackStroke = 2;
}
