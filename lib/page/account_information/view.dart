import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/getx/controller/account_controller.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_confirm_dialog.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_list_row.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/toast/toast_utils.dart' as ergen_toast;
import 'package:zheergen_merchant_end/page/change_password/view.dart';
import 'package:zheergen_merchant_end/page/change_phone_number/view.dart';
import 'package:zheergen_merchant_end/page/main/view.dart';
import 'logic.dart';

/// 账号：手机号（可换绑）、修改密码、退出登录。
class AccountInformationPage extends StatelessWidget {
  AccountInformationPage({Key? key}) : super(key: key);

  final logic = Get.put(AccountInformationLogic());
  final state = Get.find<AccountInformationLogic>().state;
  final user = AccountController.to.user;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<AccountInformationLogic>(
      assignId: true,
      builder: (logic) {
        return PageScaffold(
          backgroundColor: ErgenColors.canvas,
          extendBody: false,
          extendBodyBehindAppBar: false,
          appBar: const AppBarScaffold(titleString: '账号'),
          body: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: ErgenSpacing.xxl),
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ErgenSectionTitle('折耳根账号'),
                ErgenListCard(
                  rows: [
                    Obx(
                      () => ErgenListRow(
                        icon: 'smartphone',
                        label: '手机号码',
                        value: '${user.value?.phone ?? '—'}',
                        onTap: () async {
                          await Get.to(ChangePhoneNumberPage());
                        },
                      ),
                    ),
                    ErgenListRow(
                      icon: 'lock',
                      label: '修改密码',
                      onTap: () async {
                        await Get.to(ChangePasswordPage());
                      },
                    ),
                  ],
                ),
                const ErgenSectionTitle('操作'),
                ErgenListCard(
                  rows: [
                    ErgenListRow(
                      icon: 'logout',
                      label: '退出登录',
                      showChevron: false,
                      onTap: () => showLogoutAlertDialog(context),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> showLogoutAlertDialog(BuildContext context) async {
    final confirmed = await showErgenConfirmDialog(
      context,
      title: '确认退出登录？',
      message: '退出后需要重新输入手机号登录。',
      confirmLabel: '退出登录',
      destructive: true,
    );
    if (!confirmed) return;
    ergen_toast.showPleaseWaitLoading();
    await AccountController.to.logout();
    ergen_toast.closeAllLoading();
    Get.offAll(MainPage());
  }
}
