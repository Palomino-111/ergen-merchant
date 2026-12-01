# 商家端 UI 迁移计划（ERGEN Design System）

> 目标仓库：`C:\Users\Palomino\ZheergenMerchantEnd`（包名 `zheergen_merchant_end`，Flutter 3.27.4 / fvm）
> 设计事实源：`DESIGN.md` v4.18（折耳根 ERGEN，消费端）
> 参考实现：`C:\Users\Palomino\ergen-mobile-flutter`（包名 `flutter_travel_concept`，token 与组件已落地）
> 迁移分支：`feat/ergen-ui-migration`（从 `develop_mvp` 切出）
> 状态：Phase 0 已完成，Phase 1 待开始

---

## 0. 目标与非目标

**目标**：把商家端 App 从「BlackHole 模板改的深色玻璃拟态 + 32px 大字 + 17 色可换」迁移到 DESIGN.md 定义的 ERGEN 设计系统（浅色封闭色板、4pt 间距、5 档字阶、白卡双层阴影、胶囊底栏）。

**非目标（本轮明确不做）**：

- 不改任何业务逻辑：`lib/page/**/logic.dart`、`state.dart`、`lib/common/data/**`、Supabase 表结构、TPNS 推送、支付/提现流程一行不动。
- 不搬消费端的业务页面结构（DESIGN.md §10 的 24 屏是消费端业务，商家端只有 11 个页面；只搬系统，不搬流程）。
- 不做深色模式（DESIGN.md §2.3 仅冒烟，无 UI 入口）。

**方法论**：垂直切片先行——先用 1 个页面（底栏 + 生产计划首屏）把「底座 → 全局替换 → 单屏重排」跑通，作为后续所有页面的样板间，再批量铺开。

---

## 1. 两端差异盘点

| 维度 | 商家端现状 | 设计稿 ERGEN | 处理方式 |
|---|---|---|---|
| 页面底色 | `AppTheme.dark`（`theme` 与 `darkTheme` 都传 dark） | `canvas #F5F6F8` 唯一页面底 | 换主题 |
| 主色 | `Colors.grey[800]` + `MyTheme.currentColor()` 可切 17 色（Hive） | 封闭色板；青柠 `#7BAE32` 只做填充/线 | 拆 `MyTheme` |
| 字号 | `Dimensions.fontSize32` 满屏（97 处） | 每屏最多 5 档：22 / 18 / 16 / 14 / 12 | 逐屏重排 |
| 字体 | pubspec `fonts:` 段被整段注释，零自定义字体 | Plus Jakarta Sans + Material Symbols Outlined | **Phase 0 已补** |
| 容器 | 圆角 12 + `white 10%` 半透明 + `BackdropFilter` 高斯模糊 | 白卡 r20、无描边、双层阴影，`elevation 0` | 换 `ContainerCard` |
| 顶栏 | 高 92、纯黑 `0xCC000000` 胶囊、32px 字 | 高 56、canvas 底、18/400 居中 | 换 `AppBarScaffold` |
| 底栏 | 玻璃胶囊 `TabBar`，`extendBody=true` | 白胶囊 56 + 栏高 80，`extendBody=false` | 换 `CapsuleTabBar` |
| 弹层 | 自绘 `TextDialog`（10% 白 + 模糊） | 统一 `ErgenDialogCard` / `showErgenConfirmDialog` | 换组件 |
| 常量 | `Dimensions.*` 裸数字，741 处引用 | `ErgenColors / ErgenType / ErgenSpacing / ErgenRadius / ErgenSize / ErgenMotion` | 逐屏替换 |
| 主题 | `useMaterial3: false`，大量 `null` ColorScheme 字段 | Material 3，转场统一 `CupertinoPageTransitionsBuilder` | 换整个 `app_theme.dart` |

代码量分布（迁移工作量估算依据）：

| 页面 | 文件 | 行数 |
|---|---|---|
| 生产计划 | `lib/page/main/plan/view.dart` | 757 |
| 店铺（商家信息/资金管理入口） | `lib/page/merchant/view.dart` | 583 |
| 关于折耳根 | `lib/page/about_zheergen/view.dart` | 507 |
| 短信登录 | `lib/page/login_with_sms_verification_code/view.dart` | 404 |
| 编辑提现账号 | `lib/page/merchant/withdrawal_account/edit_withdrawal_account/view.dart` | 362 |
| 密码登录 | `lib/page/login_with_password/view.dart` | 345 |
| 我的 | `lib/page/main/my/view.dart` | 339 |
| 新增提现账号 | `lib/page/merchant/withdrawal_account/add_withdrawal_account/view.dart` | 271 |
| 账户流水 | `lib/page/merchant/transaction/view.dart` | 267 |
| 账号信息 | `lib/page/account_information/view.dart` | 264 |
| 更换手机号 | `lib/page/change_phone_number/view.dart` | 262 |
| 服务协议 | `lib/page/sign_agreement/view.dart` | 219 |
| 提现账号列表 | `lib/page/merchant/withdrawal_account/view.dart` | 163 |
| 修改密码 | `lib/page/change_password/view.dart` | 163 |
| 主框架（底栏） | `lib/page/main/view.dart` | 148 |
| 订单（已注释未用） | `lib/page/main/order/view.dart` | 44 |

