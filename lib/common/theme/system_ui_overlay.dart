import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 默认系统栏（顶部状态栏 / 底部系统导航栏）样式。
///
/// 两条系统栏都保持**透明**，让页面自身的底色透上来——页面背景是
/// #F5F6F8（`ErgenColors.canvas`）就是 #F5F6F8，页面自定义了底色
/// （白 / `brandSoft` 浅绿等）也不会
/// 出现「顶部或底部那一条和背景不是一个颜色」。
///
/// 两个 `contrastEnforced` 必须显式关掉：Android Q+ 在系统栏为半透明
/// 时默认会叠加一层灰色蒙层（scrim），表现就是那一条颜色偏灰。
///
/// 图标颜色按主题亮度取反，保证浅底深图标、深底浅图标。
SystemUiOverlayStyle defaultSystemUiOverlayStyle(BuildContext context) {
  final isLight = Theme.of(context).brightness == Brightness.light;
  final iconBrightness = isLight ? Brightness.dark : Brightness.light;
  return SystemUiOverlayStyle(
    // 顶部状态栏
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: iconBrightness, // Android
    statusBarBrightness: isLight ? Brightness.light : Brightness.dark, // iOS
    systemStatusBarContrastEnforced: false,
    // 底部系统导航栏
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: iconBrightness,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarContrastEnforced: false,
  );
}
