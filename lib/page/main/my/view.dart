import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/getx/controller/merchant_controller.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/container_card.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/material_symbol.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/section_title.dart';
import 'package:zheergen_merchant_end/page/merchant/view.dart';

import '../../../common/getx/controller/account_controller.dart';
import '../../about_zheergen/view.dart';
import '../../account_information/view.dart';
import '../../login_with_sms_verification_code/view.dart';
import '../../web_view/view.dart';
import 'logic.dart';

/// 「我的」：设置项清单。
///
/// 旧版是「32px 标题 + 一堆各自独立的大号半透明按钮」，每一项都像主 CTA，
/// 一屏下来没有层级。现在统一成 iOS 式分组卡片：一个分区一张白卡，
/// 行高 52、行间 1px 分隔线、右侧 chevron —— 主次一眼能分。
class MyPage extends StatelessWidget {
  MyPage({Key? key}) : super(key: key);

  final logic = Get.put(MyLogic());
  final state = Get.find<MyLogic>().state;

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      backgroundColor: ErgenColors.canvas,
      extendBody: false,
      extendBodyBehindAppBar: false,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: ErgenSpacing.xxl),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(
                  ErgenSpacing.page,
                  ErgenSpacing.xs,
                  ErgenSpacing.page,
                  ErgenSpacing.xs,
                ),
                child: Text('我的', style: ErgenType.h1),
              ),
              // 店铺：登录后是自己的店，没登录就只有「立即登录」一个入口
              _SectionLabel('店铺'),
              Obx(
                () => AccountController.to.session.value?.isExpired == false
                    ? buildMerchantCard(context)
                    : buildLoginCard(context),
              ),
              // 账号：手机号 + 账号信息
              Obx(
                () => AccountController.to.session.value?.isExpired == false
                    ? buildAccountCard(context)
                    : const SizedBox.shrink(),
              ),
              _SectionLabel('其它'),
              buildOthersCard(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildMerchantCard(BuildContext context) {
    return Obx(
      () => _SettingsCard(
        rows: [
          _SettingsRow(
            icon: 'storefront',
            label: '店铺信息',
            value: MerchantController.to.merchant.value?.name,
            onTap: () => Get.to(MerchantPage()),
          ),
        ],
      ),
    );
  }

  Widget buildAccountCard(BuildContext context) {
    return Obx(
      () => _SettingsCard(
        rows: [
          _SettingsRow(
            icon: 'badge',
            label: '账号信息',
            value: AccountController.to.user.value?.phone,
            onTap: () => Get.to(AccountInformationPage()),
          ),
        ],
      ),
    );
  }

  Widget buildLoginCard(BuildContext context) {
    return _SettingsCard(
      rows: [
        _SettingsRow(
          icon: 'login',
          label: '立即登录',
          onTap: () => Get.to(LoginWithSMSVerificationCodePage()),
        ),
      ],
    );
  }

  Widget buildOthersCard(BuildContext context) {
    return _SettingsCard(
      rows: [
        _SettingsRow(
          icon: 'feedback',
          label: '意见反馈',
          onTap: () => Get.to(
            WebViewPage(),
            arguments: {
              "uri": Uri.parse(
                "https://sfmvkco5qd.feishu.cn/share/base/form/shrcndpolbtT45ZUeNd8ZD1nEQW",
              ),
              "title": "意见反馈"
            },
          ),
        ),
        _SettingsRow(
          icon: 'info',
          label: '关于我们',
          onTap: () => Get.to(AboutZheergenPage()),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    // SectionTitle 自带 top: 16 的间距，左右留白要自己补
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: ErgenSpacing.page),
      child: SectionTitle(text),
    );
  }
}

/// 一张分区卡：白底 r20，行与行之间 1px 分隔线（缩进到文字起点）。
class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return ContainerCard(
      margin: const EdgeInsets.fromLTRB(
        ErgenSpacing.page,
        ErgenSpacing.sm,
        ErgenSpacing.page,
        0,
      ),
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                indent: 48,
                color: ErgenColors.borderSoft,
              ),
            rows[i],
          ],
        ],
      ),
    );
  }
}

/// 一行设置项：图标 + 文案 + 值 + chevron，高 52。
class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.value,
  });

  /// Material Symbols 连字名。
  final String icon;
  final String label;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String? trailingText =
        (value == null || value!.isEmpty) ? null : value;
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 52,
        child: Padding(
          padding: const EdgeInsets.only(
            left: ErgenSpacing.md,
            right: ErgenSpacing.sm,
          ),
          child: Row(
            children: [
              MaterialSymbol(icon, size: 20, color: ErgenColors.inkTertiary),
              const SizedBox(width: ErgenSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ErgenType.body,
                ),
              ),
              if (trailingText != null) ...[
                const SizedBox(width: ErgenSpacing.xs),
                Flexible(
                  child: Text(
                    trailingText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: ErgenType.bodySmall.copyWith(
                      color: ErgenColors.inkTertiary,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: ErgenSpacing.xxs),
              const MaterialSymbol(
                'chevron_right',
                size: 16,
                color: ErgenColors.inkFaint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
