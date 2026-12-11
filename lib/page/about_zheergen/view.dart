import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/env.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_size.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/utility/common.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/container_card.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_list_row.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/material_symbol.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/toast/toast_utils.dart' as ergen_toast;
import 'package:zheergen_merchant_end/page/web_view/view.dart';
import 'logic.dart';
import 'state.dart';

/// 关于折耳根：品牌区 + 联系方式 + 官网 + 协议入口。
class AboutZheergenPage extends StatelessWidget {
  AboutZheergenPage({Key? key}) : super(key: key);

  final logic = Get.put(AboutZheergenLogic());
  final state = Get.find<AboutZheergenLogic>().state;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<AboutZheergenLogic>(
      assignId: true,
      builder: (logic) {
        return PageScaffold(
          backgroundColor: ErgenColors.canvas,
          extendBody: false,
          extendBodyBehindAppBar: false,
          appBar: const AppBarScaffold(titleString: '关于折耳根'),
          body: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: ErgenSpacing.xxl),
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildBrand(context),
                const ErgenSectionTitle('联系我们'),
                ErgenListCard(
                  rows: [
                    _buildCopyRow(
                      icon: 'support_agent',
                      label: '客服 QQ',
                      value: AboutZheergenState.customerServiceQQ,
                    ),
                    _buildCopyRow(
                      icon: 'groups',
                      label: '官方 QQ 群',
                      value: AboutZheergenState.customerServiceQQGroup,
                    ),
                    _buildCopyRow(
                      icon: 'chat',
                      label: '客服微信',
                      value: AboutZheergenState.customerServiceWechat,
                    ),
                    ErgenListRow(
                      icon: 'call',
                      label: '客服电话',
                      value: AboutZheergenState.customerServiceTelephoneNumbers,
                      onTap: () => _callCustomerService(context),
                    ),
                  ],
                ),
                const ErgenSectionTitle('官方网站'),
                ErgenListCard(
                  rows: [
                    ErgenListRow(
                      icon: 'language',
                      label: 'www.zheergen.com',
                      onTap: () async {
                        await Get.to(
                          WebViewPage(),
                          arguments: {
                            'uri': Uri.parse('http://www.flomozzr.com/dist'),
                            'title': 'www.zheergen.com',
                          },
                        );
                      },
                    ),
                  ],
                ),
                const ErgenSectionTitle('其它'),
                ErgenListCard(
                  rows: [
                    ErgenListRow(
                      icon: 'description',
                      label: '隐私政策',
                      onTap: () => _openPolicy('assets/隐私政策.html', '隐私政策'),
                    ),
                    ErgenListRow(
                      icon: 'verified_user',
                      label: '用户协议',
                      onTap: () => _openPolicy('assets/用户协议.html', '用户协议'),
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

  Widget _buildBrand(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ErgenSpacing.page,
        ErgenSpacing.xl,
        ErgenSpacing.page,
        0,
      ),
      child: Column(
        children: [
          ContainerCard(
            width: ErgenSize.imageLg,
            height: ErgenSize.imageLg,
            padding: EdgeInsets.zero,
            color: ErgenColors.brandSoft,
            child: Center(
              child: Text(
                '折耳根',
                style: ErgenType.headlineSm.copyWith(color: ErgenColors.brandInk),
              ),
            ),
          ),
          const SizedBox(height: ErgenSpacing.sm),
          Obx(
            () => Text(
              '当前版本 ${state.packageInfo.value?.version ?? '—'}',
              style: ErgenType.caption.copyWith(color: ErgenColors.inkTertiary),
            ),
          ),
          const SizedBox(height: ErgenSpacing.xs),
          // 环境标识：测试同学拿到包先看这行，自证连的是测试库还是正式库。
          // 正式用中性灰，测试用警示色 —— 颜色比文字更快被看到。
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: Env.isProd
                  ? ErgenColors.surfaceMuted
                  : ErgenColors.warningSoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '当前环境：${Env.envLabel} · ${Env.envEndpoint}',
              style: ErgenType.caption.copyWith(
                color: Env.isProd
                    ? ErgenColors.inkSecondary
                    : ErgenColors.warning,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCopyRow({
    required String icon,
    required String label,
    required String value,
  }) {
    return ErgenListRow(
      icon: icon,
      label: label,
      value: value,
      showChevron: false,
      trailing: const MaterialSymbol(
        'content_copy',
        size: ErgenSize.iconXs,
        color: ErgenColors.inkFaint,
      ),
      onTap: () {
        Clipboard.setData(ClipboardData(text: value));
        ergen_toast.showTextToast('已复制$label');
      },
    );
  }

  Future<void> _openPolicy(String assetPath, String title) async {
    await Get.to(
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
  }

  Future<void> _callCustomerService(BuildContext context) async {
    final String phone = AboutZheergenState.customerServiceTelephoneNumbers;
    // 不要用 canLaunchUrl 前置判断：Android 11+ 包可见性下它可能误报 false，
    // 真正拉起拨号盘的是 launchUrl（startActivity 不受可见性限制）。
    if (!await makePhoneCall(phone)) {
      ergen_toast.showTextToast('无法打开拨号，请手动拨打 $phone');
    }
  }
}