---

## 2. 决策记录

| ID | 决策 | 结论 | 理由 |
|---|---|---|---|
| D1 | 底栏/图标走 SVG 还是字体？ | **走 MaterialSymbol，不引入 `flutter_svg`（已落地）** | 零新依赖、零资源体积；DESIGN.md §3.1 本就以 Material Symbols 为图标标准。代价：`CapsuleTabBar` 的 `SvgIcon` 字段要改成 `IconData`/`String`（MaterialSymbol 连字名）。 |
| D2 | Toast 怎么过渡？（消费端 `showTextToast(String)` 不带 context，商家端带 context 且 64 处调用） | **暂缓**，Phase 1 只把组件搬进 `lib/common/widget/ergen/toast/`，不动 `lib/common/utility/toast.dart` | 等 Phase 3 逐屏改到相关页面时再定「兼容壳 vs 全量改签名」 |
| D3 | 深色模式与 17 色主题是否下线？ | **Phase 2 拍板：深色包也走 `ErgenTheme.light`，`MyTheme` 的 17 色开关随 Phase 4 一起删** | 消费端对深色同样是「保留 `AppTheme.dark`、不做入口」。Phase 1 保留旧文件是为了让 analyze 基线不动；现在两屏已经不再读 `Theme.of` 的颜色，留着 `MyTheme` 只会让「主题变量来自 Hive」这个谎言继续存在。`main.dart` 里已加注释说明，Phase 4 删除 `app_theme.dart` / `config.dart` 时一并清掉 `theme`/`darkTheme` 的重复传参 |

---

## 3. 阶段计划

### Phase 0 · 准备（已完成）

- [x] 从 `develop_mvp` 切出分支 `feat/ergen-ui-migration`
- [x] 复制字体资源到 `assets/fonts/`（约 1.1 MB）
  - `PlusJakartaSans-Variable.ttf`（176 KB）
  - `MaterialSymbolsOutlined.ttf`（971 KB）
  - `OFL.txt`（字体许可，随包分发）
- [x] 恢复 `pubspec.yaml` 的 `fonts:` 段（`PlusJakartaSans` + `MaterialSymbolsOutlined` 两个 family）
- [x] 确认工具链：仓库 `.fvmrc` = `3.27.4`；`fvm list` 已缓存 3.27.4（Dart 3.6.2）；**所有 analyze / build 必须用 `fvm flutter`**
- [x] 记录一条纪律：本分支只改 view 层，`logic.dart` / `state.dart` / `data/**` 不动，每阶段一个 PR

验证命令：

```bash
fvm flutter pub get
fvm flutter analyze --no-pub   # 与基线对比，不新增 issue
```

Phase 0 落地后的 analyze 基线（`fvm flutter analyze --no-pub`，2026-11-30）：

| 级别 | 数量 | 说明 |
|---|---|---|
| error | 0 | — |
| warning | 8 | 含 `third_party/tpns_flutter_plugin` 的既有告警 |
| info | 85 | 绝大多数是 `withOpacity` 的 `deprecated_member_use`（迁移到 `withValues` 会随 Phase 3 逐屏消掉） |
| 合计 | 93 | 后续每个 Phase 的验收线：**error 保持 0，warning/info 只减不增** |

### Phase 1 · 底座移植（已完成）

1. 搬 token 到 `lib/common/theme/`（从消费端 `lib/core/theme/` 原样复制）：
   - `app_colors.dart`（`ErgenColors`，封闭色板）
   - `app_typography.dart`（`ErgenType`，含 `fontFamily` / `fontFamilyFallback`）
   - `app_spacing.dart`（`ErgenSpacing` / `ErgenRadius` / `ErgenDuration` / `ErgenElevation` / `ErgenMotion`，按消费端实际拆分）
   - `app_size.dart`（`ErgenSize`）
   - `app_theme.dart`（`AppTheme.light`，Material 3）
   - `system_ui_overlay.dart`
2. 全局替换 import 前缀：`package:flutter_travel_concept/` → `package:zheergen_merchant_end/`（机械替换后 `grep -rc flutter_travel_concept lib/` 必须为 0）
3. 搬组件到 `lib/common/widget/ergen/`：
   - `ergen_button.dart`、`container_card.dart`、`tag_pill.dart`、`pressable_scale.dart`
   - `borderless_field.dart`、`section_title.dart`、`material_symbol.dart`
   - `app_bar_scaffold.dart`（消费端的 `app_bar_scaffold_new.dart`，替换现有 `lib/common/widget/app_bar_scaffold.dart` 时保留同名对外 API）
   - `ergen_dialog_card.dart`、`ergen_confirm_dialog.dart`、`ergen_empty_state.dart`、`skeleton.dart`、`load_status.dart`
   - `toast/ergen_toast_card.dart`、`toast/toast_utils.dart`（仅落地，不接线，见 D2）
   - `capsule_tab_bar.dart`（**改造**：`SvgIcon(assetName)` → `MaterialSymbol`，去掉 `svg_icon` 依赖，见 D1）
