import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'logic.dart';

/// 通用内嵌网页：协议、意见反馈表单、官网都走这里。
class WebViewPage extends StatelessWidget {
  WebViewPage({Key? key}) : super(key: key);

  final logic = Get.put(WebViewLogic());
  final state = Get.find<WebViewLogic>().state;

  @override
  Widget build(BuildContext context) {
    final String title = Get.arguments['title'];
    final Uri uri = Get.arguments['uri'];
    logic.initWebEngin(context);
    state.webViewController?..loadRequest(uri);
    return GetBuilder<WebViewLogic>(
      assignId: true,
      builder: (logic) {
        return PageScaffold(
          backgroundColor: ErgenColors.canvas,
          extendBody: false,
          extendBodyBehindAppBar: false,
          appBar: AppBarScaffold(titleString: title),
          body: WebViewWidget(controller: state.webViewController!),
        );
      },
    );
  }
}
