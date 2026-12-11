import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:fluwx/fluwx.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zheergen_merchant_end/common/getx/controller/meal_delivery_order_controller/meal_delivery_order_list_controller.dart';
import 'package:zheergen_merchant_end/common/getx/controller/transaction_controller.dart';
import 'package:zheergen_merchant_end/page/main/view.dart';
import 'package:zheergen_merchant_end/page/sign_agreement/view.dart';
import 'package:bot_toast/bot_toast.dart';
import 'common/dependency_injection/binding.dart';
import 'common/easy_refresh/utility.dart';
import 'common/env.dart';
import 'common/getx/controller/account_controller.dart';
import 'common/getx/controller/meal_delivery_order_controller/realtime_controller.dart';
import 'common/getx/controller/merchant_controller.dart';
import 'common/hive_names.dart';
import 'common/theme/ergen_theme.dart';
import 'common/theme/system_ui_overlay.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'common/push/tpns_service.dart';
import 'page/main/logic.dart';

/// 调试用 HTTP 代理：dart:io 默认直连、不走系统代理，
/// 国内直连 supabase.co 时请求会一直挂着（表现就是「一直在加载」）。
/// 通过 `--dart-define=HTTP_PROXY=host:port` 打开。
class _DebugHttpOverrides extends HttpOverrides {
  _DebugHttpOverrides(this.proxy);

  final String proxy;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.findProxy = (uri) => 'PROXY $proxy';
    return client;
  }
}

Future<void> main() async {
  // 配置不对就当场退出，别等到请求超时才让人去猜连的是哪个库。
  Env.validate();
  print('[ENV] ${Env.env} → ${Env.supabaseUrl}');
  if (Env.httpProxy.isNotEmpty) {
    print('使用调试代理: ${Env.httpProxy}');
    HttpOverrides.global = _DebugHttpOverrides(Env.httpProxy);
  }
  await initializeBeforeRunApp();
  runApp(const MyApp());
}

Future<void> initializeBeforeRunApp() async {
  await initHive();
  // TODO 临时（调试期）：协议签署页的「同意/不同意」按钮因为
  //  colorScheme.secondary 是透明色而看不见，先无条件视为已签署，直接进主页。
  //  协议页修好后删掉这一行即可恢复原来的「先签协议」流程。
  await Hive.box(HiveNames.settings)
      .put('userHasSignedTheRelevantAgreement', true);
  initGetX();
  await initSupabase();
  // TPNS 放在 initSupabase 之后：token 上报需要 GetX 里已注册的
  // MerchantDeviceRepository，且要能读到登录态（由 MerchantController 提供）。
  await initTpns();
  await initFluwx();
}

final Fluwx fluwx = Fluwx();

Future<void> initFluwx() async {
  // final isSuccess = await fluwx.registerApi(
  //   // todo 微信公众平台生成的这个id没有区分测试版本和线上版，上线后需要用线上版本的app重新生成一次这个id，具体怎么生成可以看微信开发平台的后台文档
  //   appId: "wxce221bbab2d2c35f",
  //   // todo 通联支付ios需要增加这个链接才能调起好像，后面适配ios的时候记得重新看文档弄一下
  //   // universalLink: "https://your.univerallink.com/link/",
  // );
  // print("initFluwx, isSuccess:$isSuccess");
}

Future<void> initTpns() async {
  print('🔵🔵🔵 initTpns 被调用了');
  // 注入 merchantId 的读取方式：common 层不依赖 getx/controller 层，
  // 由 main.dart 这一层决定"从哪拿 merchantId"。
  // 用函数而不是直接读：MerchantController 可能在初始化过程中变化，
  // 每次调用时实时读，拿到的就是最新的。
  TpnsService.I.merchantIdProvider =
      () => MerchantController.to.merchant.value?.id;

  // 点击通知的跳转逻辑：先切主 tab 到「生产计划」，再切 planTab 到「待制作」，
  // 具体实现在 main/logic.dart 的 jumpToPendingOrder 里。
  // 这里用延迟查找（Get.find 在回调被触发时才执行），
  // 避免 App 冷启动时 PlanTabController 还没就绪。
    TpnsService.I.onOrderClicked = (orderId) {
    // 冷启动场景：点通知 → 系统拉起 App → 回调可能早于 MainPage 创建，
    // 此时 MainLogic 还没注册到 GetX，跳不了，先暂存到 TpnsService，
    // 等 MainPage 首帧后再消费（见 page/main/view.dart）。
    if (Get.isRegistered<MainLogic>()) {
      Get.find<MainLogic>().jumpToPendingOrder(orderId);
    } else {
      TpnsService.I.setPendingOrderId(orderId);
    }
  };

  await TpnsService.I.init();
}

void initGetX() {
  RepositoryBinding().dependencies();
  Get.put(AccountController());
  Get.put(MerchantController());
  Get.put(TransactionController());
  // 「订单」页的分组列表。顺序与 DeliveryStatusGroup 声明顺序一致（见
  // mealDeliveryOrderListControllers）：待制作 / 在途 / 已结束，最后是兜底的「全部」。
  Get.put(ToPrepareMealDeliveryOrderController());
  Get.put(InTransitMealDeliveryOrderController());
  Get.put(FinishedMealDeliveryOrderController());
  Get.put(AllMealDeliveryOrderController());
  // 配送单状态实时同步。必须用 put（不能 lazyPut）：它要在 onInit 里注册
  // App 前后台监听，被延迟创建的话回前台补数据就不会触发。
  // 真正开始订阅要等拿到 merchantId，见 MerchantController.onAuthStateChange。
  Get.put(MealDeliveryOrderRealtimeController());
  // Get.put(AddressController());
  // Get.put(RecipeController());
  // Get.put(AllRecipeOrderController());
  // Get.put(ActiveRecipeOrderController());
}

final supabase = Supabase.instance.client;

Future<void> initSupabase() async {
  // 初始化Supabase（地址与 key 可以用 --dart-define 覆盖，见 common/env.dart）
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseAnonKey,
  );
  // 执行那些依赖supabase初始化的操作
  AccountController.to.listenToAuthChanges();
}

Future<void> initHive() async {
  await Hive.initFlutter();
  await Hive.openBox(HiveNames.settings);
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    initEasyRefresh(context);

    // 用户需要先签署相关协议才能使用APP（《用户协议》与《隐私政策》）
    bool userHasSignedTheRelevantAgreement = Hive.box(HiveNames.settings)
        .get('userHasSignedTheRelevantAgreement', defaultValue: false);
    Widget home =
        userHasSignedTheRelevantAgreement ? MainPage() : SignAgreementPage();

    return GetMaterialApp(
      title: ErgenTheme.appName,
      // D3 未决：深色模式入口暂不下线，但深色包也走 ERGEN 亮色主题
      // （消费端「深色仅冒烟、无入口」的同一策略）。MyTheme 的 17 色
      // accent 开关已没有任何 UI 入口，等 Phase 3 一起清。
      theme: ErgenTheme.light(context: context),
      darkTheme: ErgenTheme.light(context: context),
      home: home,
      localizationsDelegates: [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        // 初始化BotToastInit
        final botToastBuilder = BotToastInit();
        final botToastTree = botToastBuilder(context, child);
        // 状态栏不再铺一层高斯模糊：ERGEN 的系统栏是透明的，颜色直接由
        // 页面底色（canvas）透上来，图标颜色跟着 brightness 走。
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: defaultSystemUiOverlayStyle(context),
          child: botToastTree,
        );
      },
      navigatorObservers: [BotToastNavigatorObserver()],
    );
  }
}
