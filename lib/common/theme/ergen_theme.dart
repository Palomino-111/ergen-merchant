import 'package:flutter/material.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';

/// 页面转场：所有平台统一走 iOS 的水平滑入/滑出。
///
/// 只作用于 [MaterialPage]（GoRouter 的 `builder` 生成的就是它），
/// 因此 34 条路由、56 处 `context.push`/`pushOnce` 一次性生效，
/// 不需要逐条写 `pageBuilder`。
///
/// 不含：`DialogRoute`（25 处 `showDialog`）、`ModalBottomSheetRoute`（3 处）、
/// 主 tab 的 `PageView` 与胶囊 `AnimatedPositioned` —— 它们各有自己的转场。
///
/// 代价：Android 失去 Android 14 predictive back 的目标页预览，
/// 换来两端一致的滑动手感与左边缘 20dp 内可跟手返回。
const PageTransitionsTheme _pageTransitions = PageTransitionsTheme(
  builders: <TargetPlatform, PageTransitionsBuilder>{
    TargetPlatform.android: CupertinoPageTransitionsBuilder(),
    TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
    TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
    TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
    TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
  },
);

/// 卡片主题扩展（实色，不透明）。
///
/// 通过 `Theme.of(context).extension<ErgenGlass>()` 获取。
/// 亮色：白卡无描边 + 双层阴影；暗色：`#121714` + `#223028`。
class ErgenGlass extends ThemeExtension<ErgenGlass> {
  /// 卡片底色。
  final Color color;

  /// 卡片边框颜色。
  final Color border;

  /// 卡片阴影颜色。
  final Color shadow;

  /// 创建一个卡片主题扩展实例。
  const ErgenGlass({
    required this.color,
    required this.border,
    required this.shadow,
  });

  /// 复制并替换部分属性，未传的参数沿用当前值。
  @override
  ErgenGlass copyWith({Color? color, Color? border, Color? shadow}) =>
      ErgenGlass(
        color: color ?? this.color,
        border: border ?? this.border,
        shadow: shadow ?? this.shadow,
      );

