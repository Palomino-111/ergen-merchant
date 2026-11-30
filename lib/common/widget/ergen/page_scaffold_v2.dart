import 'package:flutter/material.dart';
import 'package:zheergen_merchant_end/common/my_app_scroll_behavior.dart';

class PageScaffold extends Scaffold {
  PageScaffold({
    super.key,
    super.appBar,
    required Widget body,
    // null：未显式传入时沿用 Scaffold 默认背景；显式传入则生效。
    super.backgroundColor,
    super.bottomNavigationBar,
    super.floatingActionButton,
    super.floatingActionButtonLocation,
    super.extendBody = true,
    super.extendBodyBehindAppBar = true,

    /// 键盘弹起时是否自动缩小 body。聊天页等有底部输入框的页面应设为 false，
    /// 交由子组件自身的 [SafeArea] 处理键盘偏移，避免 Column RenderFlex 溢出。
    super.resizeToAvoidBottomInset,
  }) : super(
          body: ScrollConfiguration(
            behavior: MyAppScrollBehavior(),
            child: body,
          ),
        );
}