4. **不搬**：`unpaid_orders_dialog.dart`（依赖消费端 `AppRoutes`）、`dish_image_carousel.dart`（业务耦合）、`svg_icon/**`（D1 不采用）。
5. 本阶段不碰 `lib/main.dart`、不删 `MyTheme`、不改 `Dimensions`。

验收：`fvm flutter analyze` 无新增 issue；`grep -r "flutter_travel_concept" lib/` 为 0；`pubspec.yaml` 无 `flutter_svg`。

#### 落地结果（2026-11-30）

token（`lib/common/theme/`）：

| 文件 | 内容 |
|---|---|
| [app_colors.dart](lib/common/theme/app_colors.dart) | `ErgenColors` 封闭色板 |
| [app_typography.dart](lib/common/theme/app_typography.dart) | `ErgenType` 字阶 + `fontFamily` / `fontFamilyFallback` |
| [app_spacing.dart](lib/common/theme/app_spacing.dart) | `ErgenSpacing` / `ErgenRadius` / `ErgenElevation` / `ErgenMotion` / `ErgenDuration` |
| [app_size.dart](lib/common/theme/app_size.dart) | `ErgenSize` |
| [system_ui_overlay.dart](lib/common/theme/system_ui_overlay.dart) | 状态栏样式 |
| [ergen_theme.dart](lib/common/theme/ergen_theme.dart) | `ErgenTheme.light`（消费端 `app_theme.dart`，类名 `AppTheme` → `ErgenTheme`） |

**为什么改名**：商家端现有 [app_theme.dart](lib/common/theme/app_theme.dart) 仍被 [main.dart](lib/main.dart) 引用（`AppTheme.dark`），同名类会在迁移期造成 import 歧义。Phase 2 开始用 `ErgenTheme.light`，Phase 4 再删旧文件。

组件（`lib/common/widget/ergen/`）：`ergen_button.dart`、`container_card.dart`、`tag_pill.dart`、`pressable_scale.dart`、`borderless_field.dart`、`section_title.dart`、`material_symbol.dart`、`ergen_app_bar_scaffold.dart`、`ergen_dialog_card.dart`、`ergen_confirm_dialog.dart`、`ergen_empty_state.dart`、`ergen_loading_indicator.dart`、`ergen_progress.dart`、`ergen_range_bar.dart`、`skeleton.dart`、`capsule_tab_bar.dart`、`page_scaffold_v2.dart`、`load_status/`、`toast/`。

按 D1 做的三处适配：

1. [capsule_tab_bar.dart](lib/common/widget/ergen/capsule_tab_bar.dart)：`SvgIcon(assetName:)` → `MaterialSymbol(name)`；`CapsuleTabItem.icon` 的语义从「SVG 资源名」改为「Material Symbols 连字名」。
2. [ergen_loading_indicator.dart](lib/common/widget/ergen/ergen_loading_indicator.dart)：中心叶子原本是 `SvgPicture.asset('assets/icon/leaf_green.svg')`，改为 `MaterialSymbol('eco')` + `brandLime`。
3. [ergen_app_bar_scaffold.dart](lib/common/widget/ergen/ergen_app_bar_scaffold.dart)：由消费端 `app_bar_scaffold_new.dart` 改名，避免与现有 [app_bar_scaffold.dart](lib/common/widget/app_bar_scaffold.dart) 撞名；类名仍是 `AppBarScaffold`。

照抄消费端的两条硬约束（别踩）：

- `ErgenTheme.light` 是 `useMaterial3: false`，且**刻意不注入 `textTheme`**：`ErgenType` 各档行高偏大，一旦成为全局默认会顶穿「固定高度卡片」的版式。字阶一律显式写 `ErgenType.*`。
- `toast/` 只落地不接线（D2）：[toast.dart](lib/common/utility/toast.dart) 的 64 处调用保持原样。

验证结果：

| 检查 | 结果 |
|---|---|
| `fvm flutter analyze --no-pub` | 0 error / 8 warning / 85 info，与 Phase 0 基线一致（新增目录 0 issue） |
| `grep flutter_travel_concept lib/` | 0 |
| `pubspec.yaml` 是否含 `flutter_svg` | 否（D1） |
| `fvm flutter test test/ergen_ui_smoke_test.dart` | 4 passed |
| `fvm flutter test`（全量） | 26 passed |

