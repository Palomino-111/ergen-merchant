/// 「取消配送」的原因（`cancel-delivery-order` 的 `reason` 字段）。
///
/// 服务端只认这些 key，内部再映射成快递100 的 1~8 强枚举；key 缺失、空串或
/// 不在列表里会直接返回 400 并附带 `allowed` 列表。所以 [key] 必须与服务端
/// 逐字一致，不要为了文案好看去改 key。
///
/// 文案与适用场景照抄接口文档（`e084934b3f7d-cancel-delivery-order.md`）：
/// 商家端和用户端共用同一套原因，快递100 的对账/申诉也按这套口径走，
/// 自行润色会让客服对不上账。
enum DeliveryCancelReason {
  noLongerNeeded(
    'no_longer_needed',
    '不需要寄件了',
    '顾客临时改变计划 / 商家自送',
  ),
  wrongOrderInfo(
    'wrong_order_info',
    '填错订单信息',
    '地址、电话、姓名等填错',
  ),
  courierRequested(
    'courier_requested',
    '配送员要求取消',
    '骑手爆胎 / 车辆故障 / 无法履约',
  ),
  goodsUnavailable(
    'goods_unavailable',
    '暂时无法提供待配送物品',
    '餐品售罄 / 材料不足',
  ),
  duplicate(
    'duplicate',
    '重复下单，取消此单',
    '误操作重复下发配送',
  ),
  courierNoShow(
    'courier_no_show',
    '配送员没来取货',
    '骑手长时间未来店取货',
  ),
  noCourier(
    'no_courier',
    '没有配送员接单',
    '高峰期超时无骑手接单',
  ),
  other(
    'other',
    '其他',
    '其它特殊原因',
  );

  /// 传给服务端的语义化 key（不可自行改写）。
  final String key;

  /// 弹窗里展示的原因文案。
  final String label;

  /// 补充说明（帮助商家判断该选哪一条）。
  final String hint;

  const DeliveryCancelReason(this.key, this.label, this.hint);
}
