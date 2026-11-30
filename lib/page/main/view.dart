import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/push/tpns_service.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/capsule_tab_bar.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';

import 'logic.dart';
import 'my/view.dart';
import 'plan/view.dart';

/// 商家端主框架：内容区（生产计划 / 我的）+ 悬浮胶囊底栏。
///
/// 底栏不再用 `TabBar` + 高斯模糊玻璃（那是 BlackHole 模板的遗产），
/// 改成 ERGEN 的 `CapsuleTabBar`：白胶囊 56 高、选中块是 ink 实心胶囊，
/// 悬浮在 canvas 之上，左右各留 16，下方留 12 并吃满安全区。
class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  final logic = Get.put(MainLogic());
  final state = Get.find<MainLogic>().state;

  /// 图标是 Material Symbols 连字名（D1：不引 flutter_svg 的那套 asset）。
  static const List<CapsuleTabItem> _tabItems = <CapsuleTabItem>[
    CapsuleTabItem(icon: 'inventory_2', label: '生产计划'),
    CapsuleTabItem(icon: 'person', label: '我的'),
  ];

  @override
  void initState() {
    super.initState();
    // 内容区可以左右滑，也可以被代码跳转（点推送），两种都会改 index，
    // 底栏的选中块要跟着走，所以监听 controller 而不是只认 onTap。
    logic.mainTabController.addListener(_handleTabChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // 先渲染首帧，等首页挂载完成后再处理可能的待办订单跳转
      if (!mounted) return;
      final orderId = TpnsService.I.consumePendingOrderId();
      if (orderId != null) {
        logic.jumpToPendingOrder(orderId);
      }
    });
  }

  @override
  void dispose() {
    logic.mainTabController.removeListener(_handleTabChanged);
    super.dispose();
  }

  void _handleTabChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      backgroundColor: ErgenColors.canvas,
      // 底栏是「浮」在页面之上的视觉语言，但不让内容滚到它下面：
      // extendBody false 时 Scaffold 会为底栏留出高度，列表最后一项
      // 不会被胶囊挡住，滚动到底也停在胶囊上沿。
      extendBody: false,
      extendBodyBehindAppBar: false,
      body: TabBarView(
        controller: logic.mainTabController,
        children: [PlanPage(), MyPage()],
      ),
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
            items: _tabItems,
            selectedIndex: logic.mainTabController.index,
            onSelected: (index) {
              if (index == logic.mainTabController.index) return;
              logic.mainTabController.animateTo(index);
            },
          ),
        ),
      ),
    );
  }
}
