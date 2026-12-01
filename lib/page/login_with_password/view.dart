import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_agreement_row.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_bottom_bar.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_button.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_text_field.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/material_symbol.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'logic.dart';

/// 密码登录：手机号 + 密码，底部「同意协议 + 登录」。
class LoginWithPasswordPage extends StatelessWidget {
  LoginWithPasswordPage({Key? key}) : super(key: key);

  final logic = Get.put(LoginWithPasswordLogic());
  final state = Get.find<LoginWithPasswordLogic>().state;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<LoginWithPasswordLogic>(
      assignId: true,
      builder: (logic) {
        return PageScaffold(
          backgroundColor: ErgenColors.canvas,
          extendBody: false,
          extendBodyBehindAppBar: false,
          appBar: const AppBarScaffold(titleString: '密码登录'),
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
                Text(
                  '使用手机号和密码登录',
                  style: ErgenType.bodySmall.copyWith(color: ErgenColors.inkTertiary),
                ),
                const SizedBox(height: ErgenSpacing.xl),
                ErgenTextField(
                  label: '手机号',
                  hintText: '请输入手机号',
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  onChanged: (String value) => logic.onPhoneNumberChanged(value),
                ),
                const SizedBox(height: ErgenSpacing.md),
                Obx(
                  () => ErgenTextField(
                    label: '密码',
                    hintText: '请输入密码',
                    obscureText: state.obscurePassword.value,
                    textInputAction: TextInputAction.done,
                    onChanged: (String value) => logic.onPasswordChanged(value),
                    suffix: IconButton(
                      onPressed: logic.invertObscurePassword,
                      icon: MaterialSymbol(
                        state.obscurePassword.value ? 'visibility_off' : 'visibility',
                        size: 20,
                        color: ErgenColors.inkTertiary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: ErgenBottomBar(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ErgenAgreementRow(agreed: state.hasAgreedToAgreements),
                const SizedBox(height: ErgenSpacing.sm),
                ErgenButton(
                  label: '登录',
                  expand: true,
                  onPressed: () => logic.login(context),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