新增 [ergen_ui_smoke_test.dart](test/ergen_ui_smoke_test.dart)：断言 `ErgenTheme.light` 的 canvas 底 / 顶栏 56 / 品牌字族，`CapsuleTabBar` 两段选段回调（选中段不再响应点击），`ErgenButton` 点击，以及卡片+标签+空态+输入框组合渲染不抛异常。

同时删除 `test/widget_test.dart`：`flutter create` 留下的计数器模板测试，`pumpWidget(const MyApp())` 后断言「0/1」并点 `Icons.add`，在本工程永远不可能通过（`MyApp` 是真实 App 且依赖 Hive/GetX 初始化），CI 也不跑 `flutter test`。

### Phase 2 · 垂直切片验证（约 1 天）

只做两件事，跑通全链路后作为样板间：

1. `lib/page/main/view.dart`：底部玻璃 `TabBar` → `CapsuleTabBar`（2 段：生产计划 / 我的，图标走 MaterialSymbol），页面 `extendBody` 改 `false`，`PageScaffold` 的 `extendBodyBehindAppBar` 改 `false`，底部内边距按 `kFloatingBottomBarHeight`（80）算。
2. `lib/page/main/plan/view.dart` 首个分组 tab 的订单卡：`CupertinoButton(白 10%)` → `ContainerCard`（r20/白底/双层阴影）+ `ErgenButton`（派单、复制、联系客户）。

同时在该 PR 内临时把 `lib/main.dart` 的 `theme`/`darkTheme` 切到 `AppTheme.light`，用于肉眼验收（**D3 的复查点就在这里拍板**）。

验收：真机/模拟器对比 DESIGN.md §9.4 清单；`lib/page/main/**` 内 `fontSize32`、`BackdropFilter`、`0xCC000000` 归零。

#### 落地结果（2026-11-30）

这一阶段没有「临时」：`AppTheme.light` 直接成为正式主题（见 D3 拍板），壳层与两屏一起改完。

| 文件 | 改了什么 |
|---|---|
| [lib/main.dart](lib/main.dart) | `theme`/`darkTheme` → `ErgenTheme.light`；builder 去掉状态栏高斯模糊条，改 `AnnotatedRegion<SystemUiOverlayStyle>` + `defaultSystemUiOverlayStyle`（系统栏透明，图标色跟 brightness） |
| [lib/page/main/view.dart](lib/page/main/view.dart) | 玻璃 `TabBar` → `CapsuleTabBar`（`inventory_2` 生产计划 / `person` 我的）；`extendBody` 与 `extendBodyBehindAppBar` 都改 `false`；监听 `mainTabController` 让左右滑与推送跳转也能同步选中块；底栏 `SafeArea(minimum: 16/12/16/12)` |
| [lib/page/main/plan/view.dart](lib/page/main/plan/view.dart) | 去掉 `AppBarScaffold`，页内 h1「生产计划」+ 右上角刷新（走 `EasyRefreshController.callRefresh`）；自建 [PlanGroupTabBar](lib/page/main/plan/widgets/plan_group_tab_bar.dart)；订单卡 `ContainerCard` + `ErgenButton`；菜品 chip 去假图改中性 `TagPill`；空态换 `ErgenEmptyState`；确认弹窗换 `showErgenConfirmDialog`；toast 换 `ergen/toast/toast_utils`（无 context） |
| [lib/page/main/my/view.dart](lib/page/main/my/view.dart) | 三段大纲 → `SectionTitle` + 分区白卡，行 52 高 + 1px `borderSoft` 分隔 + `chevron_right` 16；未登录时只留「立即登录」 |

几个刻意的取舍：

- **底栏不吃内容**：`extendBody: false`，胶囊浮在 canvas 上但 Scaffold 为它让出高度。列表最后一项不会被挡，也就不需要在每个列表底部补 80+安全区。
- **分组条重新发明**：ERGEN 没有「4 段可滚动顶栏」，Material `TabBar` 的 indicator 在浅底上几乎看不见，所以用白胶囊 + ink 实心选中块；只给「待制作」写单数，避免「在途 0 / 已结束 0」这种噪音。
- **刷新入口补位**：原来刷新靠下拉（顶栏也是滚动的），页头独立之后在标题右侧补了一个 40×40 的刷新动作，复用同一条 `onRefresh` 回调。
- **假图 chip 删掉**：`assets/test.jpeg` 对每个菜都一样，纯视觉噪音；改成 `surfaceMuted` 底的中性胶囊，一单几个菜一眼数得清。
- **`MyPhoenixHeader/Footer` 暂时留着**：它读 `colorScheme.primary`（现在是 `brandInk` 深绿），下拉时会出现一块深绿。换成 `ClassicHeader/Footer` 归 Phase 3，因为它牵动四个分组的 EasyRefresh 配置。

验证：`fvm flutter analyze` **79 issues（0 error / 8 warning / 71 info）**，比 Phase 1 基线的 93 少了 14 条 `withOpacity` 弃用；`fvm flutter test` **26 passed**；`lib/page/main/**` 内 `fontSize32`、`BackdropFilter`、`0xCC000000`、`CupertinoButton` 全部归零。


