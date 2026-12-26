import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:xbr_gaode_navi_amap/_core/location_info.dart';
import 'package:xbr_gaode_navi_amap/amap/base/amap_flutter_base.dart';
import 'package:xbr_gaode_navi_amap/location/xbr_location_service.dart';
import 'package:xbr_gaode_navi_amap/search/entity/poi_result.dart';
import 'package:xbr_gaode_navi_amap/search/xbr_search.dart';

/// 地址选点用到的定位/搜索能力。
///
/// 与消费端 `lib/features/address/presentation/pages/utils.dart` 保持同一套规则：
/// 单次定位带重试与 single-flight、周边搜索失败降级逆地理、输入提示补齐省市区。
/// 这里只放纯数据能力，页面不要直接调用 XbrSearch/XbrLocation。
const Duration _kOnceLocationTimeout = Duration(seconds: 30);

Future<LocationInfo>? _locationInFlight;

Future<LocationInfo> execOnceLocationWithRetry() {
  return _shareInFlight(() async {
    try {
      final first = await _attemptOnceLocation();
      if (first.latitude == null || first.longitude == null) {
        return _attemptOnceLocation();
      }
      return first;
    } on TimeoutException {
      return _attemptOnceLocation();
    }
  });
}

Future<LocationInfo> _shareInFlight(Future<LocationInfo> Function() task) {
  final running = _locationInFlight;
  if (running != null) return running;

  final future = task();
  _locationInFlight = future;
  unawaited(future.then<void>(
    (_) => _clearInFlight(future),
    onError: (Object error, StackTrace stackTrace) => _clearInFlight(future),
  ));
  return future;
}

void _clearInFlight(Future<LocationInfo> future) {
  if (identical(_locationInFlight, future)) {
    _locationInFlight = null;
  }
}

Future<LocationInfo> _attemptOnceLocation() async {
  final completer = Completer<LocationInfo>();
  final clientKey = XbrLocation.instance().execOnceLocation(
    callback: (locationInfo) {
      if (!completer.isCompleted) completer.complete(locationInfo);
    },
  );
  try {
    return await completer.future.timeout(_kOnceLocationTimeout);
  } catch (_) {
    // 主动销毁超时的原生 client，避免它继续占着单次定位槽位。
    XbrLocation.instance().cancelOnceLocation(clientKey);
    rethrow;
  }
}

/// 输入提示搜索：一次只发一个请求，插件原生未回包/出错时按空结果处理。
Future<List<Pois>> inputTipsSearch(String searchText) async {
  if (searchText.isEmpty) return const <Pois>[];
  final completer = Completer<List<Pois>>();
  final sub = XbrSearch.inputTips(
    newText: searchText,
    cityLimit: false,
    back: (code, data) {
      if (completer.isCompleted) return;
      try {
        final poisList = data
            .map((tip) => Pois(
                  name: tip.name,
                  address: tip.address,
                  location: tip.location,
                  uid: tip.uid,
                  // inputTips 拿不到省/市，district 是先带回来的唯一区划信息；
                  // 省/市会在选中后由 fillMissingRegion 按坐标反查补齐。
                  district: tip.district,
                ))
            .toList();
        completer.complete(poisList);
      } catch (e) {
        debugPrint('AmapAddress inputTipsSearch parse fail: $e');
        completer.complete(const <Pois>[]);
      }
    },
  );
  // 插件返回 null / FORCED_END 时不会执行 back，不能让界面一直转圈。
  unawaited(sub.catchError((Object e, StackTrace st) {
    debugPrint('AmapAddress inputTipsSearch fail: $e');
    if (!completer.isCompleted) completer.complete(const <Pois>[]);
  }).whenComplete(() {
    // 原生已经正常回调时 completer 已完成，这里只兜底 null/FORCED_END。
    if (!completer.isCompleted) {
      Future<void>.delayed(const Duration(milliseconds: 100), () {
        if (!completer.isCompleted) completer.complete(const <Pois>[]);
      });
    }
  }));
  return completer.future.timeout(
    const Duration(seconds: 15),
    onTimeout: () => const <Pois>[],
  );
}