  /// 线性插值，供主题切换动画使用；[other] 非 [ErgenGlass] 时返回自身。
  @override
  ErgenGlass lerp(ThemeExtension<ErgenGlass>? other, double t) {
    if (other is! ErgenGlass) return this;
    return ErgenGlass(
      color: Color.lerp(color, other.color, t)!,
      border: Color.lerp(border, other.border, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

/// 亮色卡片：白底、无描边（border 字段仅作兜底）、中性黑阴影。
const unifiedCardColor = ErgenGlass(
  color: ErgenColors.surfacePrimary,
  border: ErgenColors.borderCard,
  shadow: ErgenColors.cardShadowSoft,
);

/// 暗色卡片：`#121714` 底、`#223028` 描边。
const unifiedCardColorDark = ErgenGlass(
  color: ErgenColors.darkCard,
  border: ErgenColors.darkBorder,
  shadow: ErgenColors.darkShadow,
);

/// 应用主题工厂（ERGEN Clean Flow v3）。
///
/// 设计基准：Stitch「折耳根 ERGEN · 全流程 UI v3」。
/// - 页面底统一 [ErgenColors.canvas] `#F5F6F8`；
/// - 主 CTA 炭黑 [ErgenColors.action]，青柠 [ErgenColors.brandLime] 只做强调；
/// - 字体 Plus Jakarta Sans（数字/英文）+ 系统苹方（中文）；
/// - 卡片白底 r20，无描边，双层柔和阴影分层。
class ErgenTheme {
  ErgenTheme._();

  /// App 显示名称（用于窗口标题等）。
  static String appName = '折耳根健康餐';

  /// 构建亮色主题 [ThemeData]。
  static ThemeData light({required BuildContext context}) {
    return ThemeData(
      brightness: Brightness.light,
      // 项目仍使用 Material 2 组件外观，避免 M3 默认色板覆盖品牌 token。
      useMaterial3: false,
      colorScheme: _lightColorScheme(context),
      fontFamily: ErgenType.fontFamily,
      // 注意：这里**刻意不注入** `textTheme: ErgenType.textTheme`。
      // ErgenType 各档自带较大的行高（如 body 15/22 → 1.47），一旦成为全局默认，
      // 所有「只写了 fontSize、没写 height」的文字行盒都会变高（16px 文字行高 19→25），
      // 本仓库大量"固定高度卡片 + 绝对定位"的版式会直接顶出去（RenderFlex overflow）。
      // 本仓库的约定：字体族全局统一（上面这行），字阶按需显式使用 `ErgenType.*`。
      scaffoldBackgroundColor: ErgenColors.canvas,
      canvasColor: ErgenColors.canvas,
      dividerColor: ErgenColors.borderSoft,
      disabledColor: ErgenColors.disabled,
      visualDensity: VisualDensity.standard,
      pageTransitionsTheme: _pageTransitions,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      extensions: const <ThemeExtension<dynamic>>[unifiedCardColor],
      appBarTheme: AppBarTheme(
        backgroundColor: ErgenColors.canvas,
        foregroundColor: ErgenColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        toolbarHeight: ErgenSpacing.appBar,
        titleTextStyle: ErgenType.headlineSm.copyWith(
          fontWeight: FontWeight.w400,
        ),
        iconTheme: IconThemeData(
          color: ErgenColors.ink,
          size: 22,
        ),
      ),
      cardTheme: CardThemeData(
        color: ErgenColors.surfacePrimary,
        surfaceTintColor: Colors.transparent,
        // 无描边：Material 阴影代替（中性黑，避免泛绿）。
        shadowColor: ErgenColors.modalShadow,
        elevation: 1.5,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ErgenRadius.card),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: ErgenColors.borderSoft,
        thickness: 1,
        space: 1,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: ErgenColors.surfacePrimary,
        selectedItemColor: ErgenColors.brandLimeText,
        unselectedItemColor: ErgenColors.inkTertiary,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        selectedLabelStyle: ErgenType.labelSm.copyWith(
          color: ErgenColors.brandLimeText,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: ErgenType.labelSm.copyWith(
          color: ErgenColors.inkTertiary,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ErgenColors.surfacePrimary,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: ErgenSpacing.md,
          vertical: 15,
        ),
        hintStyle: ErgenType.bodySmall.copyWith(
          color: ErgenColors.inkTertiary,
        ),
        labelStyle: ErgenType.bodySmall.copyWith(
          color: ErgenColors.inkSecondary,
        ),
        floatingLabelStyle: ErgenType.labelMd.copyWith(
          color: ErgenColors.brandInk,
        ),
        errorStyle: ErgenType.caption.copyWith(color: ErgenColors.danger),
        prefixIconColor: ErgenColors.inkSecondary,
        suffixIconColor: ErgenColors.inkSecondary,
        border: _inputBorder(ErgenColors.borderStrong),
        enabledBorder: _inputBorder(ErgenColors.borderStrong),
        focusedBorder: _inputBorder(ErgenColors.focusRing, width: 1.5),
        errorBorder: _inputBorder(ErgenColors.danger),
        focusedErrorBorder: _inputBorder(ErgenColors.danger, width: 1.5),
        disabledBorder: _inputBorder(ErgenColors.borderSoft),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ErgenColors.action,
          foregroundColor: ErgenColors.onAction,
          disabledBackgroundColor: ErgenColors.disabled,
          disabledForegroundColor: Colors.white,
          shadowColor: Colors.transparent,
          elevation: 0,
          minimumSize: const Size(0, ErgenSpacing.button),
          padding: const EdgeInsets.symmetric(horizontal: ErgenSpacing.lg),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ErgenRadius.button),
          ),
          textStyle: ErgenType.button,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: ErgenColors.brandInk,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: ErgenSpacing.sm),
          textStyle: ErgenType.bodySmall.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ErgenColors.ink,
          backgroundColor: ErgenColors.surfacePrimary,
          minimumSize: const Size(0, ErgenSpacing.button),
          padding: const EdgeInsets.symmetric(horizontal: ErgenSpacing.lg),
          side: const BorderSide(color: ErgenColors.borderStrong, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ErgenRadius.button),
          ),
          textStyle: ErgenType.button.copyWith(
            color: ErgenColors.ink,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: ErgenColors.brandSoft,
        selectedColor: ErgenColors.brandSoftStrong,
        disabledColor: ErgenColors.surfaceMuted,
        labelStyle: ErgenType.labelMd.copyWith(
          color: ErgenColors.brandInk,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: ErgenType.labelMd.copyWith(
          color: ErgenColors.brandInk,
        ),
        side: BorderSide.none,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        labelPadding: EdgeInsets.zero,
        elevation: 0,
        pressElevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: ErgenColors.surfacePrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ErgenRadius.card),
        ),
        titleTextStyle: ErgenType.headlineSm,
        contentTextStyle: ErgenType.bodySmall.copyWith(
          color: ErgenColors.inkSecondary,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: ErgenColors.surfacePrimary,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: ErgenColors.surfacePrimary,
        modalBarrierColor: ErgenColors.overlay,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: ErgenColors.borderStrong,
        dragHandleSize: Size(36, 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(ErgenRadius.sheet),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ErgenColors.ink,
        contentTextStyle: ErgenType.caption.copyWith(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ErgenRadius.md),
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ErgenRadius.md),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: ErgenSpacing.md,
          vertical: ErgenSpacing.xxs,
        ),
        iconColor: ErgenColors.inkSecondary,
        titleTextStyle: ErgenType.body,
        subtitleTextStyle: ErgenType.caption,
        minLeadingWidth: 24,
        horizontalTitleGap: ErgenSpacing.sm,
      ),
      iconTheme: const IconThemeData(
        color: ErgenColors.inkSecondary,
        size: 24,
      ),
    );
  }

