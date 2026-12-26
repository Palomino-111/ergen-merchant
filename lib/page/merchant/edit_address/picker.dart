import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:xbr_gaode_navi_amap/_core/location_info.dart';
import 'package:xbr_gaode_navi_amap/amap/base/amap_flutter_base.dart';
import 'package:xbr_gaode_navi_amap/amap/map/amap_flutter_map.dart';
import 'package:xbr_gaode_navi_amap/amap/map/src/types/camera.dart';
import 'package:xbr_gaode_navi_amap/amap/map/src/types/ui.dart';
import 'package:xbr_gaode_navi_amap/search/entity/poi_result.dart';
import 'package:zheergen_merchant_end/common/amap/amap_address_service.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_size.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/container_card.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_button.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_text_field.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/material_symbol.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/toast/toast_utils.dart';
import 'merchant_address_validation.dart';

/// 地图选点的返回值。
///
/// [overwriteDetailName] 区分消费端两种回填语义：搜索选点 / 使用当前定位
/// 会用 POI 名覆盖详细地址；拖动地图只在详细地址为空或上次本来就是 POI
/// 回填时才覆盖，用户手输的楼栋/门牌不会被拖图冲掉。
class MerchantAddressPickResult {
  const MerchantAddressPickResult({
    required this.poi,
    required this.overwriteDetailName,
  });

  final Pois poi;
  final bool overwriteDetailName;
}

/// 全屏高德地图选点页：拖动地图、搜索地址、使用当前定位。
///
/// 业务规则与消费端新增/编辑收货地址的选点流程一致：
/// - 拖动地图松手后先做周边 POI 搜索，失败降级逆地理编码；
/// - 搜索输入提示结果的省/市/区按坐标反查补齐，失败退回上一次选择的区划；
/// - 取不到地址时保留上一次有效选择，不拿失败结果覆盖；
/// - 省/市/区不完整、经纬度为 0 的位置不能确认。
class MerchantAddressPickerPage extends StatefulWidget {
  const MerchantAddressPickerPage({
    super.key,
    this.initialPoi,
    this.initialPosition,
  });

  /// 商家当前地址（用于地图初始位置和已选区划）。
  final Pois? initialPoi;

  /// 商家当前没有地址时，可由外部指定的候选位置（例如设备定位）。
  final LatLng? initialPosition;

  @override
  State<MerchantAddressPickerPage> createState() =>
      _MerchantAddressPickerPageState();
}

class _MerchantAddressPickerPageState extends State<MerchantAddressPickerPage> {
  /// 无任何可用坐标时的初始镜头兜底，与消费端地图选址页一致。
  static const LatLng _fallbackTarget = LatLng(39.993135, 116.474175);

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  Timer? _searchDebounce;

  AMapController? _mapController;
  LatLng? _pendingCameraTarget;
  LatLng? _expectedTarget;
  LatLng? _lastCameraTarget;
  LatLng? _initialPosition;

  Pois? _selected;
  bool _overwriteDetailOnReturn = false;
  bool _pickedManually = false;
  bool _cameraMoving = false;
  bool _locating = false;
  int _dragSeq = 0;

  bool _searchMode = false;
  bool _searchLoading = false;
  bool _nearbyLoading = false;
  int _searchSeq = 0;
  int _nearbySeq = 0;
  bool _selectingSearchResult = false;
  List<Pois> _searchResults = const <Pois>[];
  List<Pois> _nearbyPois = const <Pois>[];
  AppLifecycleListener? _resumeListener;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialPoi;
    _selected = initial;
    final initialLocation = initial?.location;
    _initialPosition = widget.initialPosition ??
        (MerchantAddressValidation.hasUsableCoordinates(
          initialLocation?.longitude,
          initialLocation?.latitude,
        )
            ? initialLocation
            : null);
    _lastCameraTarget = _initialPosition;

