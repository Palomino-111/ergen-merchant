import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:zheergen_merchant_end/common/easy_refresh/ergen_refresh.dart';
import 'package:zheergen_merchant_end/common/getx/controller/meal_delivery_order_controller/meal_delivery_order_list_controller.dart';
import 'package:zheergen_merchant_end/common/models/delivery_status.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_size.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/container_card.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_button.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_confirm_dialog.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_dialog_card.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_empty_state.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_text_field.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/material_symbol.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/tag_pill.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/toast/toast_utils.dart'
    as ergen_toast;
import 'package:zheergen_merchant_end/common/widget/keep_alive_scaffold.dart';
import 'package:zheergen_merchant_end/page/main/logic.dart';
import 'package:zheergen_merchant_end/page/main/plan/widgets/plan_group_tab_bar.dart';

import '../../../common/exception/showable_exception.dart';
import '../../../common/models/cancel_delivery_result.dart';
import '../../../common/models/delivery_cancel_reason.dart';
import '../../../common/models/dish_sku.dart';
import '../../../common/models/dispatch_result.dart';
import '../../../common/models/meal.dart';
import '../../../common/models/meal_delivery_order.dart';
import '../../../common/utility/common.dart';
import 'logic.dart';

/// 生产计划：商家每天开着的那一屏。
///
/// ERGEN 化之后这一屏的骨架变成了「页内 h1 + 白胶囊分组条 + 卡片列表」：
/// - 没有 AppBar。标题直接写成页面里的 h1（28/700），顶栏留给滚动内容自己用；
/// - 分组条是自绘胶囊（[PlanGroupTabBar]），不再是压在内容上的半透明 TabBar；
/// - 订单卡是白底 r20 卡片，信息按「时间 → 菜品 → 单号 → 操作」从上往下排。
class PlanPage extends StatefulWidget {
  const PlanPage({Key? key}) : super(key: key);

  @override
  PlanStatefulWidget createState() => PlanStatefulWidget();
}

