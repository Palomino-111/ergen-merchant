import 'dart:async';

import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zheergen_merchant_end/common/models/withdrawal_account.dart';
import '../../../main.dart';
import '../../exception/showable_exception.dart';
import '../../hive_names.dart';
import '../../models/funds.dart';
import '../../models/merchant.dart';
import '../../utility/network.dart';
import 'account_controller.dart';
import 'meal_delivery_order_controller/realtime_controller.dart';

class MerchantController extends GetxController {
  static MerchantController get to => Get.find();
  Rxn<Merchant> merchant = Rxn();
  RxList<WithdrawalAccount> withdrawalAccountList = RxList();
  Rxn<Funds> funds = Rxn();

  /// 正在进行中的店铺信息请求。
  ///
  /// 鉴权回调、订单首屏刷新可能同时发现「还没有店铺信息」，
  /// 同一账号共用一次请求，避免重复拉取，也避免其中一个还没回来
  /// 另一个就当作失败。
  Future<void>? _fetchMerchantFuture;
  String? _fetchMerchantUserId;

  String? get _currentUserId => supabase.auth.currentUser?.id;

  bool get isSignedIn => _currentUserId != null;

  /// 返回当前店铺；已登录但店铺信息还没加载完时会先等它加载好。
  ///
  /// 返回 null 只表示「现在没有可用的店铺」：可能是未登录，也可能是
  /// 已登录但账号还没有店铺记录（例如新账号）。调用方可用 [isSignedIn]
  /// 区分这两种情况，不要一律当作未登录。
  Future<Merchant?> ensureMerchant() async {
    if (merchant.value != null) return merchant.value;
    if (_currentUserId == null) return null;
    await fetchMerchant();
    return merchant.value;
  }

  /**
   * 账号授权状态改变，商家信息也要跟着变化
   */
  Future<void> onAuthStateChange(
    AuthState authState,
  ) async {
    // 商家信息更新
    if (AccountController.to.user.value == null) {
      // 退出登录或者其它导致用户账号无法使用的情况，需要清除商家信息
      clear();
      // 实时订阅也必须断掉，否则会继续用上一个账号的身份收推送
      MealDeliveryOrderRealtimeController.to.stop();
    } else {
      if (authState.event == AuthChangeEvent.signedIn) {
        // 登录时需要强制从服务器获取最新的商家信息
        await fetchMerchant();
      } else {
        // 其它非登录情况优先从缓存中获取商家信息
        if (merchant.value == null) {
          // 优先从缓存获取商家信息，没有的情况下再去服务器获取
          Map? cachedMerchantJson =
              Hive.box(HiveNames.settings).get('merchant');
          if (cachedMerchantJson != null) {
            merchant.value = Merchant.fromJson(cachedMerchantJson);
          } else {
            await fetchMerchant();
          }
        }
      }
      // 商家信息就绪之后才能订阅——服务端的过滤条件就是 merchant_id。
      // 放在这里而不是登录页，是为了把「冷启动时商家信息来自缓存」这条路径
      // 也覆盖上：那种情况不会触发 signedIn，但同样需要订阅。
      // start 对同一个 merchantId 是幂等的，不会重复建连。
      final String? merchantId = merchant.value?.id;
      if (merchantId != null) {
        MealDeliveryOrderRealtimeController.to.start(merchantId);
      }
    }
  }

  /**
   * 获取店铺信息
   */
  Future<void> fetchMerchant() {
    final userId = _currentUserId;
    if (userId == null) {
      return Future.error(ShowableException('用户未登录'));
    }
    final inFlight = _fetchMerchantFuture;
    if (inFlight != null && _fetchMerchantUserId == userId) {
      return inFlight;
    }
    late final Future<void> future;
    future = _loadMerchant(userId).whenComplete(() {
      if (identical(_fetchMerchantFuture, future)) {
        _fetchMerchantFuture = null;
        _fetchMerchantUserId = null;
      }
    });
    _fetchMerchantFuture = future;
    _fetchMerchantUserId = userId;
    return future;
  }

  Future<void> _loadMerchant(String userId) async {
    try {
      final response = await withNetworkTimeout(
        supabase.from('merchant').select().eq('user_id', userId).maybeSingle(),
      );
      // 请求期间退出或切换了账号，不能把上一个账号的结果写回来。
      if (_currentUserId != userId) return;
      if (response == null) {
        // 已登录但还没有店铺记录：新账号没有店铺/订单是正常状态，
        // 不应抛错让订单列表误报成「未登录」。清掉旧缓存，之后刷新
        // 仍可重新拉到新开通的店铺。
        merchant.value = null;
        Hive.box(HiveNames.settings).put('merchant', null);
        return;
      }
      final merchantData = Merchant.fromJson(response);
      merchant.value = merchantData;
      // 更好的方式是写Hive Adapter（可以用Hive提供的工具自动生成），这里为了方便，先直接存JSON
      // 缓存merchant
      Hive.box(HiveNames.settings).put('merchant', merchantData.toJson());
    } on TimeoutException catch (e) {
      print("fetchMerchant, timeout, $e");
      throw ShowableException(networkErrorMessage(e));
    } catch (e, st) {
      print("fetchMerchant, fail, $e, $st");
      throw ShowableException('获取店铺信息失败，未知错误！');
    }
  }

