import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:zheergen_merchant_end/common/hive_names.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_size.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/container_card.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_bottom_bar.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_button.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/material_symbol.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'package:zheergen_merchant_end/page/main/view.dart';
import 'package:zheergen_merchant_end/page/web_view/view.dart';
import 'logic.dart';

/// 首次启动的协议签署页：品牌区 + 协议正文 + 「不同意 / 同意」双按钮。
class SignAgreementPage extends StatelessWidget {
  SignAgreementPage({Key? key}) : super(key: key);

  final logic = Get.put(SignAgreementLogic());
  final state = Get.find<SignAgreementLogic>().state;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<SignAgreementLogic>(
      assignId: true,
      builder: (logic) {
        return PageScaffold(
          backgroundColor: ErgenColors.canvas,
          extendBody: false,
          extendBodyBehindAppBar: false,
          appBar: AppBarScaffold(
            titleString: '欢迎使用折耳根',
            leading: Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: ErgenSpacing.xs),
                child: IconButton(
                  onPressed: SystemNavigator.pop,
                  icon: const MaterialSymbol(
                    'arrow_back_ios_new',
                    size: ErgenSize.iconXs,
                    color: ErgenColors.ink,
                  ),
                ),
              ),
            ),
          ),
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
                ContainerCard(
                  padding: const EdgeInsets.all(ErgenSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '折耳根商家服务协议',
                        style: ErgenType.headlineSm.copyWith(color: ErgenColors.ink),
                      ),
                      const SizedBox(height: ErgenSpacing.sm),
                      Text.rich(
                        TextSpan(
                          style: ErgenType.bodySmall.copyWith(
                            color: ErgenColors.inkSecondary,
                          ),
                          children: [
                            const TextSpan(
                              text: '感谢您信任并使用折耳根！我们将通过',
                            ),
                            _link('《用户协议》', 'assets/用户协议.html', '用户协议'),
                            const TextSpan(text: '和'),
                            _link('《隐私政策》', 'assets/隐私政策.html', '隐私政策'),
                            const TextSpan(
                              text:
                                  '帮助您了解我们收集、使用、存储和共享个人信息的情况，特别是我们所采集的个人信息类型与用途的对应关系。此外，您还能了解到您所享有的相关权利及实现途径。如您同意，请点击下方按钮开始接受我们的服务。',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: ErgenBottomBar(
            child: Row(
              children: [
                Expanded(
                  child: ErgenButton(
                    label: '不同意',
                    variant: ErgenButtonVariant.secondary,
                    expand: true,
                    onPressed: SystemNavigator.pop,
                  ),
                ),
                const SizedBox(width: ErgenSpacing.sm),
                Expanded(
                  child: ErgenButton(
                    label: '同意',
                    expand: true,
                    onPressed: () async {
                      Hive.box(HiveNames.settings).put(
                        'userHasSignedTheRelevantAgreement',
                        true,
                      );
                      Get.off(MainPage());
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  TextSpan _link(String text, String assetPath, String title) {
    return TextSpan(
      text: text,
      style: ErgenType.bodySmall.copyWith(
        color: ErgenColors.brandInk,
        fontWeight: FontWeight.w500,
      ),
      recognizer: TapGestureRecognizer()
        ..onTap = () async {
          Get.to(
            WebViewPage(),
            arguments: {
              'uri': Uri.dataFromString(
                await rootBundle.loadString(assetPath),
                mimeType: 'text/html',
                encoding: Encoding.getByName('utf-8'),
              ),
              'title': title,
            },
          );
        },
    );
  }
}