class PlanStatefulWidget extends State<PlanPage>
    with AutomaticKeepAliveClientMixin {
  final logic = Get.put(PlanLogic());
  final state = Get.find<PlanLogic>().state;
  final mainLogic = Get.find<MainLogic>();
  final DateFormat planDateFormat = DateFormat('MM-dd HH:mm');

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return GetBuilder<PlanLogic>(
      assignId: true,
      builder: (logic) {
        return PageScaffold(
          backgroundColor: ErgenColors.canvas,
          extendBody: false,
          extendBodyBehindAppBar: false,
          body: Column(
            children: [
              buildHeader(context),
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: (ScrollNotification notification) {
                    if (notification is OverscrollNotification) {
                      // 在**最后一个**分组 tab 上继续上滑 = 想去「我的」。
                      // 不写死 index：加减 tab 时这里最容易漏改
                      if (mainLogic.planTabController.index ==
                          mainLogic.planTabController.length - 1) {
                        mainLogic.mainTabController.animateTo(
                          1,
                          duration: const Duration(milliseconds: 500),
                        );
                      }
                    }
                    return true;
                  },
                  child: TabBarView(
                    controller: mainLogic.planTabController,
                    // tab 顺序 = orderControllers 顺序 = DeliveryStatusGroup 声明顺序
                    children: [
                      for (final MealDeliveryOrderListController controller
                          in logic.orderControllers)
                        KeepAliveScaffold(
                          child: buildOrderTab(context, controller),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 页头：标题 + 刷新。
  ///
  /// 原来这一整条是 AppBar 里的滚动 TabBar，现在拆成「静态页头 + 滚动内容」，
  /// 所以刷新动作要有地方放 —— 放在标题右边，跟手指下拉刷新是同一个入口。
  Widget buildHeader(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              ErgenSpacing.page,
              ErgenSpacing.xs,
              ErgenSpacing.page,
              ErgenSpacing.sm,
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    '生产计划',
                    style: ErgenType.h1,
                  ),
                ),
                _HeaderIconAction(
                  icon: 'refresh',
                  tooltip: '刷新',
                  onTap: refreshCurrentGroup,
                ),
              ],
            ),
          ),
          PlanGroupTabBar(
            tabController: mainLogic.planTabController,
            controllers: logic.orderControllers,
          ),
          const SizedBox(height: ErgenSpacing.sm),
        ],
      ),
    );
  }

  /// 刷新当前分组。
  ///
  /// 走 EasyRefresh 的 callRefresh，而不是直接调 controller.fetch：
  /// 按钮和下拉手势两条路径必须落在同一套回调上（都有 toast、都会复位分页），
  /// 否则「按钮刷完还能继续加载」这种状态差异迟早会咬人。
  void refreshCurrentGroup() {
    final index = mainLogic.planTabController.index;
    if (index < 0 || index >= logic.orderControllers.length) return;
    final controller = logic.orderControllers[index];
    state.easyRefreshControllers[controller.group]?.callRefresh();
  }

  @override
  bool get wantKeepAlive => true;

  /**
   * 一个分组的订单列表。
   *
   * 三个 tab 共用这一份实现：分组之间的差异（status 集合、排序方向、
   * 要不要角标、文案）全部来自 [MealDeliveryOrderListController.group]，
   * 所以这里没有一行「这是哪个 tab」的判断。
   *
   */
  Widget buildOrderTab(
    BuildContext context,
    MealDeliveryOrderListController controller,
  ) {
    final EasyRefreshController easyRefreshController =
        state.easyRefreshControllers[controller.group]!;
    return EasyRefresh(
      refreshOnStart: true,
      canRefreshAfterNoMore: true,
      canLoadAfterNoMore: true,
      onRefresh: () async {
        try {
          await controller.fetchMealDeliveryOrders(isRefresh: true);
          ergen_toast.showTextToast('已刷新');
          if (!controller.hasMore) {
            return IndicatorResult.noMore;
          }
          return IndicatorResult.success;
        } on ShowableException catch (e) {
          ergen_toast.showTextToast(e.message);
        } catch (e) {
          ergen_toast.showTextToast('未知错误');
        }
        return IndicatorResult.fail;
      },
      onLoad: () async {
        if (!controller.hasMore) {
          ergen_toast.showTextToast('没有更多数据了');
          return IndicatorResult.noMore;
        }
        try {
          await controller.fetchMealDeliveryOrders(isRefresh: false);
          ergen_toast.showTextToast('加载成功');
          if (!controller.hasMore) {
            return IndicatorResult.noMore;
          }
          return IndicatorResult.success;
        } on ShowableException catch (e) {
          ergen_toast.showTextToast(e.message);
        } catch (e) {
          ergen_toast.showTextToast('未知错误');
        }
        return IndicatorResult.fail;
      },
      controller: easyRefreshController,
      header: ErgenRefresh.header(position: IndicatorPosition.locator),
      footer: ErgenRefresh.footer(position: IndicatorPosition.locator),
      child: CustomScrollView(
        slivers: [
          // 页头是静态的（在 Column 里），列表从第一条数据直接开始，不需要
          // 再拿 AppBar 高度做占位。
          const HeaderLocator.sliver(),
          Obx(
            () => controller.orders.isEmpty
                ? buildEmpty(context, controller.group.emptyText)
                : SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        return buildMealDeliveryOrder(
                          context,
                          controller.orders[index],
                          index,
                          showStatus: controller.group.showItemStatus,
                        );
                      },
                      childCount: controller.orders.length,
                    ),
                  ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: controller.orders.isEmpty
                  ? ErgenSpacing.xl
                  : ErgenSpacing.md,
            ),
          ),
          const FooterLocator.sliver(),
          // 底栏是 Scaffold 的 bottomNavigationBar（extendBody: false），
          // 已经占掉了自己的高度，这里只留一点呼吸空间。
          const SliverToBoxAdapter(
            child: SizedBox(height: ErgenSpacing.xxl),
          ),
        ],
      ),
    );
  }

  Widget buildMealDeliveryOrder(
    BuildContext context,
    MealDeliveryOrder mealDeliveryOrder,
    int index, {
    // 同一个分组内状态是恒定的，展示「配送状态」是纯噪音；
    // 只有「已结束」组混着已送达/已收货/已取消才需要（见 DeliveryStatusGroup）
    required bool showStatus,
  }) {
    final DeliveryStatus? deliveryStatus =
        DeliveryStatus.fromKey(mealDeliveryOrder.status);
    final bool canDispatch =
        deliveryStatus == DeliveryStatus.awaitingPreparation ||
            deliveryStatus == DeliveryStatus.preparing;
    // 服务端只接受 awaiting_delivery / delivering 的取消（另有 409 保护待制作
    // 状态），所以按钮也只在「在途」组露出，避免商家在不能取消的时候白点
    final bool canCancel =
        deliveryStatus == DeliveryStatus.awaitingDelivery ||
            deliveryStatus == DeliveryStatus.delivering;
    final bool isCancelled = deliveryStatus == DeliveryStatus.cancelled;

    final Widget card = ContainerCard(
      margin: EdgeInsets.fromLTRB(
        ErgenSpacing.page,
        index == 0 ? ErgenSpacing.xs : ErgenSpacing.sm,
        ErgenSpacing.page,
        0,
      ),
      padding: const EdgeInsets.all(ErgenSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 时间 + 状态：卡片的第一眼信息，数字用 tnum 对齐
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                // TODO(li): 出餐时间（出餐时间 = 用户用餐时间/送达时间 - 配送所需时间 - 出餐时间buffer【5分钟】），先暂时直接使用预计送达时间
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('预计送达', style: ErgenType.caption),
                    const SizedBox(height: ErgenSpacing.xxs),
                    Text(
                      planDateFormat.format(mealDeliveryOrder.deliveryTime),
                      style: ErgenType.numberSmall,
                    ),
                  ],
                ),
              ),
              if (showStatus && deliveryStatus != null) ...[
                const SizedBox(width: ErgenSpacing.xs),
                TagPill(
                  deliveryStatus.localized(context) ?? '',
                  backgroundColor: isCancelled
                      ? ErgenColors.dangerSoft
                      : ErgenColors.surfaceMuted,
                  textColor:
                      isCancelled ? ErgenColors.danger : ErgenColors.inkSecondary,
                ),
              ],
            ],
          ),
          const SizedBox(height: ErgenSpacing.sm),
          buildFoodsSection(mealDeliveryOrder),
          const SizedBox(height: ErgenSpacing.sm),
          // 单号 + 复制：单号是商家跟客服/骑手沟通时的唯一凭据，要能一眼找到
          Row(
            children: [
              Expanded(
                child: Text(
                  '配送单 ${mealDeliveryOrder.id}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ErgenType.caption.copyWith(
                    color: ErgenColors.inkTertiary,
                  ),
                ),
              ),
              _CardTextAction(
                icon: 'content_copy',
                label: '复制',
                onTap: () => _copyOrderId(mealDeliveryOrder),
              ),
            ],
          ),
          const SizedBox(height: ErgenSpacing.sm),
          Row(
            children: [
              Expanded(
                child: ErgenButton(
                  label: '联系客户',
                  height: 44,
                  variant: ErgenButtonVariant.secondary,
                  labelStyle: ErgenType.button,
                  onPressed: () => _callCustomer(mealDeliveryOrder),
                ),
              ),
              if (canDispatch) ...[
                const SizedBox(width: ErgenSpacing.sm),
                Expanded(
                  child: ErgenButton(
                    label: '派单',
                    height: 44,
                    labelStyle: ErgenType.button,
                    leading: const MaterialSymbol(
                      'send',
                      size: 16,
                      color: ErgenColors.onAction,
                    ),
                    onPressed: () => showConfirmDispatchAlertDialog(
                      context,
                      mealDeliveryOrder,
                    ),
                  ),
                ),
              ],
              if (canCancel) ...[
                const SizedBox(width: ErgenSpacing.sm),
                Expanded(
                  child: ErgenButton(
                    label: '取消配送',
                    height: 44,
                    variant: ErgenButtonVariant.danger,
                    labelStyle: ErgenType.button,
                    onPressed: () => showCancelDeliveryDialog(
                      context,
                      mealDeliveryOrder,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );

    // 取消单和正常完成的单在「已结束」里混排，压暗一档才分得出来。
    return isCancelled ? Opacity(opacity: 0.55, child: card) : card;
  }

  /// 菜品区。
  ///
  /// 列表接口已经把 meal / dish_sku 嵌套查回来了，直接用，避免每个 item
  /// 再单独查一次餐品（N+1）；只有 meal 关联缺失时才回退到单独查询。
  Widget buildFoodsSection(MealDeliveryOrder mealDeliveryOrder) {
    final Meal? meal = mealDeliveryOrder.meal;
    if (meal != null) return buildFoods(meal);

    final String? mealId = mealDeliveryOrder.mealId;
    if (mealId == null) {
      return const Text('菜品获取失败', style: ErgenType.caption);
    }

    return FutureBuilder<Meal?>(
      future: logic.mealRepository.getOneById(mealId),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Text('菜品加载中…', style: ErgenType.caption);
        }
        final meal = snap.data;
        if (snap.hasError || meal == null) {
          return const Text('菜品获取失败', style: ErgenType.caption);
        }
        return buildFoods(meal);
      },
    );
  }

  Widget buildFoods(Meal meal) {
    final List<DishSku>? dishSkus = meal.dishSkus;
    if (dishSkus == null || dishSkus.isEmpty) {
      return const SizedBox.shrink();
    }
    // 老实现是「菜品名 + 一张 assets/test.jpeg 假图 + 白色 10% 遮罩」的 chip，
    // 那张图对所有菜都一样，除了增加视觉噪音没有信息量；换成中性标签后
    // 一单几个菜一眼能数清，也不再每个 chip 挂一层 Stack。
    return Wrap(
      spacing: ErgenSpacing.xs,
      runSpacing: ErgenSpacing.xs,
      children: <Widget>[
        for (final DishSku dishSku in dishSkus)
          TagPill(
            dishSku.name,
            backgroundColor: ErgenColors.surfaceMuted,
            textColor: ErgenColors.inkSecondary,
          ),
      ],
    );
  }

  /// 空列表占位。文案按分组传（空 tab 现在很常见，一句通用的「没有订单」
  /// 会让商家分不清是「真的没单」还是「这一组本来就没内容」）
  Widget buildEmpty(BuildContext context, String text) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          ErgenSpacing.page,
          ErgenSpacing.xl,
          ErgenSpacing.page,
          0,
        ),
        child: ErgenEmptyState(
          iconName: 'inbox',
          title: text,
          description: '下拉可以刷新，换个分组也许有单',
        ),
      ),
    );
  }

  void _copyOrderId(MealDeliveryOrder mealDeliveryOrder) {
    final String? id = mealDeliveryOrder.id;
    if (id == null) return;
    Clipboard.setData(ClipboardData(text: id));
    ergen_toast.showTextToast('已复制配送单号');
  }

  Future<void> _callCustomer(MealDeliveryOrder mealDeliveryOrder) async {
    // 模型里 phone 声明成非空 String，但 fromJson 是 dynamic 直接赋值，
    // 服务端返回 null 时会漏到运行时，所以这里按可空处理。
    final String? phone = mealDeliveryOrder.phone;
    if (phone == null || phone.isEmpty) {
      ergen_toast.showTextToast('该订单没有联系电话');
      return;
    }
    // 不要用 canLaunchUrl 兜底：Android 11+ 包可见性下它可能误报 false，
    // 真正拉起拨号盘的是 launchUrl（startActivity 不受可见性限制）。
    if (!await makePhoneCall(phone)) {
      ergen_toast.showTextToast('无法打开拨号，请手动拨打 $phone');
    }
  }

  /**
   * 确认派单（呼叫骑手）
   *
   * 这一步会花**真钱**：服务端会向快递100 下发真实运力订单并扣费，
   * 所以内容上必须明确告知费用，逻辑上任何情况都不要自动重试
   */
  Future<void> showConfirmDispatchAlertDialog(
    BuildContext context,
    MealDeliveryOrder mealDeliveryOrder,
  ) async {
    final bool confirmed = await showErgenConfirmDialog(
      context,
      title: '确认呼叫骑手？',
      message: '将向骑手派发真实运力订单，并产生真实配送费用。',
      confirmLabel: '确认派单',
    );
    if (!confirmed) return;

    // 状态检查
    // 列表数据可能是几分钟前拉的，用户点的时候服务端状态可能早变了
    // 只有 awaiting_preparation / preparing 可发单；
    // awaiting_delivery 是派单成功后的目标状态，放行它等于允许重复派单（重复扣费）
    final status = DeliveryStatus.fromKey(mealDeliveryOrder.status);
    if (status != DeliveryStatus.awaitingPreparation &&
        status != DeliveryStatus.preparing) {
      ergen_toast.showTextToast(
        '状态错误，当前状态：${status?.localized(context)}',
      );
      return;
    }

    // 派单。失败时 logic 内部已经提示过了，返回 null 表示没成功
    final DispatchResult? result = await logic.dispatchMealDeliveryOrder(
      context,
      mealDeliveryOrder,
    );

    if (result == null) return;

    ergen_toast.showTextToast(
      result.alreadyDispatched ? '该单已派过，本次未重复下单' : '派单成功',
    );

    // 局部更新这一项，不要整体刷新列表。
    //
    // 走控制器的按 id 更新，而不是像以前那样按下标直接赋值：
    // 现在有 Realtime 订阅，这一条可能已经被推送先一步从「待制作」里移除了，
    // 那时候按下标赋值要么越界崩溃、要么覆盖到别的单单。
    // 按 id 找不到就什么都不做，天然幂等，也不会重复扣角标。
    logic.toPrepareController.applyDispatched(
      mealDeliveryOrder.id,
      result.status,
    );
  }

  /// 取消配送
  ///
  /// 原因弹窗本身就是确认步骤（会有取消费），所以不再叠一层二次确认。
  /// 成功后只做局部更新、不整体刷新：
  /// - 「在途」：这一单必须立刻消失（applyOrderStatusChanged 按 id 移出分组）；
  /// - 「全部」：同一单保留卡片、状态刷成「已取消」；
  /// - 「已结束」：这里不管，靠下拉刷新带出来——Realtime 只更新已在列表里的单，
  ///   不会把单插进另一个分组，所以刷新是最稳妥的。
  Future<void> showCancelDeliveryDialog(
    BuildContext context,
    MealDeliveryOrder mealDeliveryOrder,
  ) async {
    // 列表数据可能是几分钟前拉的，点的时候服务端状态可能已经变了：
    // 已送达/已收货的单服务端会 409，这里先本地拦一次，避免白跑一次请求
    final DeliveryStatus? status =
        DeliveryStatus.fromKey(mealDeliveryOrder.status);
    if (status != DeliveryStatus.awaitingDelivery &&
        status != DeliveryStatus.delivering) {
      ergen_toast.showTextToast('状态错误，当前状态：${status?.localized(context)}');
      return;
    }

    // 点「再想想」/ 遮罩 / 返回键都是 pop(null)，表示不取消
    final _CancelDeliveryRequest? request =
        await showDialog<_CancelDeliveryRequest>(
      context: context,
      builder: (_) => const _CancelDeliveryDialog(),
    );
    if (request == null) return;

    // 失败时 logic 内部已经 toast 过了，返回 null 表示没取消成功
    final CancelDeliveryResult? result = await logic.cancelMealDeliveryOrder(
      context,
      mealDeliveryOrder,
      reason: request.reason.key,
      cancelMsg: request.cancelMsg,
    );
    if (result == null) return;

    // 三种「成功」的语义不同，文案必须分开：
    // ①幂等：这单其实早已取消，本次没有重复取消/重复扣费；
    // ②明确有取消费；
    // ③上游没回 cancel_fee（cancel_fee_known=false）——这不等于免费，
    //   说「免费」是错的，只能说以实际账单为准。
    if (result.alreadyCancelled) {
      ergen_toast.showTextToast('该单此前已取消，本次未重复取消');
    } else if (result.hasFee) {
      ergen_toast.showTextToast(
        '已取消，产生取消费 ¥${_formatCancelFee(result.cancelFee!)}',
      );
    } else if (!result.cancelFeeKnown) {
      ergen_toast.showTextToast('已取消，取消费用以实际账单为准');
    } else {
      ergen_toast.showTextToast('已取消');
    }

    // 局部更新所有分组里的这一单：按 id 找、找不到就跳过，天然幂等。
    // 走 applyRealtimeUpdate 而不是按下标赋值，和 Realtime 推送共用一条路径，
    // 不会出现「推送先一步移除后按下标越界/覆盖别人」的问题。
    logic.applyOrderStatusChanged(mealDeliveryOrder.id, result.status);
  }
}

