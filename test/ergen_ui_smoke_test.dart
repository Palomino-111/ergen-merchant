// ERGEN 设计系统底座（Phase 1）的冒烟测试。
//
// 只验证「移植过来的 token 与组件在商家端工程里能构建、能交互」：
// - `ErgenTheme.light` 的底座取值（canvas 底、顶栏 56、品牌字族）；
// - `CapsuleTabBar` 的选段回调（D1：图标走 MaterialSymbol，不再依赖 flutter_svg）；
// - 一组纯展示组件的组合渲染不抛异常。
//
// 视觉规格的逐项验收在真机上对着 DESIGN.md §9.4 做，不在单测里断言像素。

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/theme/ergen_theme.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/borderless_field.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/capsule_tab_bar.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/container_card.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_button.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_empty_state.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/material_symbol.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/section_title.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/tag_pill.dart';

/// 把被测组件套进 ERGEN 主题的脚手架里。
Widget _host(Widget child) {
  return MaterialApp(
    home: Builder(
      builder: (BuildContext context) => Theme(
        data: ErgenTheme.light(context: context),
        child: Scaffold(
          backgroundColor: ErgenColors.canvas,
          body: Center(child: child),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('ErgenTheme.light 是浅色 ERGEN 底座', (WidgetTester tester) async {
    late ThemeData theme;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (BuildContext context) {
            theme = ErgenTheme.light(context: context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(theme.brightness, Brightness.light);
    expect(theme.scaffoldBackgroundColor, ErgenColors.canvas);
    expect(theme.canvasColor, ErgenColors.canvas);
    expect(theme.appBarTheme.toolbarHeight, ErgenSpacing.appBar);
    // 字体族统一由 token 提供（主题里刻意不注入 textTheme，见 ErgenTheme.light 注释）。
    expect(ErgenType.fontFamily, 'PlusJakartaSans');
  });

  testWidgets('CapsuleTabBar 渲染两段并回调选中下标', (WidgetTester tester) async {
    var tapped = -1;

    await tester.pumpWidget(
      _host(
        CapsuleTabBar(
          items: const <CapsuleTabItem>[
            CapsuleTabItem(icon: 'inventory_2', label: '生产计划'),
            CapsuleTabItem(icon: 'person', label: '我的'),
          ],
          selectedIndex: 0,
          onSelected: (int index) => tapped = index,
        ),
      ),
    );

    expect(find.text('生产计划'), findsOneWidget);
    expect(find.text('我的'), findsOneWidget);
    // 选中段不应再次响应点击。
    await tester.tap(find.text('生产计划'));
    await tester.pump();
    expect(tapped, -1);

    await tester.tap(find.text('我的'));
    await tester.pump();
    expect(tapped, 1);
  });

  testWidgets('ErgenButton 主按钮可点击', (WidgetTester tester) async {
    var pressed = 0;

    await tester.pumpWidget(
      _host(ErgenButton(label: '派单', onPressed: () => pressed++)),
    );

    await tester.tap(find.text('派单'));
    await tester.pump();
    expect(pressed, 1);
  });

  testWidgets('主框架：底栏占位不压内容（393×852）', (WidgetTester tester) async {
    // 主框架的几何约定（Phase 2）：底栏是 bottomNavigationBar + SafeArea，
    // 内容区 extendBody: false。这几条一起写错就会出现「最后一张卡被胶囊挡住」
    // 或者「底栏悬空一条 canvas」。用固定视口把数值钉住。
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (BuildContext context) => Theme(
            data: ErgenTheme.light(context: context),
            child: Scaffold(
              backgroundColor: ErgenColors.canvas,
              extendBody: false,
              body: const SizedBox.expand(key: ValueKey<String>('body')),
              bottomNavigationBar: SafeArea(
                top: false,
                minimum: const EdgeInsets.fromLTRB(
                  ErgenSpacing.page,
                  ErgenSpacing.sm,
                  ErgenSpacing.page,
                  ErgenSpacing.sm,
                ),
                child: Align(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: CapsuleTabBar(
                    items: const <CapsuleTabItem>[
                      CapsuleTabItem(icon: 'inventory_2', label: '生产计划'),
                      CapsuleTabItem(icon: 'person', label: '我的'),
                    ],
                    selectedIndex: 1,
                    onSelected: (int _) {},
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(CapsuleTabBar)).height,
      CapsuleTabBar.capsuleHeight,
    );
    // 852 - (12 + 56 + 12) = 772：底栏让出多少高度，内容区就少多少。
    expect(tester.getSize(find.byKey(const ValueKey<String>('body'))).height, 772);
  });

  testWidgets('卡片/标签/标题/空态/输入框组合渲染不抛异常', (WidgetTester tester) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const SectionTitle('今日待制作'),
                const SizedBox(height: 8),
                ContainerCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text('预计送达 11:30'),
                      const SizedBox(height: 8),
                      const Row(
                        children: <Widget>[
                          TagPill('待制作'),
                          SizedBox(width: 8),
                          TagPill('3 份'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ErgenButton(
                        label: '派单',
                        expand: true,
                        onPressed: () {},
                      ),
                      const SizedBox(height: 12),
                      const BorderlessField(
                        child: TextField(
                          decoration: InputDecoration(hintText: '备注'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const ErgenEmptyState(
                  iconName: 'inbox',
                  title: '暂无订单',
                  description: '下拉可以刷新',
                  compact: true,
                ),
                const SizedBox(height: 16),
                const MaterialSymbol('inventory_2'),
              ],
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('今日待制作'), findsOneWidget);
    expect(find.text('暂无订单'), findsOneWidget);
  });
}
