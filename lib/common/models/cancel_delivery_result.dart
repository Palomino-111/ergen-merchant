/// 取消配送接口 `cancel-delivery-order` 的响应模型。
///
/// 服务端有两种「成功」形态，都返回 200：
/// - 首次取消：`status: cancelled`，可能带 `cancel_fee` / `cancel_fee_known`
/// - 幂等返回：`already_cancelled: true`，此时**没有**重复打快递100、
///   **没有**重复收取取消费用
class CancelDeliveryResult {
  /// 是否是幂等返回（该单此前已被取消，本次未重复调上游）
  final bool alreadyCancelled;

  /// 取消费用（元）。
  ///
  /// 为 null 不等于免费：可能是上游未回传明确数字（配合
  /// [cancelFeeKnown] 判断），也可能就是幂等返回。
  final double? cancelFee;

  /// 取消费用是否明确已知。
  ///
  /// 为 false 且 [cancelFee] 为 null 时**不代表免费**，展示时不能说「免费」。
  final bool cancelFeeKnown;

  /// 快递100 第三方订单号（问题对账用）
  final String? providerOrderId;

  /// 上游状态码（幂等时通常为 720 = 已取消）
  final int? providerStatus;

  /// 取消后的配送单状态，固定为 `cancelled`
  final String status;

  CancelDeliveryResult({
    required this.alreadyCancelled,
    this.cancelFee,
    this.cancelFeeKnown = false,
    this.providerOrderId,
    this.providerStatus,
    required this.status,
  });

  factory CancelDeliveryResult.fromJson(Map<String, dynamic> json) {
    final fee = json['cancel_fee'];
    final providerStatus = json['provider_status'];
    return CancelDeliveryResult(
      alreadyCancelled: json['already_cancelled'] == true,
      // 服务端在费用未知时明确返回 null，不要写成 0 造成「免费」的错觉
      cancelFee: fee is num ? fee.toDouble() : null,
      cancelFeeKnown: json['cancel_fee_known'] == true,
      providerOrderId: json['provider_order_id']?.toString(),
      providerStatus: providerStatus is num ? providerStatus.toInt() : null,
      status: json['status']?.toString() ?? 'cancelled',
    );
  }

  /// 是否**明确**产生了取消费用。
  ///
  /// 只有已知且大于 0 才算；「未知」不能当 0，也不能当免费。
  bool get hasFee => cancelFeeKnown && cancelFee != null && cancelFee! > 0;
}
