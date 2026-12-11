# 环境隔离方案（用户端 + 商家端）

> 目标读者：参与本次改造的前端、后端。
> 一句话：**同一份代码，用构建参数决定连哪套后端；测试包只能连测试，正式包只能连正式，配错了当场报错。**

---

## 0. 本期实际落地：只做「编译参数」这一档

评审后决定先不做多 json 文件，**商家端已完成**：

| 改动 | 位置 |
|---|---|
| `ENV` 编译参数，默认 `test` | `lib/common/env.dart` |
| 启动校验 + 打印当前环境 | `lib/main.dart` |
| 校验 key 与实例配对（`eyJ` ↔ 9000、`sb_publishable_` ↔ 8000） | `Env.validate()` |
| 「关于折耳根」页显示 `当前环境：测试/正式 · host:port` | `lib/page/about_zheergen/view.dart` |
| CI 显式传 `--dart-define=ENV=prod` | `.github/workflows/weekly-release.yml` |
| 用户端同步（含正式包拒绝 `SUPABASE_URL` 覆盖） | `ergen-mobile-flutter` 的 `lib/core/config/env.dart` |

```bash
flutter run                                  # test（默认）
flutter run --dart-define=ENV=prod           # 本地临时连生产
flutter build apk --release --dart-define=ENV=prod
```

| 环境 | 地址 | 说明 |
|---|---|---|
| `test` | `http://43.142.126.223:8000/` | 原有实例，有可折腾的数据，供测试/内部试用 |
| `prod` | `http://43.142.126.223:9000/` | 新建的独立实例，**发版目标；当前仍是空库** |

> ⚠️ 两条地址的**正式/测试身份以本节为准**（2026-12-10 由业务方确认交换过一次：
> 8000 是测试、9000 是正式）。代码里 `_prodUrl` / `_testUrl` 已同步。
>
> ⚠️ 9000 现在就是正式库，但**里面还没有数据**。切正式之前必须让后端把商家、食谱、
> 商品等基础数据迁过去，否则正式版 App 打开就是空列表（商家端连「店铺」都没有，
> 一进生产计划页就报「商家未登录」）。
>
> 另外：9000 是老版本 Supabase，只认 eyJ 格式的 anon key；8000 认 `sb_publishable_`。
> 两把 key 不能混用，混用直接 401。

下面第 2、4 节是完整版（多环境文件、双包共存），**本期不做**，留作以后需要时再上。

---

## 1. 三套环境

| 环境 | 后端 | 谁在用 | 配置文件 | Android 包名 | 能不能发出去 |
|---|---|---|---|---|---|
| `local` | 本机 / 测试库 | 开发者自己 | `dart_defines.local.json`（不入库） | 默认包名 | 不能 |
| `test` | 测试库 | 测试同事、内部试用 | `dart_defines.test.json` | 默认包名 + `.test` | 只能发内部 |
| `prod` | 正式库 | 真实商家 / 用户 | `dart_defines.prod.json` | 默认包名 | 可以 |

三套环境的数据**完全不通**：不同数据库、不同 Storage bucket、不同 key。

---

## 2. 共用规范（两端必须一模一样）

### 2.1 配置文件

统一放在仓库根目录，统一用 `dart_defines.<env>.json`：

```
dart_defines.local.json    # 个人本地，gitignore
dart_defines.test.json     # 提交入库（里面只有公开 key）
dart_defines.prod.json     # 提交入库（同上）
dart_defines.local.example.json   # 模板，提交入库
```

> 用户端现在叫 `dev` / `release`，本期统一改名为 `local` / `prod`，并新增 `test`。

### 2.2 变量名

两端共用同一套名字，不允许各叫各的：

| 变量 | 说明 | 哪个端用 |
|---|---|---|
| `SUPABASE_URL` | 后端地址 | 两端 |
| `SUPABASE_ANON_KEY` | publishable key | 两端 |
| `ENV_NAME` | `local` / `test` / `prod`，用于显示和校验 | 两端 |
| `SENTRY_DSN` | 崩溃监控 | 用户端 |
| `WECHAT_APP_ID` / `ALIPAY_SANDBOX` / `AMAP_*` | 支付、地图 | 用户端 |
| `HTTP_PROXY` / `DEBUG_MERCHANT_ID` | **个人调试用** | 商家端 |

### 2.3 三条铁律

1. **环境参数一律来自配置文件，代码里不留生产默认值。**
2. **个人调试参数（代理、调试店铺 id）只准放 `local`，不准进 `test` / `prod`。**
3. **配置里只准放 publishable / anon 这类公开 key。`service_role`、keystore 密码、OSS AK 一律走 Secrets。**

