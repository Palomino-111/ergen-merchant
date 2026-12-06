import 'package:flutter/services.dart' show PlatformException;
import 'package:url_launcher/url_launcher.dart';

double? parseDouble(dynamic value) {
  if (value is! num) return null;
  return value.toDouble();
}

int? parseInt(dynamic value) {
  if (value is! int) return null;
  return value;
}

bool isValidPhoneNumber(String phoneNumber) {
  // 暂时先只考虑中国的手机号规则，后续再支持其它国家/地区的
  return new RegExp(r'^1[3-9]\d{9}$').hasMatch(phoneNumber);
}

bool isValidSmsVerificationCode(String smsVerificationCode) {
  return new RegExp(r'^(?:\d{4}|\d{6})$').hasMatch(smsVerificationCode);
}

// 密码长度限制8-32个字符，至少包含一个字母和数字，可以包含各种特殊字符(包括空格)
// SQL注入等安全问题由数据库侧统一处理
bool isValidPassword(String password) {
  return new RegExp(r'^(?=.*[A-Za-z])(?=.*\d)[\S ]{8,32}$').hasMatch(password);
}

/// 调起系统拨号盘。
///
/// 不要先用 `canLaunchUrl` 判断：targetSdk 35（Android 11+）的包可见性会让它在
/// 清单没声明 tel 查询时恒为 false（见 android/app/src/main/AndroidManifest.xml），
/// 而真正的 startActivity 不受可见性限制。这里直接尝试拉起，失败返回 false。
Future<bool> makePhoneCall(String phoneNumber) async {
  final String number = phoneNumber.trim();
  if (number.isEmpty) {
    return false;
  }
  try {
    return await launchUrl(Uri(scheme: 'tel', path: number));
  } on PlatformException {
    return false;
  }
}
