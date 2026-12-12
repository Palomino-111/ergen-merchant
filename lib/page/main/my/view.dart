import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/getx/controller/merchant_controller.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_list_row.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'package:zheergen_merchant_end/page/merchant/view.dart';

import '../../../common/getx/controller/account_controller.dart';
import '../../about_zheergen/view.dart';
import '../../account_information/view.dart';
import '../../dish_publish/view.dart';
import '../../login_with_sms_verification_code/view.dart';
import '../../recipe/list/view.dart';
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
              const ErgenSectionTitle('店铺'),
              Obx(
                () => AccountController.to.session.value?.isExpired == false
                    ? buildMerchantCard()
                    : buildLoginCard(),
              ),
              // 账号：手机号 + 账号信息
              Obx(
                () => AccountController.to.session.value?.isExpired == false
                    ? buildAccountCard()
                    : const SizedBox.shrink(),
              ),
              const ErgenSectionTitle('其它'),
              buildOthersCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildMerchantCard() {
    return Obx(
      () => ErgenListCard(
        rows: [
          ErgenListRow(
            icon: 'storefront',
            label: '店铺信息',
            value: MerchantController.to.merchant.value?.name,
            onTap: () => Get.to(MerchantPage()),
          ),
          ErgenListRow(
            icon: 'restaurant_menu',
            label: '菜品上架',
            onTap: () => Get.to(DishPublishPage()),
          ),
          ErgenListRow(
            icon: 'menu_book',
            label: '食谱',
            onTap: () => Get.to(RecipeListPage()),
          ),
        ],
      ),
    );
  }

  Widget buildAccountCard() {
    return Obx(
      () => ErgenListCard(
        rows: [
          ErgenListRow(
            icon: 'badge',
            label: '账号信息',
            value: AccountController.to.user.value?.phone,
            onTap: () => Get.to(AccountInformationPage()),
          ),
        ],
      ),
    );
  }

  Widget buildLoginCard() {
    return ErgenListCard(
      rows: [
        ErgenListRow(
          icon: 'login',
          label: '立即登录',
          onTap: () => Get.to(LoginWithSMSVerificationCodePage()),
        ),
      ],
    );
  }

  Widget buildOthersCard() {
    return ErgenListCard(
      rows: [
        ErgenListRow(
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
        ErgenListRow(
          icon: 'info',
          label: '关于我们',
          onTap: () => Get.to(AboutZheergenPage()),
        ),
      ],
    );
  }
}
