import 'package:flutter/material.dart';

/// 折耳根设计系统色板（ERGEN Clean Flow · 2026-10）。
///
/// 设计基准：Stitch「折耳根 ERGEN · 全流程 UI v3」。
///
/// **本文件与 `DESIGN.md` §2.1 一一对应**：DESIGN 里没有的颜色这里也没有，
/// 这里有的颜色 DESIGN 里必须有条目。不要再加"旧别名"——旧代码已经全部改名，
/// 新增颜色先改 DESIGN.md 再加 token。
///
/// 语义分层：
/// - 品牌：`brandLime`（填充/线，面积 ≤15%）、`brandLimeText`（青柠系文字图标）、
///   `brandInk`（浅绿底上的文字/链接）、`brandSoft` / `brandSoftStrong` / `brandSoftLight`（浅绿底）。
/// - 行动：`action`（主 CTA，炭黑）+ `onAction`（白字）。
/// - 表面：`canvas`（页面底 `#F5F6F8`（冷调浅灰，白卡靠阴影浮起））、`surfacePrimary`（白卡）、
///   `surfaceMuted` / `surfaceSunken`（浅底区块）、`borderSoft` / `borderStrong` / `borderCard`。
/// - 文字：`ink` / `inkSecondary` / `inkTertiary` / `inkFaint`。
///
/// 对比度约定：
/// - `brandLime` 只能配 `brandOnLime`（炭黑）使用，**禁止**白字压在青柠底上
///   （白/青柠对比度约 2.7:1，不达 AA）。
/// - 主按钮一律用 `action` + `onAction`（对比度 > 12:1）。
class ErgenColors {
  ErgenColors._();

  // ===== 品牌色 =====

  /// 品牌青柠 `#7BAE32`：**只做填充与线**——进度、图表块、选中描边、圆点，面积 ≤15%。
  static const Color brandLime = Color(0xFF7BAE32);

  /// 青柠的文本/图标档 `#617F25`（白底 4.59:1）：Tab 选中、选中态图标与文字、聚焦环。
  /// 青柠本值在白底只有 2.64:1，不达非文本 3:1，故拆出这一档。
  static const Color brandLimeText = Color(0xFF617F25);

  /// 品牌深绿 `#38660F`：浅绿底上的文字/图标、链接、Material primary。
  static const Color brandInk = Color(0xFF38660F);

  /// 品牌深林绿 `#1F3025`：开屏、深色区块。
  static const Color brandDeep = Color(0xFF1F3025);

  /// 品牌浅绿底 `#F4F9EC`：胶囊、评估卡、浅色容器。
  static const Color brandSoft = Color(0xFFF4F9EC);

  /// 品牌浅绿底加强 `#E5F2D6`：选中态背景、次级浅绿块。
  static const Color brandSoftStrong = Color(0xFFE5F2D6);

  /// 品牌浅绿底轻量 `#EBF4DD`：标签底、弱提示底。
  static const Color brandSoftLight = Color(0xFFEBF4DD);

  /// 青柠底上的文字色（炭黑）`#222724`。
  static const Color brandOnLime = Color(0xFF222724);

  /// 开屏标语文字 `#D3E8D7`（深绿底上的浅绿白，非纯白）。
  static const Color brandSplashTagline = Color(0xFFD3E8D7);

  // ===== 行动色（Primary CTA） =====

  /// 主按钮/主操作 `#222724`（炭黑）。
  static const Color action = Color(0xFF222724);

  /// 主按钮上的文字/图标 `#FFFFFF`。
  static const Color onAction = Color(0xFFFFFFFF);

  // ===== 表面与背景 =====

  /// 页面底 `#F5F6F8`（**唯一页面背景**，不要再铺米绿/米黄）。
  static const Color canvas = Color(0xFFF5F6F8);

  /// 卡片/弹窗/输入框表面 `#FFFFFF`。
  static const Color surfacePrimary = Color(0xFFFFFFFF);

  /// 浅底区块 `#F5F6F7`（分组容器、次级卡片）。
  static const Color surfaceMuted = Color(0xFFF5F6F7);

  /// 凹槽面 `#F1F3F4`：营养表表头、公式卡、内嵌容器、骨架、进度轨道；
  /// 比 [surfaceMuted] 深一档，用来做「陷进去」的层级，不要再靠加边框。
  static const Color surfaceSunken = Color(0xFFF1F3F4);

  /// 发丝描边 `#EEF0F2`（分割线、内层容器）。
  static const Color borderSoft = Color(0xFFEEF0F2);

  /// 强描边 `#DFE2E6`（输入框、次级按钮）。
  static const Color borderStrong = Color(0xFFDFE2E6);

  /// 卡片描边 `#E8EAED`（中性灰）：**亮色默认不用**——卡片靠双层阴影分层；
  /// 仅深色/特殊场景、或需要明确边界的内嵌块使用。
  static const Color borderCard = Color(0xFFE8EAED);

  // ===== 深色模式（仅冒烟，无 UI 入口；规格见 DESIGN.md §2.3） =====

  /// 深色模式页面底 `#0B0F0D`。
  static const Color darkBackground = Color(0xFF0B0F0D);

  /// 深色模式卡片 `#121714`。
  static const Color darkCard = Color(0xFF121714);

  /// 深色模式描边 `#223028`。
  static const Color darkBorder = Color(0xFF223028);