  /// 修改店铺名称和联系电话。
  ///
  /// 只通过 [update_merchant_profile] 数据库函数更新，不直接 update merchant 表：
  /// 该表的 RLS 是按行的，直连 update 挡不住顺手改地址、经纬度等其它列。
  /// 函数内只写 name / phone / updated_at，并且只改 auth.uid() 对应的那一行。
  ///
  /// 成功后用函数返回的整行更新内存与 Hive 缓存；抛 [ShowableException] 时
  /// message 可直接展示给用户。
  Future<void> updateMerchantProfile({
    required String name,
    required String phone,
  }) async {
    if (merchant.value == null) {
      throw ShowableException('店铺信息还未加载，请稍后重试');
    }
    final userId = _currentUserId;
    if (userId == null) throw ShowableException('用户未登录');

    try {
      final response = await withNetworkTimeout(
        supabase.rpc(
          'update_merchant_profile',
          params: {'p_name': name, 'p_phone': phone},
        ),
      );
      // 请求期间退出或切换了账号，不能把上一个账号的结果写回来。
      if (_currentUserId != userId) {
        throw ShowableException('登录状态已变化，请重新操作');
      }

      final data = _extractMerchantRow(response);
      if (data == null) {
        // 理论上函数要么返回整行、要么抛错；没拿到行就回退重新拉取，
        // 保证页面最终展示的是服务端的真实数据。
        await fetchMerchant();
        return;
      }
      final updated = Merchant.fromJson(data);
      merchant.value = updated;
      Hive.box(HiveNames.settings).put('merchant', updated.toJson());
    } on TimeoutException catch (e) {
      print("updateMerchantProfile, timeout, $e");
      throw ShowableException(networkErrorMessage(e));
    } on PostgrestException catch (e) {
      print(
        "updateMerchantProfile, fail, code=${e.code}, message=${e.message}, details=${e.details}",
      );
      throw ShowableException(_merchantSaveErrorMessage(e));
    } on ShowableException {
      rethrow;
    } catch (e, st) {
      print("updateMerchantProfile, fail, $e, $st");
      throw ShowableException('保存失败，请稍后重试');
    }
  }

  /// 修改店铺地址（含省市区、详细地址和地图选点经纬度）。
  ///
  /// 与 [updateMerchantProfile] 一样只调数据库函数，不直接 update merchant 表。
  /// 函数内只写地址相关列、position_source、updated_at，且只改 auth.uid()
  /// 对应的那一行；成功后用返回的整行刷新内存与 Hive 缓存。
  Future<void> updateMerchantAddress({
    required String province,
    required String city,
    required String district,
    required String detailedAddress,
    required double longitude,
    required double latitude,
  }) async {
    if (merchant.value == null) {
      throw ShowableException('店铺信息还未加载，请稍后重试');
    }
    final userId = _currentUserId;
    if (userId == null) throw ShowableException('用户未登录');

    try {
      final response = await withNetworkTimeout(
        supabase.rpc(
          'update_merchant_address',
          params: {
            'p_province': province,
            'p_city': city,
            'p_district': district,
            'p_detailed_address': detailedAddress,
            'p_longitude': longitude,
            'p_latitude': latitude,
          },
        ),
      );
      // 请求期间退出或切换了账号，不能把上一个账号的结果写回来。
      if (_currentUserId != userId) {
        throw ShowableException('登录状态已变化，请重新操作');
      }

      final data = _extractMerchantRow(response);
      if (data == null) {
        // 理论上函数要么返回整行、要么抛错；没拿到行就回退重新拉取，
        // 保证页面最终展示的是服务端的真实数据。
        await fetchMerchant();
        return;
      }
      final updated = Merchant.fromJson(data);
      merchant.value = updated;
      Hive.box(HiveNames.settings).put('merchant', updated.toJson());
    } on TimeoutException catch (e) {
      print("updateMerchantAddress, timeout, $e");
      throw ShowableException(networkErrorMessage(e));
    } on PostgrestException catch (e) {
      print(
        "updateMerchantAddress, fail, code=${e.code}, message=${e.message}, details=${e.details}",
      );
      throw ShowableException(_merchantSaveErrorMessage(e));
    } on ShowableException {
      rethrow;
    } catch (e, st) {
      print("updateMerchantAddress, fail, $e, $st");
      throw ShowableException('保存失败，请稍后重试');
    }
  }

