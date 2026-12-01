import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_size.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/material_symbol.dart';
import 'package:zheergen_merchant_end/page/web_view/view.dart';

/// 登录页底部的「同意协议」一行：勾选框 + 协议文案（协议名可点，走 WebView）。
///
/// 原来是一个 60 高的半透明磨砂块里塞 `Checkbox`：缩放到 1.3 倍还会顶破容器，
/// 勾选色跟随主题、在浅色底上几乎看不见。改成 20 的方框图标（`check_box`
/// 青柠实心 / `check_box_outline_blank` 灰线框），整行 24 高，点击整行切换。
class ErgenAgreementRow extends StatelessWidget {
  const ErgenAgreementRow({super.key, required this.agreed});

  /// 是否已同意，双向绑定。
  final RxBool agreed;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => agreed.value = !agreed.value,
            child: SizedBox(
              width: ErgenSize.iconMd,
              height: ErgenSize.iconMd,
              child: Center(
                child: MaterialSymbol(
                  agreed.value ? 'check_box' : 'check_box_outline_blank',
                  size: 20,
                  color: agreed.value ? ErgenColors.brandLime : ErgenColors.inkFaint,
                ),
              ),
            ),
          ),
          const SizedBox(width: ErgenSpacing.xs),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: ErgenType.bodySmall.copyWith(color: ErgenColors.inkSecondary),
                children: [
                  const TextSpan(text: '我已阅读并同意'),
                  _link('《用户协议》', 'assets/用户协议.html', '用户协议'),
                  const TextSpan(text: '和'),
                  _link('《隐私政策》', 'assets/隐私政策.html', '隐私政策'),
                ],
              ),
            ),
          ),
        ],
      ),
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