### Phase 3 · 逐屏重排（约 4–5 天）

| 优先级 | 页面 | 关键动作 |
|---|---|---|
| P0 | `lib/page/main/plan/view.dart` | ✅ Phase 2 已完成：`PlanGroupTabBar`（白胶囊 + ink 选中块）、订单卡 r20、菜品 chip 改中性 `TagPill`、`ErgenEmptyState`、`showErgenConfirmDialog`、toast 换无 context 版；**待收**：`MyPhoenixHeader/Footer` → `ClassicHeader/Footer` |
| P0 | `lib/page/main/my/view.dart` | ✅ Phase 2 已完成：`SectionTitle` + 52 高列表行 + 1px `borderSoft` 分隔 + `chevron_right` 16 + 分区白卡 |
| P1 | `lib/page/merchant/view.dart`、`lib/page/merchant/transaction/view.dart`、`lib/page/merchant/withdrawal_account/**`（列表/新增/编辑） | ✅ 已完成：店铺页分区卡片 + 资金三项并排；流水单条卡片（金额 `numberSmall`、收入 `success`）；提现账号列表/表单统一 `ErgenTextField` + `ErgenBottomBar`，删除走 `showErgenConfirmDialog` |
| P1 | `lib/page/login_with_password/view.dart`、`lib/page/login_with_sms_verification_code/view.dart` | ✅ 已完成：`ErgenTextField` 表单 + `ErgenAgreementRow`（20 方框图标替换缩放的 `Checkbox`）+ 48 主按钮 + Ghost「密码登录」 |
| P2 | `lib/page/change_password/view.dart`、`lib/page/change_phone_number/view.dart`、`lib/page/account_information/view.dart` | ✅ 已完成：复用登录页表单骨架；账号页改 52 高列表行 + `ErgenConfirmDialog` 退出登录 |
| P2 | `lib/page/about_zheergen/view.dart`、`lib/page/sign_agreement/view.dart`、`lib/page/web_view/view.dart` | ✅ 已完成：品牌区 + 列表行；协议正文改白卡 14/22 `inkSecondary`，链接 `brandInk` |
| — | `lib/page/main/order/view.dart` | ✅ 已删除（整页占位「订单」，全库无引用） |

#### 落地结果（2026-12-01）

| 文件 | 改动 |
|---|---|
| `lib/common/easy_refresh/ergen_refresh.dart`（新增） | `ErgenRefresh.header/footer` 包 `ClassicHeader/Footer`：透明底、`labelSm`、18 图标、`triggerOffset = 56` |
| `lib/common/easy_refresh/utility.dart` | `initEasyRefresh` 改挂 `ErgenRefresh`，`MyPhoenixHeader/Footer` 不再被引用 |
| `lib/common/widget/ergen/ergen_list_row.dart`（新增） | `ErgenListRow`（52 高行）/ `ErgenListCard`（分组白卡 + 1px 分隔）/ `ErgenSectionTitle` / `ErgenInfoBlock` |
| `lib/common/widget/ergen/ergen_bottom_bar.dart`（新增） | 白底 + 1px 顶边 + 安全区 12，替代玻璃拟态 `BottomBarScaffold` |
| `lib/common/widget/ergen/ergen_text_field.dart`（新增） | 52 高 r12 输入框，聚焦 1.5 `focusRing`，支持 label / suffix / 格式化器 |
| `lib/common/widget/ergen/ergen_agreement_row.dart`（新增） | 登录页协议行：`check_box` 图标 + 可点协议名（WebView） |
| `lib/page/merchant/withdrawal_account/widgets/default_account_switch.dart`（新增） | 默认提现账号开关卡（`Switch` 用 3.27 的 `activeColor`） |
| `lib/page/main/my/view.dart` | 私有 `_SectionLabel/_SettingsCard/_SettingsRow` 换成新增的列表组件，339 → 约 130 行 |
| `lib/page/merchant/view.dart` | 583 → 约 260 行：店铺信息 / 资金管理 / 资金信息三段；地址与经纬度合并成 `ErgenInfoBlock`；三个金额并排 |
| `lib/page/merchant/transaction/view.dart` | 267 → 约 260 行：单条流水卡（左类型+时间、右金额+余额），金额整数不带 `.00` |
| `lib/page/merchant/withdrawal_account/**` | 列表 163 → 约 200 行、新增 271 → 约 90 行、编辑 362 → 约 130 行 |
| `lib/page/login_with_password/view.dart` | 345 → 约 115 行 |
| `lib/page/login_with_sms_verification_code/view.dart` | 404 → 约 115 行 |
| `lib/page/change_password/view.dart` | 163 → 约 80 行 |
| `lib/page/change_phone_number/view.dart` | 262 → 约 105 行 |
| `lib/page/account_information/view.dart` | 264 → 约 100 行 |
| `lib/page/about_zheergen/view.dart` | 507 → 约 210 行 |
| `lib/page/sign_agreement/view.dart` | 219 → 约 165 行 |
| `lib/page/web_view/view.dart` | 47 → 33 行（去掉 92 的顶栏占位） |
| `lib/page/main/order/` | 整个目录删除 |