  /// RPC 返回的整行可能是对象，也可能是只含一行的数组，两种都兼容。
  Map<String, dynamic>? _extractMerchantRow(Object? response) {
    if (response is Map) {
      return Map<String, dynamic>.from(response);
    }
    if (response is List && response.isNotEmpty && response.first is Map) {
      return Map<String, dynamic>.from(response.first as Map);
    }
    return null;
  }

  /// 数据库函数里主动抛出的中文校验提示直接展示；其余错误不透出英文原文。
  String _merchantSaveErrorMessage(PostgrestException error) {
    final code = error.code;
    if (code == '22023' || code == 'P0002' || code == '28000') {
      final message = error.message.trim();
      if (message.isNotEmpty) return message;
    }
    if (code == 'PGRST202' || code == '42883') {
      // 线上还没执行对应的 documents/supabase/merchant_*_update.sql。
      return '保存失败：服务暂未就绪，请稍后重试';
    }
    if (code == '42501') {
      return '保存失败：当前账号没有修改店铺的权限';
    }
    return '保存失败，请稍后重试';
  }

  /**
   * 获取提现账号列表
   */
  Future<void> fetchWithdrawalAccountList() async {
    try {
      final merchantId = merchant.value?.id;
      if (merchantId == null) throw ShowableException('店铺ID不存在');

      final response = await supabase
          .from('merchant_withdrawal_account')
          .select()
          .eq('merchant_id', merchantId)
          .order('updated_at', ascending: false);
      final result = response.map((e) => WithdrawalAccount.fromJson(e));
      withdrawalAccountList.assignAll(result);
    } catch (e, st) {
      print("fetchWithdrawalAccountList, fail, $e, $st");
      throw ShowableException('获取提现账号失败，未知错误！');
    }
  }

  /**
   * 添加提现账号
   */
  Future<void> addWithdrawalAccount(WithdrawalAccount withdrawalAccount) async {
    final merchantId = merchant.value?.id;
    if (merchantId == null) throw ShowableException('店铺ID不存在');
    try {
      await supabase
          .from('merchant_withdrawal_account')
          .insert(withdrawalAccount.toJson());
      // TODO 没必要手动拉取，只要监听数据库改变就行
      await fetchWithdrawalAccountList();
    } catch (e, st) {
      print("addWithdrawalAccount, fail, $e, $st");
      throw ShowableException('添加失败，未知错误！');
    }
  }

  Future<void> updateWithdrawalAccount(
    WithdrawalAccount withdrawalAccount,
  ) async {
    final withdrawalAccountId = withdrawalAccount.id;
    if (withdrawalAccountId == null) throw ShowableException('提现账号ID不存在');

    if (withdrawalAccount.isDefault) {
      await _cancelOldDefault(withdrawalAccount.merchantId);
    }

    try {
      await supabase
          .from('merchant_withdrawal_account')
          .update(withdrawalAccount.toJson())
          .eq("merchant_id", withdrawalAccount.merchantId)
          .eq("id", withdrawalAccountId);
      // TODO 没必要手动拉取，只要监听数据库改变就行
      await fetchWithdrawalAccountList();
    } catch (e, st) {
      print("updateWithdrawalAccount, fail, $e, $st");
      throw ShowableException('更新失败，未知错误！');
    }
  }

  /**
   * 用户信息没有（一般是登出状态）时，清除内存和缓存的商家信息
   */
  void clear() {
    merchant.value = null;
    Hive.box(HiveNames.settings).put('merchant', null);
  }

  /**
   * 取消旧的默认提现账号
   */
  Future<void> _cancelOldDefault(String merchantId) async {
    await supabase
        .from('merchant_withdrawal_account')
        .update({'is_default': false})
        .eq('merchant_id', merchantId)
        .eq('is_default', true);
  }

  Future<void> deleteWithdrawalAccount(
    WithdrawalAccount withdrawalAccount,
  ) async {
    final withdrawalAccountId = withdrawalAccount.id;
    if (withdrawalAccountId == null) throw ShowableException('提现账号ID不存在');
    try {
      await supabase
          .from('merchant_withdrawal_account')
          .delete()
          .eq("merchant_id", withdrawalAccount.merchantId)
          .eq("id", withdrawalAccountId);
      // TODO 没必要手动拉取，只要监听数据库改变就行
      await fetchWithdrawalAccountList();
    } catch (e, st) {
      print("deleteWithdrawalAccount, fail, $e, $st");
      throw ShowableException('删除失败，未知错误！');
    }
  }

  /**
   * 获取商家资金信息
   */
  Future<void> fetchFundsInformation() async {
    try {
      final merchantId = merchant.value?.id;
      if (merchantId == null) throw ShowableException('店铺ID不存在');
      final response = await supabase
          .from('merchant_funds')
          .select()
          .eq('merchant_id', merchantId)
          .single();
      funds.value = Funds.fromJson(response);
    } catch (e, st) {
      print("fetchFundsInformation, fail, $e, $st");
      throw ShowableException('获取资金信息失败，未知错误！');
    }
  }
}
