/// 商家店铺地址校验。
///
/// 业务规则与消费端新增/编辑收货地址一致：
/// - 省/市/区必填，且不能是纯空白；
/// - 详细地址必填，原样保存，不裁剪、不限制长度；
/// - 经纬度都必须有值且不能是 0（消费端用 0/0 表示“还没定位”）。
///
/// 额外仅做经纬度取值范围检查，防止明显损坏的坐标写进数据库。
/// 与 `documents/supabase/merchant_address_update.sql` 的校验保持一致。
class MerchantAddressValidation {
  MerchantAddressValidation._();

  /// 消费端的缺项提示原样复用。
  static const String incompleteMessage = '还没填写完整哦!';
  static const String invalidLocationMessage = '店铺位置无效，请重新选择';

  static bool isNonBlank(String? value) =>
      value != null && value.trim().isNotEmpty;

  static bool hasCompleteRegion({
    required String? province,
    required String? city,
    required String? district,
  }) {
    return isNonBlank(province) && isNonBlank(city) && isNonBlank(district);
  }

  /// 经纬度必须存在、有限、不为 0 且在合法范围内。
  static bool hasUsableCoordinates(double? longitude, double? latitude) {
    if (longitude == null || latitude == null) return false;
    if (!longitude.isFinite || !latitude.isFinite) return false;
    if (longitude == 0 || latitude == 0) return false;
    if (longitude < -180 || longitude > 180) return false;
    if (latitude < -90 || latitude > 90) return false;
    return true;
  }

  /// 返回 null 表示可以保存；否则返回可直接展示给用户的提示。
  static String? validate({
    required String? province,
    required String? city,
    required String? district,
    required String? detailedAddress,
    required double? longitude,
    required double? latitude,
  }) {
    if (!hasCompleteRegion(
          province: province,
          city: city,
          district: district,
        ) ||
        detailedAddress == null ||
        detailedAddress.isEmpty) {
      return incompleteMessage;
    }
    if (longitude == null || latitude == null) {
      return incompleteMessage;
    }
    if (longitude == 0 || latitude == 0) {
      return incompleteMessage;
    }
    if (!longitude.isFinite || !latitude.isFinite) {
      return invalidLocationMessage;
    }
    if (!hasUsableCoordinates(longitude, latitude)) {
      return invalidLocationMessage;
    }
    return null;
  }
}
