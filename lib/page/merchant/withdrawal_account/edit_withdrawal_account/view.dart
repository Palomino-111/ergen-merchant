import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/getx/controller/merchant_controller.dart';
import 'package:zheergen_merchant_end/common/models/withdrawal_account.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_bottom_bar.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_button.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_confirm_dialog.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_text_field.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'package:zheergen_merchant_end/page/merchant/withdrawal_account/edit_withdrawal_account/state.dart';
import 'package:zheergen_merchant_end/page/merchant/withdrawal_account/widgets/default_account_switch.dart';
import 'logic.dart';

/// 编辑提现账号：和新增同一套表单，底部换成「删除 + 更新」。
///
/// 删除是破坏性操作，走 `danger` 变体 + 二次确认（`showErgenConfirmDialog`），
/// 不用原来的 `TextDialog`（深色半透明卡）。
class EditWithdrawalAccountPage extends StatelessWidget {
  final EditWithdrawalAccountLogic logic;
  final EditWithdrawalAccountState state;
  final merchant = MerchantController.to.merchant;

  EditWithdrawalAccountPage(WithdrawalAccount withdrawalAccount, {Key? key})
      : logic = Get.put(EditWithdrawalAccountLogic(withdrawalAccount)),
        state = Get.find<EditWithdrawalAccountLogic>().state,
        super(key: key);

  @override
  Widget build(BuildContext context) {
    return GetBuilder<EditWithdrawalAccountLogic>(
      assignId: true,
      builder: (logic) {
        return PageScaffold(
          backgroundColor: ErgenColors.canvas,
          extendBody: false,
          extendBodyBehindAppBar: false,
          appBar: const AppBarScaffold(titleString: '编辑提现账号'),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              ErgenSpacing.page,
              ErgenSpacing.md,
              ErgenSpacing.page,
              ErgenSpacing.xl,
            ),
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ErgenTextField(
                  controller: state.bankNameController,
                  label: '银行名称',
                  hintText: '填写银行名称',
                ),
                const SizedBox(height: ErgenSpacing.md),
                ErgenTextField(
                  controller: state.bankAccountNumberController,
                  label: '银行卡账号',
                  hintText: '填写银行卡账号',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: ErgenSpacing.md),
                ErgenTextField(
                  controller: state.bankAccountHolderController,
                  label: '银行卡户主',
                  hintText: '填写银行卡户主',
                ),
                DefaultAccountSwitch(isDefault: state.isDefault),
              ],
            ),
          ),
          bottomNavigationBar: ErgenBottomBar(
            child: Row(
              children: [
                Expanded(
                  child: ErgenButton(
                    label: '删除',
                    variant: ErgenButtonVariant.danger,
                    expand: true,
                    onPressed: () => showDeleteAlertDialog(context),
                  ),
                ),
                const SizedBox(width: ErgenSpacing.sm),
                Expanded(
                  child: ErgenButton(
                    label: '更新',
                    expand: true,
                    onPressed: () => logic.updateWithdrawalAccount(context),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> showDeleteAlertDialog(BuildContext context) async {
    final confirmed = await showErgenConfirmDialog(
      context,
      title: '删除这个提现账号？',
      message: '删除后如果它是默认账号，需要重新设置一个。',
      confirmLabel: '删除',
      destructive: true,
    );
    if (!confirmed) return;
    await logic.deleteWithdrawalAccount(context);
  }
}