  /// 构建暗色主题 [ThemeData]。
  ///
  /// 品牌色在暗色下切到青柠主色（深绿在深底上对比不足）。
  static ThemeData dark({required BuildContext context}) {
    return ThemeData(
      brightness: Brightness.dark,
      useMaterial3: false,
      colorScheme: _darkColorScheme(context),
      fontFamily: ErgenType.fontFamily,
      // 同 light()：不注入全局 textTheme，避免行高变化顶穿固定高度布局。
      primaryTextTheme: ErgenType.textTheme.apply(
        bodyColor: ErgenColors.brandOnLime,
        displayColor: ErgenColors.brandOnLime,
      ),
      scaffoldBackgroundColor: ErgenColors.darkBackground,
      canvasColor: ErgenColors.darkBackground,
      dividerColor: ErgenColors.darkBorder,
      disabledColor: ErgenColors.disabled,
      visualDensity: VisualDensity.standard,
      pageTransitionsTheme: _pageTransitions,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      extensions: const <ThemeExtension<dynamic>>[unifiedCardColorDark],
      appBarTheme: AppBarTheme(
        backgroundColor: ErgenColors.darkBackground,
        foregroundColor: ErgenColors.darkTextPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        toolbarHeight: ErgenSpacing.appBar,
        // 与 light 一致：顶栏标题 h2（22/600）。
        titleTextStyle: ErgenType.headlineSm.copyWith(
          color: ErgenColors.darkTextPrimary,
          fontWeight: FontWeight.w400,
        ),
        iconTheme: const IconThemeData(
          color: ErgenColors.darkTextPrimary,
          size: 22,
        ),
      ),
      cardTheme: CardThemeData(
        color: ErgenColors.darkCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ErgenRadius.card),
          side: const BorderSide(color: ErgenColors.darkBorder, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: ErgenColors.darkBorder,
        thickness: 1,
        space: 1,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: ErgenColors.darkCard,
        selectedItemColor: ErgenColors.brandLime,
        unselectedItemColor: ErgenColors.darkTextTertiary,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: ErgenType.labelSm.copyWith(
          color: ErgenColors.brandLime,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: ErgenType.labelSm.copyWith(
          color: ErgenColors.darkTextSecondary,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ErgenColors.darkCard,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: ErgenSpacing.md,
          vertical: 15,
        ),
        hintStyle: ErgenType.bodySmall.copyWith(
          color: ErgenColors.darkTextSecondary,
        ),
        labelStyle: ErgenType.bodySmall.copyWith(
          color: ErgenColors.darkTextSecondary,
        ),
        errorStyle: ErgenType.caption.copyWith(color: ErgenColors.danger),
        prefixIconColor: ErgenColors.darkTextSecondary,
        suffixIconColor: ErgenColors.darkTextSecondary,
        border: _inputBorder(ErgenColors.darkBorder),
        enabledBorder: _inputBorder(ErgenColors.darkBorder),
        focusedBorder: _inputBorder(ErgenColors.brandLime, width: 1.5),
        errorBorder: _inputBorder(ErgenColors.danger),
        focusedErrorBorder: _inputBorder(ErgenColors.danger, width: 1.5),
        disabledBorder: _inputBorder(ErgenColors.darkBorder),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ErgenColors.brandLime,
          foregroundColor: ErgenColors.brandOnLime,
          disabledBackgroundColor: ErgenColors.darkDisabled,
          disabledForegroundColor: ErgenColors.darkTextSecondary,
          shadowColor: Colors.transparent,
          elevation: 0,
          minimumSize: const Size(0, ErgenSpacing.button),
          padding: const EdgeInsets.symmetric(horizontal: ErgenSpacing.lg),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ErgenRadius.button),
          ),
          textStyle: ErgenType.button.copyWith(
            color: ErgenColors.brandOnLime,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: ErgenColors.brandSoftStrong,
          minimumSize: const Size(0, 44),
          textStyle: ErgenType.bodySmall.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ErgenColors.darkTextPrimary,
          backgroundColor: ErgenColors.darkCard,
          minimumSize: const Size(0, ErgenSpacing.button),
          padding: const EdgeInsets.symmetric(horizontal: ErgenSpacing.lg),
          side: const BorderSide(color: ErgenColors.darkBorder, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ErgenRadius.button),
          ),
          textStyle: ErgenType.button.copyWith(
            color: ErgenColors.darkTextPrimary,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: ErgenColors.darkChipSurface,
        selectedColor: ErgenColors.darkChipSelected,
        labelStyle: ErgenType.labelMd.copyWith(
          color: ErgenColors.brandSoftStrong,
        ),
        secondaryLabelStyle: ErgenType.labelMd.copyWith(
          color: ErgenColors.brandSoftStrong,
        ),
        side: BorderSide.none,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        labelPadding: EdgeInsets.zero,
        elevation: 0,
        pressElevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: ErgenColors.darkCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ErgenRadius.card),
        ),
        titleTextStyle: ErgenType.headlineSm.copyWith(
          color: ErgenColors.darkTextPrimary,
        ),
        contentTextStyle: ErgenType.bodySmall.copyWith(
          color: ErgenColors.darkTextSecondary,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: ErgenColors.darkCard,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: ErgenColors.darkCard,
        modalBarrierColor: ErgenColors.darkScrim,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: ErgenColors.darkBorder,
        dragHandleSize: Size(36, 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(ErgenRadius.sheet),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ErgenColors.darkSnackbar,
        contentTextStyle: ErgenType.caption.copyWith(
          color: ErgenColors.darkTextPrimary,
        ),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ErgenRadius.md),
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ErgenRadius.md),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: ErgenSpacing.md,
          vertical: ErgenSpacing.xxs,
        ),
        iconColor: ErgenColors.darkTextSecondary,
        titleTextStyle: ErgenType.body.copyWith(
          color: ErgenColors.darkTextPrimary,
        ),
        subtitleTextStyle: ErgenType.caption.copyWith(
          color: ErgenColors.darkTextSecondary,
        ),
        minLeadingWidth: 24,
        horizontalTitleGap: ErgenSpacing.sm,
      ),
      iconTheme: const IconThemeData(
        color: ErgenColors.darkTextSecondary,
        size: 24,
      ),
    );
  }

  static InputBorder _inputBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(ErgenRadius.input),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  static ColorScheme _lightColorScheme(BuildContext context) {
    return const ColorScheme(
      brightness: Brightness.light,
      // 表面：白卡；页面底走 scaffoldBackgroundColor。
      surface: ErgenColors.surfacePrimary,
      onSurface: ErgenColors.ink,
      surfaceDim: ErgenColors.canvas,
      surfaceBright: ErgenColors.surfacePrimary,
      surfaceContainerLowest: ErgenColors.surfacePrimary,
      surfaceContainerLow: ErgenColors.surfaceMuted,
      surfaceContainer: ErgenColors.surfaceMuted,
      surfaceContainerHigh: ErgenColors.borderSoft,
      surfaceContainerHighest: ErgenColors.borderStrong,
      onSurfaceVariant: ErgenColors.inkSecondary,
      // 主色：深绿（可读性），青柠走 secondary / brandLime。
      primary: ErgenColors.brandInk,
      onPrimary: ErgenColors.onAction,
      primaryContainer: ErgenColors.brandSoft,
      onPrimaryContainer: ErgenColors.brandInk,
      // 次级色：青柠（强调/选中）。
      secondary: ErgenColors.brandLime,
      onSecondary: ErgenColors.brandOnLime,
      secondaryContainer: ErgenColors.brandSoftStrong,
      onSecondaryContainer: ErgenColors.brandInk,
      // 错误。
      error: ErgenColors.danger,
      onError: Colors.white,
      errorContainer: ErgenColors.dangerSoft,
      onErrorContainer: ErgenColors.danger,
      // 轮廓/阴影/遮罩。
      outline: ErgenColors.borderStrong,
      outlineVariant: ErgenColors.borderSoft,
      shadow: ErgenColors.cardShadow,
      scrim: ErgenColors.overlay,
      // 反色。
      inverseSurface: ErgenColors.ink,
      onInverseSurface: Colors.white,
      inversePrimary: ErgenColors.brandSoftStrong,
      surfaceTint: ErgenColors.brandLime,
    );
  }

  static ColorScheme _darkColorScheme(BuildContext context) {
    return const ColorScheme(
      brightness: Brightness.dark,
      surface: ErgenColors.darkCard,
      onSurface: ErgenColors.darkTextPrimary,
      surfaceDim: ErgenColors.darkBackground,
      surfaceBright: ErgenColors.darkCard,
      surfaceContainerLowest: ErgenColors.darkBackground,
      surfaceContainerLow: ErgenColors.darkCard,
      surfaceContainer: ErgenColors.darkCard,
      surfaceContainerHigh: ErgenColors.darkSurface2,
      surfaceContainerHighest: ErgenColors.darkBorder,
      onSurfaceVariant: ErgenColors.darkTextSecondary,
      primary: ErgenColors.brandLime,
      onPrimary: ErgenColors.brandOnLime,
      primaryContainer: ErgenColors.darkChipSurface,
      onPrimaryContainer: ErgenColors.brandSoftStrong,
      secondary: ErgenColors.brandInk,
      onSecondary: Colors.white,
      secondaryContainer: ErgenColors.darkChipSurface,
      onSecondaryContainer: ErgenColors.brandSoftStrong,
      error: ErgenColors.danger,
      onError: Colors.white,
      errorContainer: ErgenColors.darkErrorContainer,
      onErrorContainer: ErgenColors.darkOnErrorContainer,
      outline: ErgenColors.darkBorder,
      outlineVariant: ErgenColors.darkSurface2,
      shadow: ErgenColors.darkShadow,
      scrim: ErgenColors.darkScrim,
      inverseSurface: ErgenColors.darkTextPrimary,
      onInverseSurface: ErgenColors.darkBackground,
      inversePrimary: ErgenColors.brandInk,
      surfaceTint: ErgenColors.brandLime,
    );
  }
}
