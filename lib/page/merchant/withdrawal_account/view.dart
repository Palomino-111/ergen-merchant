import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/getx/controller/merchant_controller.dart';
import 'package:zheergen_merchant_end/common/models/withdrawal_account.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_size.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/container_card.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_bottom_bar.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_button.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_empty_state.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/material_symbol.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/pressable_scale.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/tag_pill.dart';
import 'package:zheergen_merchant_end/page/merchant/withdrawal_account/add_withdrawal_account/view.dart';
import 'package:zheergen_merchant_end/page/merchant/withdrawal_account/edit_withdrawal_account/view.dart';
import 'logic.dart';

/// 提现账号列表：结算打款打到哪张卡。
///
/// 一张卡一张白卡：银行名做主信息，账号/户主做辅信息，默认账号挂一个
/// `brandSoft` 标签。点卡片进编辑，底部一颗「添加提现账号」。
class WithdrawalAccountPage extends StatelessWidget {
  WithdrawalAccountPage({Key? key}) : super(key: key);

  final logic = Get.put(WithdrawalAccountLogic());
  final state = Get.find<WithdrawalAccountLogic>().state;
  final merchant = MerchantController.to.merchant;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<WithdrawalAccountLogic>(
      assignId: true,
      builder: (logic) {
        return PageScaffold(
          backgroundColor: ErgenColors.canvas,
          extendBody: false,
          extendBodyBehindAppBar: false,
          appBar: const AppBarScaffold(titleString: '提现账号'),
          body: Obx(() {
            final accounts = MerchantController.to.withdrawalAccountList;
            if (accounts.isEmpty) {
              return SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    ErgenSpacing.page,
                    ErgenSpacing.xl,
                    ErgenSpacing.page,
                    0,
                  ),
                  child: ErgenEmptyState(
                    iconName: 'account_balance',
                    title: '还没有提现账号',
                    description: '添加一张银行卡，结算时用',
                    actionLabel: '添加提现账号',
                    onAction: () async {
                      await Get.to(AddWithdrawalAccountPage());
                    },
                  ),
                ),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.only(
                top: ErgenSpacing.xs,
                bottom: ErgenSpacing.xl,
              ),
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: accounts.length,
              itemBuilder: (context, index) =>
                  buildWithdrawalAccount(accounts[index], index),
            );
          }),
          bottomNavigationBar: ErgenBottomBar(
            child: ErgenButton(
              label: '添加提现账号',
              expand: true,
              leading: const MaterialSymbol(
                'add',
                size: ErgenSize.iconXs,
                color: ErgenColors.onAction,
              ),
              onPressed: () async {
                await Get.to(AddWithdrawalAccountPage());
              },
            ),
          ),
        );
      },
    );
  }

  Widget buildWithdrawalAccount(WithdrawalAccount account, int index) {
    return GestureDetector(
      onTap: () => Get.to(EditWithdrawalAccountPage(account)),
      child: PressableScale(
        child: ContainerCard(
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
                children: [
                  Expanded(
                    child: Text(
                      account.bankName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ErgenType.body.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (account.isDefault) ...[
                    const TagPill('默认'),
                    const SizedBox(width: ErgenSpacing.xs),
                  ],
                  const MaterialSymbol(
                    'chevron_right',
                    size: ErgenSize.iconXs,
                    color: ErgenColors.inkFaint,
                  ),
                ],
              ),
              const SizedBox(height: ErgenSpacing.xs),
              _buildMeta('账号', account.bankAccountNumber),
              const SizedBox(height: ErgenSpacing.xxs),
              _buildMeta('户主', account.bankAccountHolder),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMeta(String label, String value) {
    return Row(
      children: [
        Text(
          label,
          style: ErgenType.caption.copyWith(color: ErgenColors.inkTertiary),
        ),
        const SizedBox(width: ErgenSpacing.xs),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ErgenType.bodySmall.copyWith(color: ErgenColors.inkSecondary),
          ),
        ),
      ],
    );
  }
}