    // 新增/没有可用坐标时：进入页面先自动尝试一次定位，行为同消费端新增地址。
    if (_initialPosition == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _locate(applyDetailName: false);
      });
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _resumeListener?.dispose();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  LatLng get _initialTarget => _initialPosition ?? _fallbackTarget;

  bool get _canConfirm {
    final poi = _selected;
    final location = poi?.location;
    return poi != null &&
        MerchantAddressValidation.hasCompleteRegion(
          province: poi.province,
          city: poi.city,
          district: poi.district,
        ) &&
        MerchantAddressValidation.hasUsableCoordinates(
          location?.longitude,
          location?.latitude,
        );
  }

  String _regionText(Pois? poi) {
    if (poi == null) return '';
    return [poi.province, poi.city, poi.district]
        .where((s) => s != null && s.trim().isNotEmpty)
        .map((s) => s!.trim())
        .join(' ');
  }

  // ==================== 地图镜头 ====================

  void _moveCameraTo(LatLng target) {
    _lastCameraTarget = target;
    final controller = _mapController;
    if (controller == null) {
      _pendingCameraTarget = target;
      _expectedTarget = target;
      return;
    }
    _expectedTarget = target;
    unawaited(
      controller
          .moveCamera(
        CameraUpdate.newLatLngZoom(target, 18),
        duration: 300,
      )
          .catchError((Object e, StackTrace st) {
        debugPrint('MerchantAddressPicker moveCamera fail: $e');
      }),
    );
  }

  void _handleCameraMove(CameraPosition position) {
    if (!_cameraMoving && mounted) {
      setState(() => _cameraMoving = true);
    }
  }

  Future<void> _handleCameraMoveEnd(CameraPosition cameraPosition) async {
    if (!mounted) return;
    final wasMoving = _cameraMoving;
    if (wasMoving) setState(() => _cameraMoving = false);
    final target = cameraPosition.target;
    _lastCameraTarget = target;

    final expected = _expectedTarget;
    if (expected != null && _distanceMeters(target, expected) < 1) {
      // 程序移动到位：消费掉预期，避免把选中结果又反查覆盖一遍。
      _expectedTarget = null;
      return;
    }
    _expectedTarget = null;
    // 地图刚创建时可能补发一次初始 moveEnd，没有 onCameraMove 不算用户拖动。
    if (!wasMoving) return;
    await _onMapDragEnd(target);
  }

  /// 用户拖动地图松手：反查镜头中心周边 POI，失败降级逆地理。
  Future<void> _onMapDragEnd(LatLng target) async {
    final seq = ++_dragSeq;
    _pickedManually = true;
    _lastCameraTarget = target;

    final located = await locatePoiAt(target);
    if (!mounted || seq != _dragSeq) return;
    if (located == null) {
      // 不拿失败结果覆盖上一次有效选择。
      showTextToast('没取到该位置的地址，请稍后再试');
      return;
    }
    located.location ??= target;
    final filled = await fillMissingRegion(located);
    if (!mounted || seq != _dragSeq) return;

    final regionComplete = MerchantAddressValidation.hasCompleteRegion(
      province: filled.province,
      city: filled.city,
      district: filled.district,
    );
    setState(() {
      _selected = filled;
      _overwriteDetailOnReturn = false;
    });
    if (!regionComplete) {
      showTextToast('没查到该地点的省/市/区，请换个点再试');
    }
    if (_searchMode && _searchController.text.trim().isEmpty) {
      _loadNearby();
    }
  }

  // ==================== 定位与权限 ====================

  Future<void> _locate({required bool applyDetailName}) async {
    if (_locating || !mounted) return;
    if (applyDetailName) _pickedManually = true;
    setState(() => _locating = true);
    try {
      var status = await Permission.location.status;
      if (!mounted) return;

      if (status.isDenied) {
        final result = await Permission.location.request();
        if (!mounted) return;
        if (!result.isGranted) {
          if (result.isPermanentlyDenied) {
            showTextToast('定位权限已关闭，请到系统设置里允许后返回');
            _watchPermissionOnResume();
            await openAppSettings();
          } else {
            showTextToast('未开启定位权限，无法自动获取当前位置');
          }
          return;
        }
        status = result;
      }

      if (status.isPermanentlyDenied) {
        showTextToast('定位权限已关闭，请到系统设置里允许后返回');
        _watchPermissionOnResume();
        await openAppSettings();
        return;
      }
      if (!status.isGranted) {
        showTextToast('当前设备不允许定位，请手动选择地址');
        return;
      }

      LocationInfo locationInfo;
      try {
        locationInfo = await execOnceLocationWithRetry();
      } on TimeoutException {
        if (mounted) {
          showTextToast('定位超时，请到室外或检查定位权限后重试');
        }
        return;
      } catch (e, st) {
        debugPrint('MerchantAddressPicker locate fail: $e, $st');
        if (mounted) showTextToast('定位失败，请检查定位权限');
        return;
      }
      if (!mounted) return;

      final latitude = locationInfo.latitude;
      final longitude = locationInfo.longitude;
      if (latitude == null || longitude == null) {
        showTextToast('定位失败，请检查定位权限或到室外再试');
        return;
      }

      final located = await locatePoiAt(LatLng(latitude, longitude));
      if (!mounted) return;
      if (located == null) {
        showTextToast('没取到当前位置的地址，请手动选择');
        return;
      }
      located.location ??= LatLng(latitude, longitude);
      final filled = await fillMissingRegion(located);
      if (!mounted) return;

      // 用户已经手动拖图/搜索选过点：晚到的定位结果不再改写选择。
      if (!applyDetailName && _pickedManually) return;

      final regionComplete = MerchantAddressValidation.hasCompleteRegion(
        province: filled.province,
        city: filled.city,
        district: filled.district,
      );
      if (!applyDetailName) {
        // 自动定位不填详细地址，只把地图落到当前位置，与消费端 refreshLocation 一致。
      }
      ++_dragSeq;
      setState(() {
        _selected = filled;
        _overwriteDetailOnReturn = applyDetailName;
        _lastCameraTarget = filled.location ?? LatLng(latitude, longitude);
        if (applyDetailName) _pickedManually = true;
      });
      if (_searchMode && _searchController.text.trim().isEmpty) {
        _loadNearby();
      }
      if (!regionComplete) {
        showTextToast('没查到该地点的省/市/区，请换个点再试');
      }
      final location = filled.location ?? LatLng(latitude, longitude);
      _moveCameraTo(location);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  /// 从系统设置回前台后，仅在权限已经放开时自动重试一次定位；
  /// 仍未放开则不重复弹设置页，避免来回循环。
  void _watchPermissionOnResume() {
    _resumeListener?.dispose();
    _resumeListener = AppLifecycleListener(
      onResume: () async {
        _resumeListener?.dispose();
        _resumeListener = null;
        if (!mounted) return;
        final status = await Permission.location.status;
        if (!mounted) return;
        if (status.isGranted) {
          _locate(applyDetailName: false);
        }
      },
    );
  }

  // ==================== 搜索 ====================

  void _enterSearch() {
    if (_searchMode) return;
    setState(() => _searchMode = true);
    _loadNearby();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocus.requestFocus();
    });
  }

  void _exitSearch() {
    _searchDebounce?.cancel();
    _searchSeq++;
    _searchFocus.unfocus();
    _searchController.clear();
    if (!mounted) return;
    setState(() {
      _searchMode = false;
      _searchResults = const <Pois>[];
      _searchLoading = false;
    });
  }

  Future<void> _loadNearby() async {
    final reference = _selected?.location ?? _lastCameraTarget;
    if (reference == null ||
        !MerchantAddressValidation.hasUsableCoordinates(
          reference.longitude,
          reference.latitude,
        )) {
      if (mounted) {
        setState(() {
          _nearbyLoading = false;
          _nearbyPois = const <Pois>[];
        });
      }
      return;
    }
    final seq = ++_nearbySeq;
    setState(() => _nearbyLoading = true);
    final pois = await boundSearch(reference);
    if (!mounted || seq != _nearbySeq) return;
    setState(() {
      _nearbyLoading = false;
      _nearbyPois = pois;
    });
  }

  void _onSearchChanged(String value) {
    setState(() {}); // 刷新清空按钮
    _searchDebounce?.cancel();
    final keyword = value.trim();
    if (keyword.isEmpty) {
      _searchSeq++;
      setState(() {
        _searchResults = const <Pois>[];
        _searchLoading = false;
      });
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      _runSearch(keyword);
    });
  }

  Future<void> _runSearch(String keyword) async {
    final seq = ++_searchSeq;
    setState(() => _searchLoading = true);
    final results = await inputTipsSearch(keyword);
    if (!mounted || seq != _searchSeq) return;
    setState(() {
      _searchLoading = false;
      _searchResults = results;
    });
  }

  void _clearSearchText() {
    _searchDebounce?.cancel();
    _searchSeq++;
    _searchController.clear();
    setState(() {
      _searchResults = const <Pois>[];
      _searchLoading = false;
    });
    _searchFocus.requestFocus();
  }

  /// 选中搜索结果：先补齐区划 → 设为当前选择 → 镜头飞过去 → 回地图态。
  Future<void> _selectSearchResult(Pois poi) async {
    if (_selectingSearchResult) return;
    _selectingSearchResult = true;
    _pickedManually = true;
    _dragSeq++;
    try {
      final previousPoi = _selected;
      // inputTips 结果一般不带省/市，先按坐标反查补齐，失败退回旧区划。
      final filled = await fillMissingRegion(poi, fallback: previousPoi);
      if (!mounted) return;
      final missingRegion = !MerchantAddressValidation.hasCompleteRegion(
        province: filled.province,
        city: filled.city,
        district: filled.district,
      );
      if (missingRegion) {
        showTextToast('没查到该地点的省/市/区，请换个点再试');
      }
      final location = filled.location;
      setState(() {
        _selected = filled;
        _overwriteDetailOnReturn = true;
      });
      if (location != null &&
          MerchantAddressValidation.hasUsableCoordinates(
            location.longitude,
            location.latitude,
          )) {
        _moveCameraTo(location);
      }
      _exitSearch();
    } finally {
      _selectingSearchResult = false;
    }
  }

  // ==================== 确认 ====================

  void _confirm() {
    final poi = _selected;
    if (poi == null || !_canConfirm) return;
    Navigator.of(context).pop(
      MerchantAddressPickResult(
        poi: poi,
        overwriteDetailName: _overwriteDetailOnReturn,
      ),
    );
  }

  // ==================== UI ====================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_searchMode,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _searchMode) _exitSearch();
      },
      child: PageScaffold(
        backgroundColor: ErgenColors.canvas,
        extendBody: false,
        extendBodyBehindAppBar: false,
        appBar: const AppBarScaffold(titleString: '选择店铺位置'),
        body: Stack(
          children: [
            Positioned.fill(
              child: AMapWidget(
                initialCameraPosition: CameraPosition(
                  target: _initialTarget,
                  zoom: _initialPosition == null ? 15 : 17,
                ),
                mapType: theme.brightness == Brightness.dark
                    ? MapType.night
                    : MapType.normal,
                rotateGesturesEnabled: false,
                onMapCreated: (controller) {
                  _mapController = controller;
                  final pending = _pendingCameraTarget;
                  if (pending != null) {
                    _pendingCameraTarget = null;
                    _moveCameraTo(pending);
                  }
                },
                onCameraMove: _handleCameraMove,
                onCameraMoveEnd: _handleCameraMoveEnd,
              ),
            ),
            if (!_searchMode) ...[
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: MaterialSymbol(
                    'location_on',
                    color: ErgenColors.brandInk.withValues(
                      alpha: _cameraMoving ? 0.4 : 1.0,
                    ),
                    size: ErgenSize.iconLg,
                  ),
                ),
              ),
              Positioned(
                left: ErgenSpacing.sm,
                right: ErgenSpacing.sm,
                top: ErgenSpacing.sm,
                child: _buildInactiveSearchBar(),
              ),
              Positioned(
                left: ErgenSpacing.sm,
                right: ErgenSpacing.sm,
                bottom: ErgenSpacing.sm,
                child: _buildBottomPanel(),
              ),
            ],
            if (_searchMode)
              Positioned.fill(
                child: ColoredBox(
                  color: ErgenColors.canvas,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          ErgenSpacing.xs,
                          ErgenSpacing.sm,
                          ErgenSpacing.page,
                          0,
                        ),
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: _exitSearch,
                              behavior: HitTestBehavior.opaque,
                              child: const SizedBox(
                                width: ErgenSize.iconButton,
                                height: ErgenSize.iconButton,
                                child: Center(
                                  child: MaterialSymbol(
                                    'arrow_back_ios_new',
                                    size: ErgenSize.iconXs,
                                    color: ErgenColors.ink,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: ErgenSpacing.xxs),
                            Expanded(child: _buildActiveSearchBar()),
                          ],
                        ),
                      ),
                      Expanded(child: _buildSearchResults()),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInactiveSearchBar() {
    return GestureDetector(
      onTap: _enterSearch,
      behavior: HitTestBehavior.opaque,
      child: ContainerCard(
        padding: const EdgeInsets.symmetric(
          horizontal: ErgenSpacing.md,
          vertical: 14,
        ),
        borderRadius: BorderRadius.circular(ErgenRadius.lg),
        child: Row(
          children: [
            const MaterialSymbol(
              'search',
              size: ErgenSize.iconXs,
              color: ErgenColors.inkFaint,
            ),
            const SizedBox(width: ErgenSpacing.xs),
            Text(
              '搜索地址，更快填写',
              style: ErgenType.bodySmall.copyWith(
                color: ErgenColors.inkTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomPanel() {
    final regionText = _regionText(_selected);
    final name = _selected?.name?.trim() ?? '';
    final address = _selected?.address?.trim() ?? '';
    return ContainerCard(
      padding: const EdgeInsets.all(ErgenSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            regionText.isEmpty ? '拖动地图，精准定位店铺位置' : regionText,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ErgenType.labelMd.copyWith(color: ErgenColors.inkSecondary),
          ),
          if (name.isNotEmpty) ...[
            const SizedBox(height: ErgenSpacing.xxs),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ErgenType.withWeight(ErgenType.body, 600),
            ),
          ],
          if (address.isNotEmpty && address != name) ...[
            const SizedBox(height: ErgenSpacing.xxs),
            Text(
              address,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ErgenType.caption.copyWith(color: ErgenColors.inkTertiary),
            ),
          ],
          const SizedBox(height: ErgenSpacing.md),
          Row(
            children: [
              Expanded(
                child: ErgenButton(
                  label: '使用当前定位',
                  variant: ErgenButtonVariant.secondary,
                  isLoading: _locating,
                  onPressed:
                      _locating ? null : () => _locate(applyDetailName: true),
                ),
              ),
              const SizedBox(width: ErgenSpacing.sm),
              Expanded(
                child: ErgenButton(
                  label: '确认位置',
                  onPressed: _canConfirm && !_locating ? _confirm : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActiveSearchBar() {
    final query = _searchController.text.trim();
    return ErgenTextField(
      controller: _searchController,
      focusNode: _searchFocus,
      hintText: '搜索地址，更快填写',
      autofocus: true,
      textInputAction: TextInputAction.search,
      onChanged: _onSearchChanged,
      suffix: query.isEmpty
          ? null
          : GestureDetector(
              onTap: _clearSearchText,
              behavior: HitTestBehavior.opaque,
              child: const SizedBox(
                width: 32,
                height: 40,
                child: Center(
                  child: MaterialSymbol(
                    'close',
                    size: ErgenSize.iconXs,
                    color: ErgenColors.inkFaint,
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildSearchResults() {
    final query = _searchController.text.trim();
    final isNearby = query.isEmpty;
    final loading = isNearby ? _nearbyLoading : _searchLoading;
    final pois = isNearby ? _nearbyPois : _searchResults;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            ErgenSpacing.lg,
            ErgenSpacing.lg,
            ErgenSpacing.lg,
            ErgenSpacing.xs,
          ),
          child: Text(
            isNearby ? '附近地址' : '搜索结果',
            style: ErgenType.headlineSm,
          ),
        ),
        Expanded(
          child: loading
              ? Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        ErgenColors.brandInk,
                      ),
                    ),
                  ),
                )
              : pois.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(ErgenSpacing.lg),
                      child: Text(
                        isNearby ? '暂无附近地址，试试搜索' : '未找到相关地点，换个关键词试试',
                        style: ErgenType.bodySmall.copyWith(
                          color: ErgenColors.inkTertiary,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        ErgenSpacing.page,
                        ErgenSpacing.xs,
                        ErgenSpacing.page,
                        ErgenSpacing.xl,
                      ),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      itemCount: pois.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: ErgenSpacing.xs),
                      itemBuilder: (context, index) =>
                          _buildPoiItem(pois[index]),
                    ),
        ),
      ],
    );
  }

  Widget _buildPoiItem(Pois poi) {
    final name = poi.name ?? '未命名地点';
    final address = poi.address ?? '';
    return Material(
      color: ErgenColors.surfacePrimary,
      borderRadius: BorderRadius.circular(ErgenRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _selectSearchResult(poi),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: ErgenSpacing.md,
            vertical: ErgenSpacing.sm,
          ),
          child: Row(
            children: [
              const MaterialSymbol(
                'location_on',
                size: ErgenSize.iconMd,
                color: ErgenColors.inkTertiary,
              ),
              const SizedBox(width: ErgenSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ErgenType.withWeight(ErgenType.body, 600),
                    ),
                    if (address.isNotEmpty && address != name) ...[
                      const SizedBox(height: 2),
                      Text(
                        address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ErgenType.bodySmall.copyWith(
                          color: ErgenColors.inkTertiary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== 小工具 ====================

  static double _distanceMeters(LatLng a, LatLng b) {
    const earthRadius = 6371000.0;
    const rad = math.pi / 180;
    final dLat = (b.latitude - a.latitude) * rad;
    final dLng = (b.longitude - a.longitude) * rad;
    final lat1 = a.latitude * rad;
    final lat2 = b.latitude * rad;
    final h = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return 2 * earthRadius * math.asin(math.sqrt(h));
  }
}
