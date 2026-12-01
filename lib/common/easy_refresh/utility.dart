import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/widgets.dart';

import 'ergen_refresh.dart';

/// 全局默认刷新样式：ERGEN 下拉头 / 上拉尾。
///
/// 保留 `BuildContext` 参数是为了不动 `main.dart` 的调用点；`ClassicHeader`
/// 不依赖 context，取色走 design token。
void initEasyRefresh(BuildContext context) {
  EasyRefresh.defaultHeaderBuilder = ErgenRefresh.header;
  EasyRefresh.defaultFooterBuilder = ErgenRefresh.footer;
}
