import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/getx/controller/account_controller.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_bottom_bar.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_button.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_text_field.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'logic.dart';

/// 更换手机号：当前号码（只读）→ 新号码 → 验证码。
class ChangePhoneNumberPage extends StatelessWidget {
  ChangePhoneNumberPage({Key? key}) : super(key: key);

  final logic = Get.put(ChangePhoneNumberLogic());
  final state = Get.find<ChangePhoneNumberLogic>().state;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ChangePhoneNumberLogic>(
      assignId: true,
      builder: (logic) {
        return PageScaffold(
          backgroundColor: ErgenColors.canvas,
          extendBody: false,
          extendBodyBehindAppBar: false,
          appBar: const AppBarScaffold(titleString: '更换手机号码'),
          body: Obx(
            () => SingleChildScrollView(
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
                    '当前绑定的手机号',
                    style: ErgenType.labelMd.copyWith(color: ErgenColors.inkTertiary),
                  ),
                  const SizedBox(height: ErgenSpacing.xs),
                  Text(
                    '${AccountController.to.user.value?.phone ?? '—'}',
                    style: ErgenType.body.copyWith(color: ErgenColors.inkSecondary),
                  ),
                  const SizedBox(height: ErgenSpacing.xl),
                  ErgenTextField(
                    label: '新手机号',
                    hintText: '请输入新手机号',
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (String value) => logic.onNewPhoneNumberChanged(value),
                  ),
                  const SizedBox(height: ErgenSpacing.md),
                  ErgenTextField(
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
                ],
              ),
            ),
          ),
          bottomNavigationBar: ErgenBottomBar(
            child: ErgenButton(
              label: '确认更换',
              expand: true,
              onPressed: () => logic.changePhoneNumber(context),
            ),
          ),
        );
      },
    );
  }
}
