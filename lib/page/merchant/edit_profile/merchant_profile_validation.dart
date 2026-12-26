/// 店铺名称、联系电话的校验规则。
///
/// 与 documents/supabase/merchant_profile_update.sql 里的规则保持一致：
/// 客户端先拦一遍是为了即时反馈，最终以数据库函数的校验为准。
class MerchantProfileValidation {
  MerchantProfileValidation._();

  static const int nameMaxLength = 30;

  static final RegExp _nameForbidden = RegExp(r'[\x00-\x1F\x7F-\x9F]');
  static final RegExp _phoneSeparators = RegExp(r'[\s-]');

  static final RegExp _mobile = RegExp(r'^([+]?86)?1[3-9][0-9]{9}$');
  static final RegExp _landline = RegExp(r'^0[0-9]{9,11}$');
  static final RegExp _serviceNumber = RegExp(r'^[48]00[0-9]{7}$');

  /// 去掉首尾空白。长度按 code point 数，和数据库的 char_length 对齐。
  static String normalizeName(String input) => input.trim();

  /// 返回 null 表示店名合法，否则返回给用户看的提示。
  static String? validateName(String input) {
    final name = normalizeName(input);
    if (name.isEmpty) return '店铺名称不能为空';
    if (_nameForbidden.hasMatch(name)) return '店铺名称不能包含控制字符';
    if (name.runes.length > nameMaxLength) {
      return '店铺名称最多 $nameMaxLength 个字';
    }
    return null;
  }

  /// 去掉空白和连字符后的联系电话，也是最终落库的值。
  static String normalizePhone(String input) =>
      input.trim().replaceAll(_phoneSeparators, '');

  /// 返回 null 表示号码合法，否则返回给用户看的提示。
  ///
  /// 支持手机号（可带 +86 / 86）、带区号的座机、400 / 800 号码。
  static String? validatePhone(String input) {
    final phone = normalizePhone(input);
    if (phone.isEmpty) return '联系电话不能为空';
    if (_mobile.hasMatch(phone) ||
        _landline.hasMatch(phone) ||
        _serviceNumber.hasMatch(phone)) {
      return null;
    }
    return '联系电话格式不正确';
  }

  /// 联系电话是否与当前已保存的号码等价。
  ///
  /// 排版不同（多一个横线、空格）不算改动，也不重新校验；
  /// 老数据里可能有不合规的号码，只改店名时不该被老号码挡住。
  static bool isPhoneUnchanged(String input, String current) =>
      normalizePhone(input) == normalizePhone(current);
}
