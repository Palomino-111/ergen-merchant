import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/getx/controller/merchant_controller.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_size.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/container_card.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_list_row.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/material_symbol.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'package:zheergen_merchant_end/page/merchant/edit_address/view.dart';
import 'package:zheergen_merchant_end/page/merchant/edit_profile/view.dart';
import 'package:zheergen_merchant_end/page/merchant/transaction/view.dart';
import 'package:zheergen_merchant_end/page/merchant/withdrawal_account/view.dart';
import 'logic.dart';

/// 店铺：商家查看自己是谁、钱在哪。
///
/// ERGEN 化之后从「一列 32px 大的 CupertinoButton」变成三段详情：
/// 店铺信息 / 资金管理（可点的两个入口）/ 资金信息（三个数字）。
/// 店铺名称、联系电话、店铺地址可点进编辑页；店铺 ID 仍只读，不带箭头。
class MerchantPage extends StatelessWidget {
  MerchantPage({Key? key}) : super(key: key);

  final logic = Get.put(MerchantLogic());
  final state = Get.find<MerchantLogic>().state;
  final merchant = MerchantController.to.merchant;
  final funds = MerchantController.to.funds;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MerchantLogic>(
      assignId: true,
      builder: (logic) {
        return PageScaffold(
          backgroundColor: ErgenColors.canvas,
          extendBody: false,
          extendBodyBehindAppBar: false,
          appBar: const AppBarScaffold(titleString: '店铺'),
          body: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: ErgenSpacing.xxl),
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ErgenSectionTitle('店铺信息'),
                // 保存后会更新 MerchantController.merchant，这里用 Obx 让卡片
                // 跟着刷新（外层 GetBuilder 只在 MerchantLogic 更新时重建）。
                Obx(
                  () => ErgenListCard(
                    margin: const EdgeInsets.fromLTRB(
                      ErgenSpacing.page,
                      ErgenSpacing.sm,
                      ErgenSpacing.page,
                      0,
                    ),
                    rows: [
                      ErgenListRow(
                        icon: 'storefront',
                        label: '店铺名称',
                        value: _orDash(merchant.value?.name),
                        onTap: () => Get.to(const EditMerchantProfilePage()),
                      ),
                      ErgenListRow(
                        icon: 'tag',
                        label: '店铺 ID',
                        value: _orDash(merchant.value?.id),
                        showChevron: false,
                      ),
                      ErgenListRow(
                        icon: 'call',
                        label: '联系电话',
                        value: _orDash(merchant.value?.phone),
                        onTap: () => Get.to(const EditMerchantProfilePage()),
                      ),
                      _buildAddress(),
                    ],
                  ),
                ),
                const ErgenSectionTitle('资金管理'),
                ErgenListCard(
                  margin: const EdgeInsets.fromLTRB(
                    ErgenSpacing.page,
                    ErgenSpacing.sm,
                    ErgenSpacing.page,
                    0,
                  ),
                  rows: [
                    ErgenListRow(
                      icon: 'account_balance_wallet',
                      label: '提现账号',
                      onTap: () => Get.to(WithdrawalAccountPage()),
                    ),
                    ErgenListRow(
                      icon: 'receipt_long',
                      label: '账户流水',
                      onTap: () => Get.to(TransactionPage()),
                    ),
                  ],
                ),
                const ErgenSectionTitle('资金信息'),
                _buildFunds(),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 地址是唯一需要换行的字段，用「标签 + 多行值」块，而不是硬塞进 52 的行里。
  /// 多行块本身不可点击，这里自己包一层 Material/InkWell 提供点击与水波纹。
  Widget _buildAddress() {
    final province = merchant.value?.province ?? '';
    final city = merchant.value?.city ?? '';
    final district = merchant.value?.district ?? '';
    final detail = merchant.value?.detailedAddress ?? '';
    final address = '$province$city$district$detail';

    final longitude = merchant.value?.longitude;
    final latitude = merchant.value?.latitude;
    final coordinate = (longitude == null || latitude == null)
        ? ''
        : '经纬度 $longitude，$latitude';

    return Material(
      color: ErgenColors.surfacePrimary,
      child: InkWell(
        onTap: () => Get.to(const EditMerchantAddressPage()),
        splashColor: ErgenColors.surfaceMuted,
        highlightColor: ErgenColors.surfaceMuted,
        child: ErgenInfoBlock(
          label: '店铺地址',
          value: address.isEmpty
              ? (coordinate.isEmpty ? '未填写' : coordinate)
              : (coordinate.isEmpty ? address : '$address\n$coordinate'),
          trailing: const MaterialSymbol(
            'chevron_right',
            size: ErgenSize.iconXs,
            color: ErgenColors.inkFaint,
          ),
        ),
      ),
    );
  }

  /// 三个数字并排：可提现 / 冻结 / 待结算。
  ///
  /// 用 `numberSmall`（18/24 600，等宽数字）而不是大号金额字 —— 商家关心的是
  /// 三个数能一眼横向比较，不是单个数有多大。
  Widget _buildFunds() {
    return Obx(
      () => ContainerCard(
        margin: const EdgeInsets.fromLTRB(
          ErgenSpacing.page,
          ErgenSpacing.sm,
          ErgenSpacing.page,
          0,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: ErgenSpacing.md,
          vertical: ErgenSpacing.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _FundStat(
                label: '可提现',
                value: _orDash(funds.value?.availableFunds),
                emphasized: true,
              ),
            ),
            Expanded(
              child: _FundStat(
                label: '冻结',
                value: _orDash(funds.value?.frozenFunds),
              ),
            ),
            Expanded(
              child: _FundStat(label: '待结算', value: _orDash(funds.value?.pendingFunds)),
            ),
          ],
        ),
      ),
    );
  }

  static String _orDash(Object? value) {
    final text = value?.toString() ?? '';
    return text.isEmpty ? '—' : text;
  }
}

class _FundStat extends StatelessWidget {
  const _FundStat({required this.label, required this.value, this.emphasized = false});

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: ErgenType.caption.copyWith(color: ErgenColors.inkSecondary),
        ),
        const SizedBox(height: ErgenSpacing.xxs),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ErgenType.numberSmall.copyWith(
            color: emphasized ? ErgenColors.ink : ErgenColors.inkSecondary,
          ),
        ),
      ],
    );
  }
}
