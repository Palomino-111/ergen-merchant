import 'dart:async';

import '../_core/location_info.dart';
import '../_core/location_option.dart';
import 'gaode_location.dart';

typedef LocationCallback = Function(LocationInfo locationInfo);

enum PsMode { high, middle, low }

class XbrLocation {
  ///工厂对象
  LocationInfo? currentLocation;
  String? fullAccuracyPurposeKey;

  XbrLocation({this.fullAccuracyPurposeKey});

  static XbrLocation? _instance;

  static XbrLocation instance() {
    _instance ??= XbrLocation();
    return _instance!;
  }

  Map<String, GaodeLocation> clientMap = <String, GaodeLocation>{};
  GaodeLocation? backgroundGaodeLocation;

  /// 单次定位的 key 序号，保证每个 clientKey 唯一（见 [execOnceLocation]）。
  int _onceLocationSeq = 0;

  ///开始定位
  //优化 多线程回调 clientName 多个地方同时使用后台定位，这里可以同时返回多个回调通道
  void startTimeLocation(
      {String clientKey = "singleTimeLocation",
      int interval = 2000,
      double distance = -1,
      AMapLocationMode locationMode = AMapLocationMode.Hight_Accuracy,
      DesiredAccuracy desiredAccuracy = DesiredAccuracy.Best,
      required LocationCallback callback}) {
    //注意：定位已经在启动，不摧毁不要反复执行
    if (!clientMap.containsKey(clientKey)) {
      GaodeLocation? location = GaodeLocation(backgroundService: false);
      //监听定位返回
      location.onLocationChanged().listen((Map<String, Object> result) {
        currentLocation = LocationInfo.fromJson(result);
        callback(currentLocation!);
      });
      clientMap[clientKey] = location;
    }
    LocationOption locationOption = LocationOption(
      onceLocation: false,
      locationInterval: interval,
      distanceFilter: distance,
      locationMode: locationMode,
      desiredAccuracy: desiredAccuracy,
      sensorEnable: true,
    );
    //适配ios14及以上 精准定位权限
    locationOption.fullAccuracyPurposeKey = fullAccuracyPurposeKey ?? "purposeKey";
    clientMap[clientKey]?.setLocationOption(locationOption);
    clientMap[clientKey]?.startLocation();
  }

  ///开启后台进程定位
  void startBackgroundLocation(
      {int interval = 2000,
      double distance = -1,
      AMapLocationMode locationMode = AMapLocationMode.Hight_Accuracy,
      DesiredAccuracy desiredAccuracy = DesiredAccuracy.Best,
      required LocationCallback callback}) {
    if (backgroundGaodeLocation == null) {
      GaodeLocation? location = GaodeLocation(backgroundService: true);
      location.onLocationChanged().listen((Map<String, Object> result) {
        currentLocation = LocationInfo.fromJson(result);
        callback(currentLocation!);
      });
      backgroundGaodeLocation = location;
    }
    clientMap["xbr_background_time_location"] = backgroundGaodeLocation!;
    LocationOption locationOption = LocationOption(
      onceLocation: false,
      locationInterval: interval,
      distanceFilter: distance,
      locationMode: locationMode,
      desiredAccuracy: desiredAccuracy,
      sensorEnable: true,
    );
    //适配ios14及以上 精准定位权限
    locationOption.fullAccuracyPurposeKey = fullAccuracyPurposeKey ?? "purposeKey";
    backgroundGaodeLocation?.setLocationOption(locationOption);
    backgroundGaodeLocation?.startLocation();
  }

  ///摧毁后台进程定位
  void destroyBackgroundLocation() {
    destroyLocation(clientKey: "xbr_background_time_location");
    backgroundGaodeLocation = null;
  }

  ///摧毁持续定位
  void destroyLocation({required String clientKey}) {
    //地图上开启定位（持续定位）必须跟随销毁，否则UI显示时会报错
    if (clientMap.containsKey(clientKey)) {
      clientMap[clientKey]?.stopLocation();
      clientMap[clientKey]?.destroy();
      currentLocation = null;
      clientMap.remove(clientKey);
    }
  }

  ///获取一次定位，返回本次请求的 clientKey。
  ///
  /// 每次调用都新建一个独立的 [GaodeLocation]（唯一 clientKey），回调后立即
  /// 销毁，调用方超时放弃时用 [cancelOnceLocation] 清理。
  ///
  /// 旧实现固定用 `"onceLocation"` 做 key：Dart 侧先超时（原生仍在定位）时，
  /// client 会被留在 [clientMap] 里，下次调用 `containsKey` 命中就不再挂新
  /// listener，而新请求的回调永远等不到 —— 表现就是「新增地址页一直定位失败」，
  /// 直到原生迟到的回调触发旧 listener 把 client 销毁才恢复。
  String execOnceLocation({
    AMapLocationMode locationMode = AMapLocationMode.Hight_Accuracy,
    DesiredAccuracy desiredAccuracy = DesiredAccuracy.Best,
    required LocationCallback callback,
  }) {
    final String clientKey =
        'onceLocation_${DateTime.now().microsecondsSinceEpoch}_${_onceLocationSeq++}';
    final GaodeLocation location = GaodeLocation();
    clientMap[clientKey] = location;

    StreamSubscription<Map<String, Object>>? subscription;
    // 单次定位也可能回调多次（网络定位先回、GPS 后回），保证 callback 与
    // destroy 只执行一次。
    bool finished = false;

    void finish(LocationInfo locationInfo) {
      if (finished) return;
      finished = true;
      subscription?.cancel();
      subscription = null;
      destroyLocation(clientKey: clientKey);
      callback(locationInfo);
    }

    //监听定位返回
    subscription =
        location.onLocationChanged().listen((Map<String, Object> result) {
      finish(LocationInfo.fromJson(result));
    });

    LocationOption option = LocationOption(
      onceLocation: true,
      locationMode: locationMode,
      desiredAccuracy: desiredAccuracy,
    );
    //适配ios14及以上 精准定位权限
    option.fullAccuracyPurposeKey = fullAccuracyPurposeKey ?? "purposeKey";
    location.setLocationOption(option);
    location.startLocation();
    return clientKey;
  }

  /// 取消一次 [execOnceLocation]（调用方超时/放弃结果时用返回值清理）。
  ///
  /// key 不存在时什么也不做，可重复调用。
  void cancelOnceLocation(String clientKey) {
    destroyLocation(clientKey: clientKey);
  }
}
