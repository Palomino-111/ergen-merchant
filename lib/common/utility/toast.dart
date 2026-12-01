/// 旧版 Toast 入口 —— 兼容壳，**不要再新增调用**。
///
/// ERGEN 换皮后，toast 的唯一实现在
/// `lib/common/widget/ergen/toast/toast_utils.dart`：颜色写死 token、挂全局
/// overlay、不需要 `BuildContext`，所以「弹完 toast 立刻跳页」「await 之后
/// context 已经 unmounted」这些场景都是安全的。
///
/// 这里保留 4 个旧签名的转发函数，只为让 logic 层那 80 处历史调用（7 个
/// `logic.dart`）不用在换皮 PR 里跟着改方法签名。`context` 参数被刻意忽略：
/// 新实现不需要它，传进来的 context 也不会被读取。
///
/// 后续单独的重构里应该做三件事，做完就能删掉本文件：
/// 1. 调用点改成 `showTextToast('文案')`（去掉首参）；
/// 2. `login(BuildContext)` / `addWithdrawalAccount(BuildContext)` 这类
///    「只为 toast 才要 context」的方法签名去掉该参数；
/// 3. 失败/成功提示顺手换成 `showSuccessToast` / `showErrorToast`，
///    旧入口只有一种「灰底文字」形态，看不出语义。
library;

import 'package:flutter/widgets.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/toast/toast_utils.dart'
    as ergen_toast;

/// 兼容旧调用：`showTextToast(context, '已保存')`。
void showTextToast(BuildContext context, String text) {
  ergen_toast.showTextToast(text);
}

/// 兼容旧调用。旧实现会逐字打出 [text]，新实现从内置文案池随机取一条
/// （打字机效果保留），所以 [text] 不再生效，其余参数只为签名兼容。
void showTextLoading(
  BuildContext context,
  String text, {
  bool clickClose = false,
  Duration speed = const Duration(milliseconds: 300),
  Duration pause = const Duration(milliseconds: 1000),
}) {
  ergen_toast.showPleaseWaitLoading(clickClose: clickClose);
}

/// 兼容旧调用：`showPleaseWaitLoading(context)`，必须配 [closeAllLoading]。
void showPleaseWaitLoading(BuildContext context, {bool clickClose = false}) {
  ergen_toast.showPleaseWaitLoading(clickClose: clickClose);
}

/// 关闭所有等待提示，可重复调用。
void closeAllLoading() {
  ergen_toast.closeAllLoading();
}
