import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_agreement_row.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_bottom_bar.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_button.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_text_field.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'package:zheergen_merchant_end/page/login_with_password/view.dart';
import 'logic.dart';

/// 短信验证码登录：手机号 + 验证码，底部「同意协议 + 登录 + 密码登录」。
class LoginWithSMSVerificationCodePage extends StatelessWidget {
  LoginWithSMSVerificationCodePage({Key? key}) : super(key: key);

  final logic = Get.put(LoginWithSMSVerificationCodeLogic());
  final state = Get.find<LoginWithSMSVerificationCodeLogic>().state;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<LoginWithSMSVerificationCodeLogic>(
      assignId: true,
      builder: (logic) {
        return PageScaffold(
          backgroundColor: ErgenColors.canvas,
          extendBody: false,
          extendBodyBehindAppBar: false,
          appBar: const AppBarScaffold(titleString: '短信验证码登录'),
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
                  '未注册手机号将自动创建折耳根账号',
                  style: ErgenType.bodySmall.copyWith(color: ErgenColors.inkTertiary),
                ),
                const SizedBox(height: ErgenSpacing.xl),
                ErgenTextField(
                  label: '手机号',
                  hintText: '请输入手机号',
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (String value) => logic.onPhoneNumberChanged(value),
                ),
                const SizedBox(height: ErgenSpacing.md),
                Obx(
                  () => ErgenTextField(
                    label: '验证码',
                    hintText: '请输入验证码',
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (String value) =>
                        logic.onSMSVerificationCodeChanged(value),
                    suffix: TextButton(
                      onPressed: () => logic.getSMSVerificationCode(context),
                      child: Text(
                        '${state.textOfGetSMSVerificationCodeButton}',
                        style: ErgenType.labelMd.copyWith(
                          color: ErgenColors.brandInk,
                          fontWeight: FontWeight.w600,
                        ),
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
                const SizedBox(height: ErgenSpacing.xxs),
                ErgenButton(
                  label: '密码登录',
                  variant: ErgenButtonVariant.ghost,
                  expand: true,
                  onPressed: () async {
                    await Get.to(LoginWithPasswordPage());
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