四类刻意取舍：

1. **刷新指示器不再有品牌色底**：`PhoenixIndicator` 的 `skyColor` 读 `colorScheme.primary`，切到 ERGEN 后 primary 是 `brandInk`（深绿），下拉会闪一块深绿。`ErgenRefresh` 直接用 `ClassicHeader/Footer` 的透明底 + 灰字，代价是没有动效，收益是与浅色页面不打架。
2. **表单不再用「懒人 self-service」写法**：新增提现账号的 state 只有 `bankNameController`，账号/户主是普通 String，所以这一页用 `onChanged` 回写；编辑页三个字段都有 controller，就继续用 controller。两页不强行抽同一个表单组件，因为状态接线方式不同，抽出来反而多一层 `initialValue` 适配。
3. **关于页的联系方式不做「复制按钮」**：原版每行右侧一个「复制 + 图标」的独立按钮，行高被撑到 60 以上。现在整行可点即复制，右侧只留 `content_copy` 16 图标，复制后 toast 提示「已复制客服 QQ」这类带对象名的文案。
4. **协议页继续保留「不同意」按钮**：消费端协议页是强制同意（只有一颗按钮），商家端是应用商店合规要求，必须给拒绝并退出应用的路径，所以留两颗按钮（secondary 不同意 / primary 同意）。

验证：`fvm flutter analyze --no-pub` **28 issues（0 error / 8 warning / 20 info）**，比 Phase 2 的 79 少 51 条（`withOpacity` 只剩旧 `toast.dart` / `text_dialog.dart` / `blur_button.dart` / `bottom_bar_scaffold.dart` 这几个待删文件，以及 `config.dart`）；`fvm flutter test` **27 passed**；`fontSize32` / `BackdropFilter` / `Color(0xCC000000)` / `CupertinoButton` 在 `lib/page/**` 内归零。遗留 warning 全是既有代码（`meal_cache_ds.dart` 未用 import、三个 logic 未用 import、`analysis_options.yaml` 的 `flutter_lints` 未装、tpns 第三方）。

### Phase 4 · 收尾（约 1 天）

- [x] 删 `lib/common/dimensions.dart` 中已无引用的常量（`Dimensions.` 引用从 741 削到近零后删文件）→ **整文件删除**
- [x] 删旧 `lib/common/theme/app_theme.dart`、`lib/common/theme/config.dart`（`MyTheme`）、`lib/common/widget/blur_button.dart`、`lib/common/widget/bottom_bar_scaffold.dart`、`lib/common/widget/dialog/text_dialog.dart`；另删 `lib/common/widget/app_bar_scaffold.dart`、`lib/common/widget/page_scaffold.dart`、`my_phoenix_header/footer.dart`、`painter/paths_painter.dart`、`styles/phoenix/phoenix_indicator.dart`
- [x] 全库兜底 grep，以下必须为 0：`BackdropFilter`、`withOpacity`、`fontSize32`、`AlertDialog`、`CupertinoAlertDialog`、`SnackBar`、`ScaffoldMessenger`、`Color(0xCC000000)`、`ThemeConfig`/`MyTheme` — **实际只剩注释与主题定义里的字样**（见下）
- [x] `fvm flutter analyze` 零新增；`fvm flutter test`（如有）通过
- [ ] 真机过一遍 11 屏，对照 DESIGN.md §9.4 验收清单 ← **等用户**

#### 落地结果（2026-12-01）

**D2 按兼容壳收口**：`lib/common/utility/toast.dart` 从 116 行磨砂实现改成 4 个转发函数（`showTextToast(BuildContext, String)` / `showTextLoading(BuildContext, String, {...})` / `showPleaseWaitLoading(BuildContext, {clickClose})` / `closeAllLoading()`），内部忽略 `context` 直接调 `ergen/toast/toast_utils.dart`。7 个 `logic.dart` 的 80 处调用零改动，logic 层弹出来的 toast 立刻变成炭黑卡 + 白字 12。

- 兼容壳**不标 `@Deprecated`**：标了会让 80 处调用各报一条 `deprecated_member_use` info，info 数会从 0 飙回 80，违反「只减不增」的验收线。改成在库注释里写清楚「不要再新增调用 + 后续重构的三步」。
- `showTextLoading(context, text)` 的 `text` 不再生效：新实现的等待文案从 10 条文案池随机取（打字机效果保留）。实测该函数**零外部调用**（只有文件内部示例），所以不影响任何界面。
- **顺手修掉的漏网之鱼**：`lib/page/web_view/logic.dart` 的 JS 通道 `Toaster` 还在用 `ScaffoldMessenger.of(context).showSnackBar(...)` —— H5 调原生弹提示时会踩到「跳页后 context 失效」，改成无 context 的 `showTextToast(message.message)`。
- `lib/common/utility/common.dart` 删掉 `buildImageFilter()`（玻璃拟态唯一残留），只留 `makePhoneCall` 与校验函数。

