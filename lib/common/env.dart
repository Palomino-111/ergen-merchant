import 'package:flutter/foundation.dart';

/// 环境配置
///
/// 环境由**编译参数** `ENV` 决定，打包那一刻就写死在包里，运行时改不了：
/// ```bash
/// fvm flutter run                                    # 默认 test
/// fvm flutter run --dart-define=ENV=prod             # 本地临时连生产
/// fvm flutter build apk --release --dart-define=ENV=prod
/// ```
///
/// 为什么默认是 test：忘了传参数时，宁可连测试库，也不要连生产库。
/// CI 的自动发版命令里显式写了 `--dart-define=ENV=prod`，不依赖仓库里任何默认值。
class Env {
  Env._();

  /// 当前环境：`test` / `prod`（以后要加预发、灰度，直接多传一个值即可）
  static const String env = String.fromEnvironment('ENV', defaultValue: 'test');

  static bool get isProd => env == 'prod';

  // ── 正式环境：自部署服务器 ──────────────────────────────────────────────
  static const String _prodUrl = 'http://43.142.126.223:8000/';
  static const String _prodKey = 'sb_publishable_jC8wWSAXnlNVIJrbYTgO_2_aZH_mQzB';

  // ── 测试环境：等后端给出地址后替换下面两行 ──────────────────────────────
  static const String _testUrl = 'https://test-placeholder.example.com/';
  static const String _testKey = 'sb_publishable_test_placeholder';

  /// Supabase 项目 URL（PostgREST 接口基址）
  static String get supabaseUrl => isProd ? _prodUrl : _testUrl;

  /// Supabase key（新格式 publishable key）
  ///
  /// 字段名沿用 `supabaseAnonKey` 是历史原因，值已经是 `sb_publishable_...`。
  static String get supabaseAnonKey => isProd ? _prodKey : _testKey;

  /// 启动时调用：配置有问题立刻抛错，不要等到请求超时才发现连错了库。
  ///
  /// 用 throw 而不是 assert —— assert 在 release 包里会被裁掉，等于没检查。
  static void validate() {
    if (!isProd && _testUrl.contains('placeholder')) {
      throw StateError(
        '测试环境尚未配置：把后端提供的测试地址/Key 填进 lib/common/env.dart 的 _testUrl、_testKey。\n'
        '本地临时连生产：--dart-define=ENV=prod',
      );
    }
    if (isProd && (_prodUrl.contains('test') || _prodUrl.contains('placeholder'))) {
      throw StateError('生产包连到了测试地址：$_prodUrl');
    }
  }

  /// 调试用的 HTTP 代理（`host:port`，留空表示直连）
  ///
  /// dart:io 默认不走系统代理，网络被墙时只能靠这个把请求导出去。
  /// 属于**个人调试参数**，不要写进任何环境配置。
  static const String httpProxy = String.fromEnvironment('HTTP_PROXY');

  /// 调试用兜底店铺 id：未登录时也能把「生产计划」等页面跑起来
  static const String _debugMerchantId =
      String.fromEnvironment('DEBUG_MERCHANT_ID');

  static const String? debugMerchantId =
      kReleaseMode || _debugMerchantId == '' ? null : _debugMerchantId;
}
