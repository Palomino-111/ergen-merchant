import 'package:flutter/material.dart';
import 'package:xbr_gaode_navi_amap/amap/base/amap_flutter_base.dart';
import 'package:xbr_gaode_navi_amap/search/entity/poi_result.dart';
import 'package:zheergen_merchant_end/common/amap/amap_sdk.dart';
import 'package:zheergen_merchant_end/common/exception/showable_exception.dart';
import 'package:zheergen_merchant_end/common/getx/controller/merchant_controller.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_size.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/container_card.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_bottom_bar.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_button.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_list_row.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_text_field.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/material_symbol.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/toast/toast_utils.dart';
import 'merchant_address_validation.dart';
import 'picker.dart';

/// 编辑店铺地址：地区由高德地图选点得到，详细地址可手动填写。
///
/// 业务规则与消费端新增/编辑收货地址一致：区划、详细地址、有效经纬度必填；
/// 详细地址不裁剪、不限长度，原样保存；搜索选点/使用当前定位会用 POI 名称
/// 覆盖详细地址，拖动地图只在详细地址为空或上次就是 POI 回填时覆盖。
///
/// 写库只走 `update_merchant_address` 数据库函数（见 MerchantController）。
class EditMerchantAddressPage extends StatefulWidget {
  const EditMerchantAddressPage({super.key});

  @override
  State<EditMerchantAddressPage> createState() =>
      _EditMerchantAddressPageState();
}

class _EditMerchantAddressPageState extends State<EditMerchantAddressPage> {
  late final TextEditingController _detailedController;
  Pois? _poi;
  bool _detailedFromPoi = false;
  bool _saving = false;
  late final bool _sdkReady;

  @override
  void initState() {
    super.initState();
    final merchant = MerchantController.to.merchant.value;
    _detailedController = TextEditingController(
      text: merchant?.detailedAddress ?? '',
    );
    if (merchant != null) {
      _poi = Pois(
        province: merchant.province,
        city: merchant.city,
        district: merchant.district,
        name: merchant.detailedAddress,
        address: _joinAddress(
          merchant.province,
          merchant.city,
          merchant.district,
          merchant.detailedAddress,
        ),
        // 老数据可能用 0/0 表示未定位，是否可用统一交给校验函数判断。
        location: LatLng(merchant.longitude, merchant.latitude),
      );
    }
    // initState 里还没有使用定位/地图，只初始化 SDK；地图和定位在选点页才用到。
    _sdkReady = AmapSdk.ensureInitialized();
  }

  @override
  void dispose() {
    _detailedController.dispose();
    super.dispose();
  }

  static String _joinAddress(
    String province,
    String city,
    String district,
    String detail,
  ) {
    return '$province$city$district$detail';
  }

  String get _regionText {
    final poi = _poi;
    if (poi == null) return '';
    return [poi.province, poi.city, poi.district]
        .where((s) => s != null && s.trim().isNotEmpty)
        .map((s) => s!.trim())
        .join(' ');
  }

  /// 传给选点页前做一次深拷贝：选点页补齐区划时会改写 Pois 字段，
  /// 用户取消返回时不能把父页面当前选择也改掉。
  static Pois _copyPoi(Pois poi) {
    return Pois(
      name: poi.name,
      address: poi.address,
      province: poi.province,
      city: poi.city,
      district: poi.district,
      uid: poi.uid,
      location: poi.location,
    );
  }

  Future<void> _pickLocation() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    final current = _poi;
    final result = await Navigator.of(context).push<MerchantAddressPickResult>(
      MaterialPageRoute(
        builder: (_) => MerchantAddressPickerPage(
          initialPoi: current == null ? null : _copyPoi(current),
        ),
      ),
    );
    if (!mounted || result == null) return;

