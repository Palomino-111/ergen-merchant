import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../common/getx/controller/meal_delivery_order_controller/meal_delivery_order_list_controller.dart';
import '../../common/models/delivery_status.dart';
import 'state.dart';

class MainLogic extends GetxController with GetTickerProviderStateMixin {
  late TabController mainTabController;
  late TabController planTabController;

  final MainState state = MainState();

  @override
  void onInit() {
    super.onInit();
    mainTabController = TabController(length: 2, vsync: this);
    // 分组 tab 的数量直接取自 DeliveryStatusGroup，不要在两边各写一个数字：
    // 减/加分组时这里漏改的表现是「多出来的 tab 点不动」或直接抛异常
    planTabController = TabController(
      length: DeliveryStatusGroup.values.length,
      vsync: this,
    );
  }

  @override
  void onClose() {
    mainTabController.dispose();
    planTabController.dispose();
    super.onClose();
  }

  /// 跳到「生产计划」页的「待制作」tab。
  ///
  /// 两个 TabController 都是这里持有的，所以在同一个类里做跳转最自然
  /// （散在各个页面里 animateTo(0) 早晚会有人漏改 index 顺序）。
  ///
  /// 调用方：
  ///   - TpnsService.onOrderClicked 注入的回调（见 main.dart）
  ///   - 冷启动消费 pending orderId（见 MainPage）
  ///
  /// **会顺手刷一次「待制作」首屏**：Realtime 只订阅 UPDATE（见
  /// realtime_controller 里「刻意不插入」的注释），用户端下单产生的 INSERT
  /// 不会自己出现在列表里；不刷的话商家点完通知看到的还是旧列表，
  /// 会以为通知点错了。
  ///
  /// 仍然**不做滚动/高亮**：列表是分页的，为了高亮一单去翻页会把商家当前
  /// 浏览位置搞乱。已知局限：待制作按送达时间升序，新单刷新后也未必落在
  /// 第一页——要做到「点完一定看到这一单」，得改成按 id 定位/插入。
  void jumpToPendingOrder(String orderId) {
    if (mainTabController.index != 0) {
      mainTabController.animateTo(0);
    }
    if (planTabController.index != 0) {
      planTabController.animateTo(0);
    }
    // 不 await：跳转要立刻生效，刷新在后台跑
    unawaited(_refreshToPrepare());
    print('🔵 [MainLogic] 跳到待制作 tab, orderId=$orderId');
  }

  /// 静默刷新「待制作」首屏，只给点推送跳转用。
  ///
  /// 刻意不弹 toast / 不弹 loading：这是推送的副作用，商家没有主动操作；
  /// 失败只打日志，列表页自己的下拉刷新 / 首次 refreshOnStart 仍可兜底。
  Future<void> _refreshToPrepare() async {
    try {
      await ToPrepareMealDeliveryOrderController.to
          .fetchMealDeliveryOrders(isRefresh: true);
    } catch (e, st) {
      print('🔴 [MainLogic] 推送跳转后刷新待制作失败, $e\n$st');
    }
  }
}