/// 周边 POI 搜索（limit 是高德单页上限 30）。
///
/// 失败（含原生静默不回包）返回空列表，让调用方降级逆地理编码。
Future<List<Pois>> boundSearch(LatLng latLng) async {
  List<Pois>? pois;
  try {
    await XbrSearch.boundSearch(
      point: latLng,
      page: 1,
      limit: 30,
      back: (code, data) {
        pois = data.pois ?? const <Pois>[];
      },
    ).timeout(const Duration(seconds: 10));
  } on TimeoutException {
    debugPrint('AmapAddress boundSearch timeout, fallback to reGeocoding');
    return const <Pois>[];
  } catch (e) {
    debugPrint('AmapAddress boundSearch fail: $e');
    return const <Pois>[];
  }
  return pois ?? const <Pois>[];
}

/// 逆地理编码（坐标转地址）；失败返回 null，由调用方决定如何提示或降级。
Future<Pois?> reGeocodingSearch(LatLng latLng) async {
  Pois? result;
  try {
    await XbrSearch.reGeocoding(
      point: latLng,
      scope: 300,
      back: (code, data) {
        try {
          final addr = data.regeocodeAddress;
          if (addr != null && addr.formattedAddress != null) {
            result = Pois(
              name: addr.formattedAddress,
              location: latLng,
              province: addr.addressComponent?.province,
              city: addr.addressComponent?.city,
              district: addr.addressComponent?.district,
              address: addr.formattedAddress,
            );
          }
        } catch (e) {
          debugPrint('AmapAddress reGeocoding parse fail: $e');
        }
      },
    ).timeout(const Duration(seconds: 5));
  } on TimeoutException {
    debugPrint('AmapAddress reGeocoding timeout');
    return null;
  } catch (e) {
    debugPrint('AmapAddress reGeocoding fail: $e');
    return null;
  }
  return result;
}

/// 坐标转一个可用于地址表单的 POI：先用带名称的周边 POI，失败退回逆地理。
Future<Pois?> locatePoiAt(LatLng point) async {
  final nearby = await boundSearch(point);
  if (nearby.isNotEmpty) return nearby.first;
  return reGeocodingSearch(point);
}

bool _isBlank(String? value) => value == null || value.trim().isEmpty;

/// 按坐标反查补齐 [Pois] 缺失的省/市/区，只补空字段，不覆盖已有值。
///
/// 输入提示拿不到省/市；反查失败时才退回 [fallback] 的旧区划，避免把已有
/// 区划冲空。整个过程不抛异常，补不齐就保持原样。
Future<Pois> fillMissingRegion(Pois poi, {Pois? fallback}) async {
  if (!_isBlank(poi.province) &&
      !_isBlank(poi.city) &&
      !_isBlank(poi.district)) {
    return poi;
  }

  final regeo =
      poi.location == null ? null : await reGeocodingSearch(poi.location!);
  if (regeo != null) {
    if (_isBlank(poi.province)) poi.province = regeo.province;
    if (_isBlank(poi.city)) poi.city = regeo.city;
    if (_isBlank(poi.district)) poi.district = regeo.district;
    if (_isBlank(poi.name)) poi.name = regeo.name;
    if (_isBlank(poi.address)) poi.address = regeo.address;
  } else if (fallback != null) {
    if (_isBlank(poi.province)) poi.province = fallback.province;
    if (_isBlank(poi.city)) poi.city = fallback.city;
    if (_isBlank(poi.district)) poi.district = fallback.district;
  }

  if (_isBlank(poi.province) || _isBlank(poi.city) || _isBlank(poi.district)) {
    debugPrint(
      'AmapAddress fillMissingRegion still incomplete: '
      'province=${poi.province}, city=${poi.city}, district=${poi.district}, uid=${poi.uid}',
    );
  }
  return poi;
}
