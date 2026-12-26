import 'package:flutter/foundation.dart';
import 'package:xbr_gaode_navi_amap/xbr_gaode_navi_amap.dart';
import 'package:zheergen_merchant_end/common/env.dart';

/// 高德 SDK 的初始化入口（仅 Android）。
///
/// Key 来自本地不提交的 `dart_defines.local.json`，通过
/// `--dart-define-from-file=dart_defines.local.json` 注入到 [Env.amapAndroidKey]。
/// 没有配置 Key 时不调用原生 SDK，由页面提示先完成本地配置。
class AmapSdk {
  AmapSdk._();

  static bool _initialized = false;

  static bool get isConfigured => Env.amapAndroidKey.trim().isNotEmpty;

  /// 返回 true 表示可以继续使用高德地图/搜索/定位能力。
  static bool ensureInitialized() {
    if (_initialized) return true;
    if (!isConfigured) return false;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;

    final androidKey = Env.amapAndroidKey.trim();
    XbrGaodeNaviAmap.initKey(androidKey: androidKey, iosKey: null);
    // 商家端目前沿用既有的登录协议门槛；能进入这里的账号已同意相关协议。
    XbrGaodeNaviAmap.updatePrivacy(
      hasContains: true,
      hasShow: true,
      hasAgree: true,
    );
    _initialized = true;
    return true;
  }
}