/// 取消费用的展示格式：整数不带小数（2.0 → 2），否则保留两位。
String _formatCancelFee(double fee) {
  return fee == fee.roundToDouble()
      ? fee.toStringAsFixed(0)
      : fee.toStringAsFixed(2);
}

/// 弹窗里用户选中的取消请求（原因必填、备注选填）。
class _CancelDeliveryRequest {
  const _CancelDeliveryRequest({required this.reason, this.cancelMsg});

  final DeliveryCancelReason reason;
  final String? cancelMsg;
}

/// 「取消配送」原因选择弹窗。
///
/// 服务端 reason 必填且只认 [DeliveryCancelReason] 里的 8 个 key，所以用
/// 单选列表而不是下拉：选项带说明文字，商家不用猜「其他」该填什么。
class _CancelDeliveryDialog extends StatefulWidget {
  const _CancelDeliveryDialog();

  @override
  State<_CancelDeliveryDialog> createState() => _CancelDeliveryDialogState();
}

class _CancelDeliveryDialogState extends State<_CancelDeliveryDialog> {
  final TextEditingController _msgController = TextEditingController();
  DeliveryCancelReason? _reason;

  @override
  void dispose() {
    _msgController.dispose();
    super.dispose();
  }

  void _submit() {
    final DeliveryCancelReason? reason = _reason;
    if (reason == null) {
      ergen_toast.showTextToast('请先选择取消原因');
      return;
    }
    // 不弹二次确认：原因+备注本身就是确认动作，再叠一层只会让商家多点一次
    final String msg = _msgController.text.trim();
    Navigator.of(context).pop(
      _CancelDeliveryRequest(
        reason: reason,
        cancelMsg: msg.isEmpty ? null : msg,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ErgenDialogCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('取消配送', style: ErgenType.headlineSm),
          const SizedBox(height: ErgenSpacing.xs),
          Text(
            '骑手若已接单，取消可能产生违约取消费。',
            style: ErgenType.bodySmall.copyWith(
              color: ErgenColors.inkSecondary,
            ),
          ),
          const SizedBox(height: ErgenSpacing.md),
          // 8 条原因加输入框在多数手机上放不下，固定最大高度让列表自己滚动：
          // 弹窗不会顶出屏幕，底部按钮也不会被挤走
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 268),
            child: SingleChildScrollView(
              child: Column(
                children: <Widget>[
                  for (final DeliveryCancelReason reason
                      in DeliveryCancelReason.values)
                    _buildReasonOption(reason),
                ],
              ),
            ),
          ),
          const SizedBox(height: ErgenSpacing.sm),
          ErgenTextField(
            controller: _msgController,
            label: '备注（选填）',
            hintText: '例如：联系不上顾客',
            maxLines: 2,
          ),
          const SizedBox(height: ErgenSpacing.lg),
          Row(
            children: [
              Expanded(
                child: ErgenButton(
                  label: '再想想',
                  variant: ErgenButtonVariant.secondary,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: ErgenSpacing.sm),
              Expanded(
                child: ErgenButton(
                  label: '确认取消',
                  variant: ErgenButtonVariant.danger,
                  onPressed: _submit,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReasonOption(DeliveryCancelReason reason) {
    final bool selected = _reason == reason;
    return Padding(
      padding: const EdgeInsets.only(bottom: ErgenSpacing.xs),
      child: InkWell(
        onTap: () => setState(() => _reason = reason),
        borderRadius: BorderRadius.circular(ErgenRadius.input),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: ErgenSpacing.sm,
            vertical: ErgenSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: selected
                ? ErgenColors.brandSoftLight
                : ErgenColors.surfaceMuted,
            borderRadius: BorderRadius.circular(ErgenRadius.input),
            border: Border.all(
              color: selected ? ErgenColors.brandLime : Colors.transparent,
              width: ErgenSize.borderThin,
            ),
          ),
          child: Row(
            children: [
              // 自绘单选圈，避免 Material Radio 默认主题和 ERGEN 卡片对不上
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? ErgenColors.brandLime : Colors.transparent,
                  border: Border.all(
                    color: selected
                        ? ErgenColors.brandLime
                        : ErgenColors.borderStrong,
                    width: ErgenSize.borderThin,
                  ),
                ),
                child: selected
                    ? const Icon(
                        Icons.check,
                        size: 12,
                        color: ErgenColors.brandOnLime,
                      )
                    : null,
              ),
              const SizedBox(width: ErgenSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reason.label,
                      style: ErgenType.labelMd.copyWith(
                        color: ErgenColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      reason.hint,
                      style: ErgenType.caption.copyWith(
                        color: ErgenColors.inkTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 页头右上角的图标动作（刷新等）。
class _HeaderIconAction extends StatelessWidget {
  const _HeaderIconAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final String icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: MaterialSymbol(
              icon,
              size: 22,
              color: ErgenColors.inkTertiary,
            ),
          ),
        ),
      ),
    );
  }
}

/// 卡片内的小文字动作（复制等），比 48 高的按钮轻一档。
class _CardTextAction extends StatelessWidget {
  const _CardTextAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(ErgenRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: ErgenSpacing.xs,
          vertical: ErgenSpacing.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            MaterialSymbol(icon, size: 14, color: ErgenColors.inkTertiary),
            const SizedBox(width: ErgenSpacing.xxs),
            Text(
              label,
              style: ErgenType.labelSm.copyWith(color: ErgenColors.inkSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
