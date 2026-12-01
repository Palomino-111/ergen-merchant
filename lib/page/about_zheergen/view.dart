import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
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

  void _callCustomerService(BuildContext context) {
    canLaunchUrl(
      Uri(
        scheme: 'tel',
        path: AboutZheergenState.customerServiceTelephoneNumbers,
      ),
    ).then((bool hasCallSupport) {
      if (!hasCallSupport) {
        ergen_toast.showTextToast('发生异常，请手动拨打');
        return;
      }
      makePhoneCall(AboutZheergenState.customerServiceTelephoneNumbers);
    });
  }
}
