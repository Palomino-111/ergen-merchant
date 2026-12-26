#import "XbrGaodeNaviAmapPlugin.h"
#import <AMapFoundationKit/AMapFoundationKit.h>
#import <AMapLocationKit/AMapLocationKit.h>
#import "AMapFlutterFactory.h"
#import "AMapFlutterStreamManager.h"
#import "XbrGaodeNaviPlugin.h"
#import "XbrGaodeSearchPlugin.h"
#import "XbrGaodeLocationPlugin.h"

@implementation XbrGaodeNaviAmapPlugin{
//    NSObject<FlutterPluginRegistrar>* _registrar;
//    FlutterMethodChannel* _channel;
//    NSMutableDictionary* _mapControllers;
//
    XbrGaodeNaviPlugin* naviPlugin;
    XbrGaodeSearchPlugin* searchPlugin;
    XbrGaodeLocationPlugin* locationPlugin;
}

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar>*)registrar {
  //#### 公共方法注册通道
  FlutterMethodChannel* channel = [FlutterMethodChannel methodChannelWithName:@"xbr_gaode_navi_amap" binaryMessenger:[registrar messenger]];
  XbrGaodeNaviAmapPlugin* instance = [[XbrGaodeNaviAmapPlugin alloc] init];
  [registrar addMethodCallDelegate:instance channel:channel];
  //#### 地图：注册视图控件
  AMapFlutterFactory* aMapFactory = [[AMapFlutterFactory alloc] initWithRegistrar:registrar];
  [registrar registerViewFactory:aMapFactory withId:@"com.yilin.xbr.amap" gestureRecognizersBlockingPolicy: FlutterPlatformViewGestureRecognizersBlockingPolicyWaitUntilTouchesEnded];
  //#### 定位：設置事件通道
  FlutterEventChannel *eventChanel = [FlutterEventChannel eventChannelWithName:@"xbr_gaode_location_stream" binaryMessenger:[registrar messenger]];
  [eventChanel setStreamHandler:[[AMapFlutterStreamManager sharedInstance] streamHandler]];
}

- (void)handleMethodCall:(FlutterMethodCall*)call result:(FlutterResult)result {
    if ([@"updatePrivacyStatement" isEqualToString:call.method]) {
      [self updatePrivacyStatement:call.arguments];
    } else if ([@"setApiKey" isEqualToString:call.method]){
      NSString *apiKey = call.arguments[@"ios"];
      if (apiKey && [apiKey isKindOfClass:[NSString class]]) {
          [AMapServices sharedServices].apiKey = apiKey;
          [[AMapServices sharedServices] setEnableHTTPS:YES];
          result(@YES);
      }else {
          result(@NO);
      }
    }else if ([@"startLocation" isEqualToString:call.method] || [@"stopLocation" isEqualToString:call.method] ||
              [@"setLocationOption" isEqualToString:call.method] ||[@"destroy" isEqualToString:call.method] ||
              [@"getSystemAccuracyAuthorization" isEqualToString:call.method] ){
        if(locationPlugin==nil) locationPlugin = [[XbrGaodeLocationPlugin alloc]init];
        [locationPlugin handleMethodCall:call result:result];
    }else if ([@"keywordsSearch" isEqualToString:call.method] || [@"boundSearch" isEqualToString:call.method]||
              [@"getPOIById" isEqualToString:call.method] ||[@"inputTips" isEqualToString:call.method] ||
              [@"routeSearch" isEqualToString:call.method] ||[@"truckRouteSearch" isEqualToString:call.method] ||
              [@"geocoding" isEqualToString:call.method] ||[@"reGeocoding" isEqualToString:call.method] ){
        if(searchPlugin==nil) searchPlugin = [[XbrGaodeSearchPlugin alloc]init];
        [searchPlugin handleMethodCall:call result:result];
    }else if ([@"startNavi" isEqualToString:call.method]){
        if(naviPlugin==nil) naviPlugin = [[XbrGaodeNaviPlugin alloc]init];
        [naviPlugin handleMethodCall:call result:result];
    }else {
        result(FlutterMethodNotImplemented);
    }
}

- (void)updatePrivacyStatement:(NSDictionary *)arguments {
    if (arguments == nil) return;

    NSNumber *hasContains = arguments[@"hasContains"];
    NSNumber *hasShow = arguments[@"hasShow"];
    NSNumber *hasAgree = arguments[@"hasAgree"];

    // ⚠️ 定位 SDK（AMapLocationManager）与导航 SDK 的隐私合规是**两套独立开关**。
    // AMapLocationKit 2.8.0+ 在 `-[AMapLocationManager init]` 里校验隐私状态：
    // 实例化之前没调过 updatePrivacyShow/updatePrivacyAgree 就直接返回 nil，
    // 而 XbrGaodeLocationPlugin 对 nil 用的是 NSAssert —— NSAssert 在 release 下
    // 不会展开，于是 nil 继续往下走，表现为 EXC_BAD_ACCESS / SIGSEGV 闪退
    //（真机实测：地址编辑页一打开、触发单次定位就崩）。
    // 所以两个 SDK 都必须通知到，且定位那一路要在导航版本闸门之前执行。
    if (hasContains != nil && hasShow != nil) {
        BOOL shown = [hasShow integerValue] != 0;
        BOOL contained = [hasContains integerValue] != 0;
        [AMapLocationManager updatePrivacyShow:(shown ? AMapPrivacyShowStatusDidShow : AMapPrivacyShowStatusNotShow)
                                  privacyInfo:(contained ? AMapPrivacyInfoStatusDidContain : AMapPrivacyInfoStatusNotContain)];
    }
    if (hasAgree != nil) {
        BOOL agreed = [hasAgree integerValue] != 0;
        [AMapLocationManager updatePrivacyAgree:(agreed ? AMapPrivacyAgreeStatusDidAgree : AMapPrivacyAgreeStatusNotAgree)];
    }

    if ((AMapNaviVersionNumber) < 20800) {
        NSLog(@"当前导航SDK版本没有隐私合规接口，请升级导航SDK到2.8.0及以上版本");
        return;
    }
    if (hasContains != nil && hasShow != nil) {
        [[AMapNaviManagerConfig sharedConfig] updatePrivacyShow:[hasShow integerValue] privacyInfo:[hasContains integerValue]];
    }
    if (hasAgree != nil) {
        [[AMapNaviManagerConfig sharedConfig] updatePrivacyAgree:[hasAgree integerValue]];
    }
}



@end
