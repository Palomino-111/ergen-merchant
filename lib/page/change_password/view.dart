import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_bottom_bar.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_button.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_text_field.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/material_symbol.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'logic.dart';

/// 修改密码：一个输入框 + 规则提示，底部一颗主按钮。
class ChangePasswordPage extends StatelessWidget {
  ChangePasswordPage({Key? key}) : super(key: key);

  final logic = Get.put(ChangePasswordLogic());
  final state = Get.find<ChangePasswordLogic>().state;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ChangePasswordLogic>(
      assignId: true,
      builder: (logic) {
        return PageScaffold(
          backgroundColor: ErgenColors.canvas,
          extendBody: false,
          extendBodyBehindAppBar: false,
          appBar: const AppBarScaffold(titleString: '修改密码'),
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
                Obx(
                  () => ErgenTextField(
                    label: '新的密码',
                    hintText: '请输入新的密码',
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
                const SizedBox(height: ErgenSpacing.xs),
                Text(
                  '请设置 8-32 位包含数字、字母的密码',
                  style: ErgenType.caption.copyWith(color: ErgenColors.inkTertiary),
                ),
              ],
            ),
          ),
          bottomNavigationBar: ErgenBottomBar(
            child: ErgenButton(
              label: '修改密码',
              expand: true,
              onPressed: () => logic.changePassword(context),
            ),
          ),
        );
      },
    );
  }
}