  /// 深色模式第二级表面 `#1A211C`（比卡片亮一档，抬升用）。
  static const Color darkSurface2 = Color(0xFF1A211C);

  /// 深色模式辅助文字 `#8E9992`（深底 6.54:1）。
  static const Color darkTextTertiary = Color(0xFF8E9992);

  /// 深色模式 chip 底。
  static const Color darkChipSurface = Color(0xFF1B2A20);

  /// 深色模式 chip 选中底，等同 [darkBorder]。
  static const Color darkChipSelected = Color(0xFF223028);

  /// 深色模式 SnackBar 底。
  static const Color darkSnackbar = Color(0xFF1B2A20);

  /// 深色模式禁用填充 `#2A3A30`。
  static const Color darkDisabled = Color(0xFF2A3A30);

  /// 深色模式遮罩 60% 黑。
  static const Color darkScrim = Color(0x99000000);

  /// 深色模式阴影 40% 黑。
  static const Color darkShadow = Color(0x66000000);

  /// 深色模式错误容器。
  static const Color darkErrorContainer = Color(0xFF3A1F1B);

  /// 深色模式错误容器上的文字。
  static const Color darkOnErrorContainer = Color(0xFFFFDAD4);

  /// 深色模式主文字 `#E8EDE8`。
  static const Color darkTextPrimary = Color(0xFFE8EDE8);

  /// 深色模式次文字 `#9AA69E`。
  static const Color darkTextSecondary = Color(0xFF9AA69E);

  // ===== 文字与图标 =====

  /// 主文字 `#222724`。
  static const Color ink = Color(0xFF222724);

  /// 次文字 `#666C65`（白底 5.39:1，浅底区块 5.05:1）。
  static const Color inkSecondary = Color(0xFF666C65);

  /// 辅助文字 `#6B7075`（页面底 4.62:1）：12/11px 说明、订单号、单位、时间。
  static const Color inkTertiary = Color(0xFF6B7075);

  /// 弱图标 `#969C94`（页面底 2.74:1）：**只**给图标、占位符、装饰性 chevron，
  /// 不承载任何文字。
  static const Color inkFaint = Color(0xFF969C94);

  // ===== 功能色 =====

  /// 成功 `#2E7D32`。
  static const Color success = Color(0xFF2E7D32);

  /// 成功浅底 `#EAF5EA`。
  static const Color successSoft = Color(0xFFEAF5EA);

  /// 警告/待支付 `#B45309`（白底 5.02:1，浅底 4.84:1）。
  static const Color warning = Color(0xFFB45309);

  /// 警告浅底 `#FFFBEB`。
  static const Color warningSoft = Color(0xFFFFFBEB);

  /// 危险 `#BE452C`（白底 5.52:1，浅底 4.63:1）。
  static const Color danger = Color(0xFFBE452C);

  /// 危险浅底 `#FDF0EE`。
  static const Color dangerSoft = Color(0xFFFDF0EE);

  /// 信息 `#2F6DA8`（白底 5.42:1，浅底 4.87:1）。
  static const Color info = Color(0xFF2F6DA8);

  /// 信息浅底 `#EAF4FD`。
  static const Color infoSoft = Color(0xFFEAF4FD);

  /// 禁用填充 `#BFBFBF`。
  static const Color disabled = Color(0xFFBFBFBF);

  // ===== 数据可视化（健康场景） =====
  //
  // 规则：图表色只用在面积/线条上，标签一律用文字色；不要彩虹环、不要 3D。

  /// 主序列 `#7BAE32`（青柠）：BMI 环、体重弧、达成度。
  static const Color chartPrimary = brandLime;

  /// 深对比 `#2F5D3A`：第二序列、轨道端点。
  static const Color chartDeep = Color(0xFF2F5D3A);

  /// 能量/蛋白 `#C98A4B`（土黄）：碳水/脂肪分项，与青柠同温。
  static const Color chartEnergy = Color(0xFFC98A4B);

  /// 超出/偏高 `#B5613F`（陶土）：超标、体重上升。
  static const Color chartAlert = Color(0xFFB5613F);

  /// 冷静项 `#4A8F8B`（灰青）：水分、睡眠类辅助指标。
  static const Color chartCalm = Color(0xFF4A8F8B);

  /// 中性参考 `#8A8F86`：目标线、均值线。
  static const Color chartReference = Color(0xFF8A8F86);

  /// 焦点环 `#617F25`：压在白底上需 ≥3:1，青柠本值只有 2.64。
  static const Color focusRing = brandLimeText;

  // ===== 遮罩与阴影 =====

  /// 弹层遮罩 `rgba(34,39,36,0.45)`。
  static const Color overlay = Color(0x73222724);

  /// 图片压暗遮罩 `#000000`：只用于在实拍图上压出可读的白字（透明度由调用方给），
  /// 不作表面色、不参与深浅色切换。
  static const Color scrim = Color(0xFF000000);

  /// 卡片阴影远层（6% 中性黑，alpha 15/255）：与 [cardShadowSoft] 成对用于 `ErgenElevation.card`。
  static const Color cardShadow = Color(0x0F000000);

  /// 卡片阴影近层（4% 中性黑，alpha 10/255）：与 [cardShadow] 成对使用，不再配描边。
  static const Color cardShadowSoft = Color(0x0A000000);

  /// 弹窗阴影（12% 中性黑，alpha 31/255）。
  static const Color modalShadow = Color(0x1F000000);
}
