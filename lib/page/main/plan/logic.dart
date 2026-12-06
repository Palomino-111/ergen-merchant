import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/data/repository/meal_repository.dart';
import 'package:zheergen_merchant_end/common/getx/controller/meal_delivery_order_controller/meal_delivery_order_list_controller.dart';

import '../../../common/exception/showable_exception.dart';
import '../../../common/getx/controller/meal_delivery_order_controller/utility.dart';
import '../../../common/models/cancel_delivery_result.dart';
import '../../../common/models/dispatch_result.dart';
import '../../../common/models/meal_delivery_order.dart';
import '../../../common/utility/toast.dart';
import 'state.dart';

class PlanLogic extends GetxController {
  /// 三个分组列表控制器，**顺序即 tab 顺序**（见 mealDeliveryOrderListControllers）
  final List<MealDeliveryOrderListController> orderControllers =
      mealDeliveryOrderListControllers();

  /// 待制作分组：唯一会因「派单」把单子移出列表的分组
  MealDeliveryOrderListController get toPrepareController =>
      ToPrepareMealDeliveryOrderController.to;

  final MealRepository mealRepository = Get.find();

  final PlanState state = PlanState();

  @override
  void onInit() {
    super.onInit();
  }

  /**
   * 更新配送订单信息
   * [newMealDeliveryOrder] 新的配送订单对象
   * 返回值 bool 为 true 表示更新成功，反之为失败
   */
  Future<bool> updateMealDeliveryOrder(
    BuildContext context,
    MealDeliveryOrder newMealDeliveryOrder,
  ) async {
    try {
      showPleaseWaitLoading(context);
      await updateMealDeliveryOrderByRemote(
        newMealDeliveryOrder,
      );
      closeAllLoading();
      showTextToast(context, "开始配送");
      return true;
    } on ShowableException catch (e) {
      showTextToast(context, e.message);
    } catch (e, st) {
      print("updateMealDeliveryOrder, $e, $st");
      showTextToast(context, "状态更改失败，未知错误！");
    }
    closeAllLoading();
    return false;
  }

  /**
   * 派单（呼叫骑手）
   *
   * [mealDeliveryOrder] 要派单的配送订单
   *
   * 返回值：成功返回 DispatchResult，失败返回 null
   * （失败的提示文案已经在方法内部 toast 过了，调用方只需判断 null）
   *
   * ⚠️ 这个接口会产生真实费用，任何情况下都不要在这里自动重试
   */
  Future<DispatchResult?> dispatchMealDeliveryOrder(
    BuildContext context,
    MealDeliveryOrder mealDeliveryOrder,
  ) async {
    final orderId = mealDeliveryOrder.id;
    if (orderId == null || orderId.isEmpty) {
      showTextToast(context, "配送订单ID为空，无法派单！");
      return null;
    }

    try {
      showPleaseWaitLoading(context);
      // 成功不在这一层 toast：要区分「首次派单」和「幂等返回」两种文案，
      // 由 view 层根据 result.alreadyDispatched 决定
      final result = await dispatchDeliveryOrderByRemote(mealDeliveryOrder);
      closeAllLoading();
      return result;
    } on ShowableException catch (e) {
      showTextToast(context, e.message);
    } catch (e, st) {
      print("dispatchMealDeliveryOrder, $e, $st");
      showTextToast(context, "派单失败，未知错误！");
    }
    closeAllLoading();
    return null;
  }

  /**
   * 取消配送（商家取消已发单的同城配送）
   *
   * [mealDeliveryOrder] 要取消的配送订单
   * [reason] 取消原因 key，必须取自 [DeliveryCancelReason.key]
   * [cancelMsg] 选填备注
   *
   * 返回值：成功（含幂等「此前已取消」）返回 CancelDeliveryResult，
   * 失败返回 null（失败的提示文案已经在方法内部 toast 过了）
   *
   * 幂等：服务端对已取消的单直接返回成功、不重复扣费，
   * 所以失败后可以放心让商家重试
   */
  Future<CancelDeliveryResult?> cancelMealDeliveryOrder(
    BuildContext context,
    MealDeliveryOrder mealDeliveryOrder, {
    required String reason,
    String? cancelMsg,
  }) async {
    final orderId = mealDeliveryOrder.id;
    if (orderId == null || orderId.isEmpty) {
      showTextToast(context, "配送订单ID为空，无法取消！");
      return null;
    }

    try {
      showPleaseWaitLoading(context);
      // 成功不在这一层 toast：要区分「首次取消 / 幂等已取消 / 取消费用未知」
      // 三种文案，由 view 层根据 result 决定
      final result = await cancelDeliveryOrderByRemote(
        mealDeliveryOrder,
        reason: reason,
        cancelMsg: cancelMsg,
      );
      closeAllLoading();
      return result;
    } on ShowableException catch (e) {
      showTextToast(context, e.message);
    } catch (e, st) {
      print("cancelMealDeliveryOrder, $e, $st");
      showTextToast(context, "取消配送失败，未知错误！");
    }
    closeAllLoading();
    return null;
  }

  /**
   * 把「这一单的状态已变成 [status]」同步到所有分组的列表
   *
   * 为什么不只改当前 tab：同一单可能同时出现在「在途」和「全部」两个列表里
   * （「全部」不过滤状态），只改一个会让另一个 tab 留着旧状态。
   * 底层 applyRealtimeUpdate 按 id 找、找不到就跳过，天然幂等，
   * 所以遍历所有控制器不会有「重复扣减角标」的问题。
   */
  void applyOrderStatusChanged(String? id, String? status) {
    if (id == null || id.isEmpty || status == null) return;
    for (final MealDeliveryOrderListController controller
        in orderControllers) {
      controller.applyRealtimeUpdate(<String, dynamic>{
        'id': id,
        'status': status,
      });
    }
  }
}
