import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/getx/controller/merchant_controller.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_bottom_bar.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_button.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_text_field.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'package:zheergen_merchant_end/page/merchant/withdrawal_account/widgets/default_account_switch.dart';
import 'logic.dart';

/// 添加提现账号：三个字段 + 一个默认开关。
///
/// ERGEN 表单语言：标签在上（12/500 灰）、输入白底 52 高 r12、字段间距 16，
/// 底部一颗全宽主按钮。不再用「大圆角半透明块包 TextField + 底部悬浮按钮」。
class AddWithdrawalAccountPage extends StatelessWidget {
  AddWithdrawalAccountPage({Key? key}) : super(key: key);

  final logic = Get.put(AddWithdrawalAccountLogic());
  final state = Get.find<AddWithdrawalAccountLogic>().state;
  final merchant = MerchantController.to.merchant;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<AddWithdrawalAccountLogic>(
      assignId: true,
      builder: (logic) {
        return PageScaffold(
          backgroundColor: ErgenColors.canvas,
          extendBody: false,
          extendBodyBehindAppBar: false,
          appBar: const AppBarScaffold(titleString: '添加提现账号'),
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
                  label: '银行名称',
                  hintText: '填写银行名称',
                  onChanged: (String value) => state.bankName = value,
                ),
                const SizedBox(height: ErgenSpacing.md),
                ErgenTextField(
                  label: '银行卡账号',
                  hintText: '填写银行卡账号',
                  keyboardType: TextInputType.number,
                  onChanged: (String value) => state.bankAccountNumber = value,
                ),
                const SizedBox(height: ErgenSpacing.md),
                ErgenTextField(
                  label: '银行卡户主',
                  hintText: '填写银行卡户主',
                  onChanged: (String value) => state.bankAccountHolder = value,
                ),
                DefaultAccountSwitch(isDefault: state.isDefault),
              ],
            ),
          ),
          bottomNavigationBar: ErgenBottomBar(
            child: ErgenButton(
              label: '保存',
              expand: true,
              onPressed: () => logic.addWithdrawalAccount(context),
            ),
          ),
        );
      },
    );
  }
}
