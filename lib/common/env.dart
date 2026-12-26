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

  // ── 正式环境：9000（新建实例）──────────────────────────────────────────
  static const String _prodUrl = 'http://43.142.126.223:9000/';

  /// 9000 这套是老版本 Supabase，**只认老格式 anon key（eyJ 开头的 JWT）**，
  /// 不认新格式 `sb_publishable_...`（拿新 key 打过去是 401）。
  static const String _prodKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoiYW5vbiIsImlzcyI6InN1cGFiYXNlIiwiaWF0IjoxNzk2Nzg4MDkwLCJleHAiOjE5NTQ0NjgwOTB9.rf9pqECB2GTucL5wGvMpGPkVjniEeoOH3XffXoRON10';

  // ── 测试环境：8000（原有实例）──────────────────────────────────────────
  static const String _testUrl = 'http://43.142.126.223:8000/';
  static const String _testKey = 'sb_publishable_jC8wWSAXnlNVIJrbYTgO_2_aZH_mQzB';

  /// Supabase 项目 URL（PostgREST 接口基址）
  static String get supabaseUrl => isProd ? _prodUrl : _testUrl;

  /// Supabase key（新格式 publishable key）
  ///
  /// 字段名沿用 `supabaseAnonKey` 是历史原因，值已经是 `sb_publishable_...`。
  static String get supabaseAnonKey => isProd ? _prodKey : _testKey;

  /// 「关于」页展示用的环境名。
  static String get envLabel => isProd ? '正式' : '测试';

  /// 「关于」页展示用的实例地址（`host:port`，默认端口不显示）。
  ///
  /// 测试同学拿到包靠这一行自证连的是哪套库 —— 8000 和 9000 在同一台机器上，
  /// 光看"测试/正式"两个字不够，端口才是硬证据。
  static String get envEndpoint {
    final Uri uri = Uri.parse(supabaseUrl);
    final int port = uri.port;
    final String suffix = (port == 80 || port == 443) ? '' : ':$port';
    return '${uri.host}$suffix';
  }

  /// 启动时调用：配置有问题立刻抛错，不要等到请求超时才发现连错了库。
  ///
  /// 用 throw 而不是 assert —— assert 在 release 包里会被裁掉，等于没检查。
  static void validate() {
    if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
      throw StateError(
        '环境配置缺失（ENV=$env）：检查 lib/common/env.dart 里 _${isProd ? 'prod' : 'test'}Url / _${isProd ? 'prod' : 'test'}Key。\n'
        '当前指向：$supabaseUrl',
      );
    }
    if (_testUrl == _prodUrl) {
      throw StateError('测试环境与生产环境配成了同一个地址：$_testUrl');
    }

    // 地址与 key 必须成对。8000 只认 `sb_publishable_...`，9000（老版本 Supabase）
    // 只认 `eyJ` 开头的 JWT；配反了的报错是 401 或登录失败，出现得晚又难猜，
    // 所以这里启动就拦。这也等于拦住了「两套地址对调回来」这类手误。
    final String expectedPrefix = isProd ? 'eyJ' : 'sb_publishable_';
    if (!supabaseAnonKey.startsWith(expectedPrefix)) {
      throw StateError(
        'ENV=$env 应配 ${isProd ? '9000 的 eyJ 格式 anon key' : '8000 的 sb_publishable_ key'}，'
        '实际以「${supabaseAnonKey.length <= 12 ? supabaseAnonKey : '${supabaseAnonKey.substring(0, 12)}…'}」开头。\n'
        '当前指向：$supabaseUrl',
      );
    }
  }

  /// 调试用的 HTTP 代理（`host:port`，留空表示直连）
  ///
  /// dart:io 默认不走系统代理，网络被墙时只能靠这个把请求导出去。
  /// 属于**个人调试参数**，不要写进任何环境配置。
  static const String httpProxy = String.fromEnvironment('HTTP_PROXY');

  /// 高德 Android Key：只放在本地不提交的 `dart_defines.local.json` 里，
  /// 通过 `--dart-define-from-file=dart_defines.local.json` 注入；不在代码里写死。
  static const String amapAndroidKey =
      String.fromEnvironment('AMAP_ANDROID_KEY');

  /// 调试用兜底店铺 id：未登录时也能把「生产计划」等页面跑起来
  static const String _debugMerchantId =
      String.fromEnvironment('DEBUG_MERCHANT_ID');

  static const String? debugMerchantId =
      kReleaseMode || _debugMerchantId == '' ? null : _debugMerchantId;
}