    final poi = result.poi;
    final poiName = poi.name;
    // 与消费端 _onMapDragEnd / _applyPoi 相同：
    // 1. 搜索选点、使用当前定位：无条件用 POI 名回填；
    // 2. 拖动地图：详细地址为空、或上次本来就是 POI 回填时才回填，
    //    用户手动输入的楼栋/门牌号要保留。
    final shouldFillName = result.overwriteDetailName ||
        _detailedController.text.isEmpty ||
        _detailedFromPoi;
    if (shouldFillName && poiName != null && poiName.isNotEmpty) {
      _detailedController.text = poiName;
      _detailedFromPoi = true;
    }
    setState(() => _poi = poi);
  }

  Future<void> _save() async {
    if (_saving) return;
    final current = MerchantController.to.merchant.value;
    if (current == null) {
      showErrorToast('店铺信息还未加载，请稍后重试');
      return;
    }

    final selected = _poi;
    final location = selected?.location;
    final detailedAddress = _detailedController.text;
    final error = MerchantAddressValidation.validate(
      province: selected?.province,
      city: selected?.city,
      district: selected?.district,
      detailedAddress: detailedAddress,
      longitude: location?.longitude,
      latitude: location?.latitude,
    );
    if (error != null) {
      showErrorToast(error);
      return;
    }

    setState(() => _saving = true);
    try {
      await MerchantController.to.updateMerchantAddress(
        province: selected!.province!,
        city: selected.city!,
        district: selected.district!,
        detailedAddress: detailedAddress,
        longitude: location!.longitude,
        latitude: location.latitude,
      );
      if (!mounted) return;
      showSuccessToast('保存成功');
      Navigator.of(context).pop(true);
    } on ShowableException catch (e) {
      if (mounted) showErrorToast(e.message);
    } catch (e, st) {
      print('EditMerchantAddressPage save fail, $e, $st');
      if (mounted) showErrorToast('保存失败，请稍后重试');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      backgroundColor: ErgenColors.canvas,
      extendBody: false,
      extendBodyBehindAppBar: false,
      appBar: const AppBarScaffold(titleString: '编辑店铺地址'),
      body: _sdkReady ? _buildForm() : _buildMissingConfig(),
      bottomNavigationBar: _sdkReady
          ? ErgenBottomBar(
              child: ErgenButton(
                label: '保存地址',
                expand: true,
                isLoading: _saving,
                onPressed: _save,
              ),
            )
          : null,
    );
  }

  Widget _buildForm() {
    final regionText = _regionText;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        ErgenSpacing.page,
        ErgenSpacing.md,
        ErgenSpacing.page,
        ErgenSpacing.xl,
      ),
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ErgenListCard(
            margin: EdgeInsets.zero,
            rows: [
              ErgenListRow(
                icon: 'location_on',
                label: '所在地区',
                value: regionText.isEmpty ? '未选择' : regionText,
                onTap: _saving ? null : _pickLocation,
              ),
            ],
          ),
          const SizedBox(height: ErgenSpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: ErgenSpacing.xxs),
            child: Text(
              '点击所在地区，在地图上搜索或拖动选择店铺位置',
              style: ErgenType.caption.copyWith(
                color: ErgenColors.inkTertiary,
              ),
            ),
          ),
          const SizedBox(height: ErgenSpacing.lg),
          ErgenTextField(
            controller: _detailedController,
            label: '详细地址',
            hintText: '请填写楼栋、楼层、房间号等',
            keyboardType: TextInputType.multiline,
            maxLines: 3,
            minLines: 2,
            textInputAction: TextInputAction.newline,
            enabled: !_saving,
            onChanged: (_) => _detailedFromPoi = false,
          ),
        ],
      ),
    );
  }

  /// 本地没有注入高德 Key 时，不初始化原生 SDK，也不允许保存地址，
  /// 避免把不完整的地址写进数据库。
  Widget _buildMissingConfig() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        ErgenSpacing.page,
        ErgenSpacing.md,
        ErgenSpacing.page,
        ErgenSpacing.xl,
      ),
      child: ContainerCard(
        padding: const EdgeInsets.all(ErgenSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const MaterialSymbol(
                  'location_on',
                  size: ErgenSize.iconMd,
                  color: ErgenColors.inkTertiary,
                ),
                const SizedBox(width: ErgenSpacing.xs),
                Text(
                  '地图能力尚未配置',
                  style: ErgenType.withWeight(ErgenType.body, 600),
                ),
              ],
            ),
            const SizedBox(height: ErgenSpacing.sm),
            Text(
              '当前安装包未读取到高德地图 Key，暂时无法编辑和保存店铺地址。',
              style: ErgenType.bodySmall.copyWith(
                color: ErgenColors.inkSecondary,
              ),
            ),
            const SizedBox(height: ErgenSpacing.xs),
            Text(
              '请在本地 dart_defines.local.json 中填写 AMAP_ANDROID_KEY，'
              '重新以 --dart-define-from-file=dart_defines.local.json 运行应用。',
              style: ErgenType.caption.copyWith(
                color: ErgenColors.inkTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