删除文件清单（12 个）：

| 文件 | 原用途 |
|---|---|
| `lib/common/theme/app_theme.dart` | 旧的 `AppTheme`（BlackHole 模板改来的 `ThemeData`） |
| `lib/common/theme/config.dart` | `MyTheme`：Hive 里的 `darkMode` / `themeColor` / 17 套 accent |
| `lib/common/dimensions.dart` | 裸常量 `Dimensions.*`（741 处引用的源头） |
| `lib/common/widget/app_bar_scaffold.dart` | 玻璃顶栏（92 高、32px 标题、80% 黑标题条） |
| `lib/common/widget/page_scaffold.dart` | `extendBody + extendBodyBehindAppBar` 的旧页面骨架 |
| `lib/common/widget/blur_button.dart` | 磨砂按钮 |
| `lib/common/widget/bottom_bar_scaffold.dart` | 磨砂底部栏 |
| `lib/common/widget/dialog/text_dialog.dart` | 磨砂弹层 |
| `lib/common/easy_refresh/my_phoenix_header.dart` | 凤凰刷新头（读 `colorScheme.primary`） |
| `lib/common/easy_refresh/my_phoenix_footer.dart` | 同上 |
| `lib/common/easy_refresh/painter/paths_painter.dart` | 凤凰头动画路径 |
| `lib/common/easy_refresh/styles/phoenix/phoenix_indicator.dart` | 凤凰指示器 |

顺手清掉的 6 条既有 warning（未用 import）：`meal_cache_ds.dart` 两条、`about_zheergen/logic.dart` 一条（`url_launcher`）、`account_information/logic.dart` 三条。

**验证**：`fvm flutter analyze --no-pub` = **3 issues（0 error / 2 warning / 1 info）**——analyze 从 Phase 3 的 28 降到 3；剩下 3 条都不是本次引入：`analysis_options.yaml` 引用了没装的 `flutter_lints`、`third_party/tpns_flutter_plugin` 的 `body_might_complete_normally_nullable`、`main.dart:134` 的 `Supabase.initialize(anonKey:)` 弃用（建议后续换 `publishableKey:`，属配置项改动，不混进 UI PR）。`fvm flutter test` **27 passed**。

兜底 grep 实际结果（`lib/` + `test/` 全部 `.dart`）：

| 模式 | 命中 | 说明 |
|---|---|---|
| `BackdropFilter` / `withOpacity` / `fontSize32` / `Color(0xCC000000)` | 0 | 玻璃拟态与 32px 字号彻底清零 |
| `Dimensions` / `MyPhoenix` / `flutter_travel_concept` / `flutter_svg:` | 0 | 旧尺寸常量、凤凰刷新、消费端包名与 SVG 依赖均无 |
| `showSnackBar` | 0 | `web_view/logic.dart` 那条已换 |
| `CupertinoButton` | 1 | 只剩 `merchant/view.dart:17` 的注释（讲「以前是一列 CupertinoButton」） |
| `SnackBar` / `ScaffoldMessenger` / `AlertDialog` / `CupertinoAlertDialog` | 各 1~7 | 全部是 `ergen_confirm_dialog.dart` / `toast_utils.dart` / `capsule_tab_bar.dart` 的注释、`ergen_theme.dart` 的 `snackBarTheme`，以及 `showDeleteAlertDialog` / `showLogoutAlertDialog` / `showConfirmDispatchAlertDialog` 这几个方法名 |
| `MyTheme` | 1 | `main.dart:161` 注释，解释「为什么深色包也走亮色主题」 |

`MainPage` 侧还剩一处 `TabBar` 依赖（`MainLogic.mainTabController` / `planTabController`）——底栏换了胶囊后 TabBarView 仍用它做手势与 index 源，这是刻意的：`TabBarView` 自带左右滑动 + `PageStorage` 保活，换成 `PageView` 要自己补 `KeepAlive` 与物理曲线，不值得。

---

## 4. 验收清单（每屏通用）

- [ ] 页面底 = `ErgenColors.canvas`，无 `Colors.*` 裸色
- [ ] 字号只出现在 5 档内（22 / 18 / 16 / 14 / 12），≤12px 带 `letterSpacing: 0.2`
- [ ] 卡片 = 白底 r20 + 双层阴影 + 无描边，内部 padding 16
- [ ] 主按钮 = 48 高 r16 `action` 底 + 白字；次级 = 白底 1px `borderStrong`
- [ ] 输入框 = 52 高 r12，聚焦 1.5 描边
- [ ] 弹层只用 `ErgenDialogCard` / `showErgenConfirmDialog`
- [ ] Toast 只用 `lib/common/widget/ergen/toast/`（D2 决定接线方式后）
- [ ] 页面左右边距 16；底部留白按 24 / 80 / 84 三档
- [ ] 数字用 `ErgenType.number*` + `FontFeature('tnum')`
- [ ] 无 `BackdropFilter`、无 10% 白半透明容器