---

## 3. 前端怎么设计（两端通用）

### 3.1 读配置只有一个入口

`Env` 类只负责读，不负责猜：

```dart
class Env {
  static const name        = String.fromEnvironment('ENV_NAME');
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const anonKey     = String.fromEnvironment('SUPABASE_ANON_KEY');

  static void validate() {
    if (name.isEmpty || supabaseUrl.isEmpty || anonKey.isEmpty) {
      throw StateError('缺少环境配置，请用 --dart-define-from-file=dart_defines.<env>.json 启动');
    }
  }
}
```

`main()` 第一行调用 `Env.validate()`。**没配置就启动不了，而不是悄悄连上某个库。**

### 3.2 包自己能证明连的是哪

- 启动日志打一行：`[ENV] test  https://xxx`
- 「设置 / 关于」页显示：`当前环境：测试`
- `test` 包改包名、应用名、图标角标，能和正式包同装在一台手机上

### 3.3 构建时的防串检查

打包前跑一条检查（脚本或 CI 步骤）：

| 检查 | 不通过就中止 |
|---|---|
| 打 `prod` 包时 URL 含 `test` / `staging` / IP | ✅ |
| 打 `test` 包时 URL 等于 prod 的 URL | ✅ |
| `ENV_NAME` 和文件名对不上（比如 prod 文件里写 `test`） | ✅ |
| 没传 `--dart-define-from-file` | ✅ |

---

## 4. 两端各自要改什么

### 商家端（本仓库）

| # | 改动 | 文件 |
|---|---|---|
| 1 | 新建三个 json + 一个 example | `dart_defines.*.json` |
| 2 | 删掉 `env.dart` 里的生产默认值，加 `ENV_NAME` 和 `validate()` | `lib/common/env.dart` |
| 3 | `main()` 启动时校验 | `lib/main.dart` |
| 4 | 加环境显示 | 设置 / 关于页 |
| 5 | `test` 包改 `applicationIdSuffix`、应用名 | `android/app/build.gradle` |
| 6 | CI 显式传 `prod` 配置 + 构建前检查 | `.github/workflows/weekly-release.yml` |
| 7 | 本地启动脚本 | `run_local.ps1` |

### 用户端（`ergen-mobile-flutter`）

| # | 改动 | 文件 |
|---|---|---|
| 1 | `dart_defines.dev.json` → `local`，`release` → `prod`，新增 `test` | 仓库根目录 |
| 2 | `Env` 去掉 Supabase / 支付 / 高德的默认值 | `lib/core/config/env.dart` |
| 3 | `main()` 启动时校验 | `lib/main.dart` |
| 4 | 脚本改名并指向新文件 | `run_dev.bat`、`build_release.bat` |
| 5 | CI 里生成 `prod` 配置、新增 test 包构建 | `.github/workflows/*.yml` |
| 6 | `test` 包改包名 / 应用名 | `android/app/build.gradle` |

> 商家端先做（干净、没历史包袱），用户端照抄同一套规范。

---

## 5. 要后端提供什么

| 项 | 说明 |
|---|---|
| 两个 base URL | test 一个、prod 一个，**固定不变** |
| 两套 key | 每个环境一个 publishable key |
| 两套数据库 | 物理隔离，不共表 |
| 两套 Storage bucket | 否则头像、图片会串 |
| 测试库清理策略 | 可以随时清空，不影响正式 |
| 迁移同步 | 正式库做的表结构变更，测试库要先有 |
| 第三方是否分环境 | 支付、微信、推送、地图 key 能不能给测试用的（用户端需要） |

**后端没交付之前，前端用占位地址 `https://test-placeholder.example.com` 开发，不阻塞。**

---

## 6. 验收标准

改完必须能演示这 4 条：

1. 不带配置直接 `flutter run` → 启动即报错，不会连上任何库。
2. `--dart-define-from-file=dart_defines.test.json` → 关于页显示「测试」，数据来自测试库。
3. `--dart-define-from-file=dart_defines.prod.json` → 关于页显示「正式」，数据来自正式库。
4. 故意把 prod 配置里的 URL 改成测试地址 → 打包检查直接失败。

再来一次端到端：**测试版用户端下单 → 测试版商家端能看到**，正式库不受影响。

---

## 7. 本期不做

- Flutter flavors / iOS schemes（改三端工程 + 签名，成本高，等上应用商店多环境再说）
- 运行时切换环境（编译期决定，正是为了防误切）
- 把密钥搬进远程配置中心
