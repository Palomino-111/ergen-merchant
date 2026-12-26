import 'package:flutter/material.dart';
import 'package:zheergen_merchant_end/common/exception/showable_exception.dart';
import 'package:zheergen_merchant_end/common/getx/controller/merchant_controller.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_bottom_bar.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_button.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_text_field.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/toast/toast_utils.dart';
import 'merchant_profile_validation.dart';

/// 编辑店铺信息：只改店铺名称和联系电话。
///
/// 地址、经纬度需要地图选点，不在这一期；这里也不碰 merchant 表的其它列，
/// 写库统一走 `update_merchant_profile` 函数（见 MerchantController）。
///
/// 用 StatefulWidget 而不是 GetX controller：输入框和保存状态跟着页面创建、
/// 销毁，每次进来都从最新店铺信息初始化，不会复用上一次打开时的旧内容。
class EditMerchantProfilePage extends StatefulWidget {
  const EditMerchantProfilePage({super.key});

  @override
  State<EditMerchantProfilePage> createState() =>
      _EditMerchantProfilePageState();
}

class _EditMerchantProfilePageState extends State<EditMerchantProfilePage> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final merchant = MerchantController.to.merchant.value;
    _nameController = TextEditingController(text: merchant?.name ?? '');
    _phoneController = TextEditingController(text: merchant?.phone ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;

    final current = MerchantController.to.merchant.value;
    if (current == null) {
      showErrorToast('店铺信息还未加载，请稍后重试');
      return;
    }

    final name = MerchantProfileValidation.normalizeName(_nameController.text);
    final nameError = MerchantProfileValidation.validateName(name);
    if (nameError != null) {
      showErrorToast(nameError);
      return;
    }

    final phone =
        MerchantProfileValidation.normalizePhone(_phoneController.text);
    final phoneUnchanged =
        phone == MerchantProfileValidation.normalizePhone(current.phone);
    // 号码没改就不校验格式：老数据可能是不合规的号码，只改店名时放行。
    if (!phoneUnchanged) {
      final phoneError = MerchantProfileValidation.validatePhone(phone);
      if (phoneError != null) {
        showErrorToast(phoneError);
        return;
      }
    }

    final nameUnchanged =
        name == MerchantProfileValidation.normalizeName(current.name);
    if (nameUnchanged && phoneUnchanged) {
      showInfoToast('没有修改内容');
      return;
    }

    setState(() => _saving = true);
    try {
      await MerchantController.to.updateMerchantProfile(
        name: name,
        phone: phone,
      );
      if (!mounted) return;
      showSuccessToast('保存成功');
      Navigator.of(context).pop(true);
    } on ShowableException catch (e) {
      if (mounted) showErrorToast(e.message);
    } catch (e, st) {
      print('EditMerchantProfilePage save fail, $e, $st');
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
      appBar: const AppBarScaffold(titleString: '编辑店铺信息'),
      body: SingleChildScrollView(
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
            ErgenTextField(
              controller: _nameController,
              label: '店铺名称',
              hintText: '填写店铺名称',
              textInputAction: TextInputAction.next,
              enabled: !_saving,
            ),
            const SizedBox(height: ErgenSpacing.md),
            ErgenTextField(
              controller: _phoneController,
              label: '联系电话',
              hintText: '手机或座机号码',
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              enabled: !_saving,
            ),
          ],
        ),
      ),
      bottomNavigationBar: ErgenBottomBar(
        child: ErgenButton(
          label: '保存',
          expand: true,
          isLoading: _saving,
          onPressed: _save,
        ),
      ),
    );
  }
}
