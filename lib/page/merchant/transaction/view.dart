import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:zheergen_merchant_end/common/getx/controller/merchant_controller.dart';
import 'package:zheergen_merchant_end/common/getx/controller/transaction_controller.dart';
import 'package:zheergen_merchant_end/common/models/transaction.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/container_card.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_empty_state.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/toast/toast_utils.dart'
    as ergen_toast;

import '../../../common/easy_refresh/ergen_refresh.dart';
import '../../../common/exception/showable_exception.dart';
import '../../../common/models/transaction_type.dart';
import 'logic.dart';

/// 账户流水：钱进来、钱出去的账本。
///
/// 每一笔是一张卡，右边放金额（收入绿、支出墨），左边放类型 + 时间，
/// 第二行给「这笔之后的余额」——商家核对账时最常看的就是这两个数。
class TransactionPage extends StatelessWidget {
  TransactionPage({Key? key}) : super(key: key);

  final logic = Get.put(TransactionLogic());
  final state = Get.find<TransactionLogic>().state;
  final transactionController = TransactionController.to;
  final merchant = MerchantController.to.merchant;
  final DateFormat transactionDateFormat = DateFormat('yyyy-MM-dd HH:mm');

  @override
  Widget build(BuildContext context) {
    return GetBuilder<TransactionLogic>(
      assignId: true,
      builder: (logic) {
        return PageScaffold(
          backgroundColor: ErgenColors.canvas,
          extendBody: false,
          extendBodyBehindAppBar: false,
          appBar: const AppBarScaffold(titleString: '账户流水'),
          body: buildTransactionList(context),
        );
      },
    );
  }

  Widget buildTransactionList(BuildContext context) {
    return EasyRefresh(
      canRefreshAfterNoMore: true,
      canLoadAfterNoMore: true,
      onRefresh: () async {
        try {
          await transactionController.fetchTransactions(isRefresh: true);
          ergen_toast.showTextToast('已刷新');
          if (!transactionController.hasMore) {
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
        if (!transactionController.hasMore) {
          ergen_toast.showTextToast('没有更多数据了');
          return IndicatorResult.noMore;
        }
        try {
          await transactionController.fetchTransactions(isRefresh: false);
          ergen_toast.showTextToast('加载成功');
          if (!transactionController.hasMore) {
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
      controller: state.easyRefreshController,
      header: ErgenRefresh.header(position: IndicatorPosition.locator),
      footer: ErgenRefresh.footer(position: IndicatorPosition.locator),
      child: CustomScrollView(
        slivers: [
          const HeaderLocator.sliver(),
          Obx(
            () => transactionController.transactions.isEmpty
                ? buildEmpty()
                : SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        return buildTransaction(
                          context,
                          transactionController.transactions[index],
                          index,
                        );
                      },
                      childCount: transactionController.transactions.length,
                    ),
                  ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: ErgenSpacing.md)),
          const FooterLocator.sliver(),
          const SliverToBoxAdapter(child: SizedBox(height: ErgenSpacing.xxl)),
        ],
      ),
    );
  }

  Widget buildTransaction(
    BuildContext context,
    Transaction transaction,
    int index,
  ) {
    final amount = transaction.amount;
    final isIncome = amount > 0;
    final amountText = isIncome
        ? '+${_formatAmount(amount)}'
        : _formatAmount(amount);
    final description = transaction.description.trim();
    final createdAt = transaction.createdAt;

    return ContainerCard(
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      TransactionType.fromKey(transaction.type)
                              ?.localized(context) ??
                          '流水',
                      style: ErgenType.body.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: ErgenSpacing.xxs),
                    Text(
                      createdAt == null ? '—' : transactionDateFormat.format(createdAt),
                      style: ErgenType.caption.copyWith(color: ErgenColors.inkTertiary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: ErgenSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    amountText,
                    style: ErgenType.numberSmall.copyWith(
                      color: isIncome ? ErgenColors.success : ErgenColors.ink,
                    ),
                  ),
                  const SizedBox(height: ErgenSpacing.xxs),
                  Text(
                    '余额 ${_formatAmount(transaction.availableFundsAfter)}',
                    style: ErgenType.caption.copyWith(color: ErgenColors.inkTertiary),
                  ),
                ],
              ),
            ],
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: ErgenSpacing.xs),
            Text(
              description,
              style: ErgenType.bodySmall.copyWith(color: ErgenColors.inkSecondary),
            ),
          ],
        ],
      ),
    );
  }

  /// 金额去掉无意义的 `.0`，非整数保留两位。
  static String _formatAmount(double value) {
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value.toStringAsFixed(2);
  }

  Widget buildEmpty() {    return const SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          ErgenSpacing.page,
          ErgenSpacing.xl,
          ErgenSpacing.page,
          0,
        ),
        child: ErgenEmptyState(
          iconName: 'receipt_long',
          title: '还没有账户流水',
          description: '订单结算后会在这里留下记录',
        ),
      ),
    );
  }
}