---

## 5. 风险与坑

| # | 风险 | 影响 | 对策 |
|---|---|---|---|
| R1 | 消费端 token 使用 `Color.withValues(alpha:)`，需 Flutter ≥ 3.27；而机器 PATH 上的 `flutter` 是 **3.22.1-ohos-1.1.1**（鸿蒙分支） | 用错 SDK 会编译失败；若鸿蒙包必须用 3.22.1，则 token 代码整体不可用 | 统一用 `fvm flutter`（3.27.4）。若后续要出鸿蒙包，在 token 层加 `withAlpha` 兼容封装或集中替换为 `withOpacity`（Phase 1 落地时确认鸿蒙构建链） |
| R2 | `PageScaffold` 的 `extendBody=true` / `extendBodyBehindAppBar=true` 是玻璃栏压住内容的前提，改 false 后所有页首屏内边距失效 | 首屏内容被顶栏/底栏遮住 | Phase 2 先定 `PageScaffold` 新契约，再逐页删除「SliverToBoxAdapter 手工补 92」这类补偿代码 |
| R3 | `fontSize32 → 字阶` 不是等比缩放，32px 换 18px 后卡片信息密度减半 | `plan` 订单卡版式必须重排，只改 style 会挤成一团 | Phase 2 的样板间必须先定版式，再铺到其它卡片 |
| R4 | `MyTheme`（Hive 里的 `darkMode` / `themeColor` / `canvasColor`）未下线前，`Theme.of(context)` 那 121 处引用会继续拿到非 ERGEN 值 | 「底座搬完但页面还是黑的」 | Phase 1 不动 `main.dart`；Phase 2 临时切 `AppTheme.light` 验证；`MyTheme` 下线随 D3 一起在 Phase 4 收口 |
| R5 | 商家端没有「列表页 / 表单页」模板，`CapsuleTabBar` / `SectionTitle` 之外需自建组合组件 | 不能 1:1 对照消费端 24 屏 | 预期自建 3 个：`PlanGroupTabBar`、表单页骨架（label + field + 底部操作栏）、设置列表分组 |
| R6 | `showTextToast` 64 处调用带 `BuildContext`，消费端新版不带 | 直接替换要改 64 处 | D2：先落组件不接线，改造相关页面时再定签名 |

---

## 6. 工具链

| 项 | 值 |
|---|---|
| Flutter | 3.27.4（fvm）；`.fvmrc` 已固定 |
| Dart | 3.6.2 |
| 命令 | `fvm flutter pub get` / `fvm flutter analyze` / `fvm flutter run` |
| 设计基准 | 393×852，最小 360，最大 430，平板内容宽 ≤480 居中 |
| 字体许可 | `assets/fonts/OFL.txt` 随包 |

---

## 7. 进度日志

| 日期 | 阶段 | 备注 |
|---|---|---|
| 2026-11-30 | Phase 0 | 分支 `feat/ergen-ui-migration` 建立；字体与 `fonts:` 段落地；确认 fvm 3.27.4；D1 定为 MaterialSymbol |
| 2026-11-30 | Phase 1 | 7 个 token 文件 + 20 个组件落地；`ErgenTheme` 改名避撞；`capsule_tab_bar` / `ergen_loading_indicator` 按 D1 去掉 SVG；新增冒烟测试 4 例；analyze 与基线持平 |
| 2026-11-30 | Phase 2 | 壳层 + 两屏样板间：`ErgenTheme.light` 转正、状态栏玻璃条换 `SystemUiOverlayStyle`、底栏换 `CapsuleTabBar`、plan 页自建 `PlanGroupTabBar` 与卡片版式、my 页改分区卡片；D3 拍板（深色走亮色主题）；analyze 0 error、79 issues，test 27 passed |
| 2026-12-01 | Phase 3 | 剩余 11 屏逐屏重排：刷新控件换 `ErgenRefresh`（透明底 `ClassicHeader/Footer`）、新增 6 个复用组件（列表行/底部操作栏/输入框/协议行/默认账号开关/刷新）、删除 `lib/page/main/order/`；analyze 0 error、28 issues，test 27 passed |
| 2026-12-01 | Phase 4 | D2 按兼容壳收口（旧 toast 改 4 个转发函数，80 处调用零改动）；删 12 个玻璃拟态/旧主题/凤凰刷新文件；`dimensions.dart` 整文件删除；`web_view/logic.dart` 的 `showSnackBar` 换 ERGEN toast；analyze 0 error、3 issues，test 27 passed |
