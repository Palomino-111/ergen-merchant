import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/container_card.dart';

/// 「设为默认提现账号」开关卡。新增 / 编辑两个页面共用。
class DefaultAccountSwitch extends StatelessWidget {
  const DefaultAccountSwitch({super.key, required this.isDefault});

  final RxBool isDefault;

  @override
  Widget build(BuildContext context) {
    return ContainerCard(
      margin: const EdgeInsets.only(top: ErgenSpacing.md),
      padding: const EdgeInsets.all(ErgenSpacing.md),
      child: Obx(
        () => Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '设为默认提现账号',
                    style: ErgenType.body.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: ErgenSpacing.xxs),
                  Text(
                    '提现时会自动提现到默认提现账号中',
                    style: ErgenType.caption.copyWith(color: ErgenColors.inkTertiary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: ErgenSpacing.sm),
            Switch(
              value: isDefault.value,
              activeColor: ErgenColors.surfacePrimary,
              activeTrackColor: ErgenColors.brandLime,
              inactiveThumbColor: ErgenColors.surfacePrimary,
              inactiveTrackColor: ErgenColors.borderStrong,
              onChanged: (bool value) => isDefault.value = value,
            ),
          ],
        ),
      ),
    );
  }
}
