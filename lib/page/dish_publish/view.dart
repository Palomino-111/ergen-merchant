import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/data/data_source/remote/ingredient_remote_ds.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/container_card.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_bottom_bar.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_button.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_dialog_card.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_text_field.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/material_symbol.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/section_title.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/toast/toast_utils.dart';

import 'logic.dart';
import 'state.dart';

/// 上架菜品。
///
/// 商家只干三件事：**填菜名 → 搜配料填比例 → 选烹饪方式**。
/// 比例合计必须正好 100%；保存时写 `dish` + `dish_ingredient` 两张表，
/// 营养值全程不碰（平台侧回填）。
class DishPublishPage extends StatelessWidget {
  DishPublishPage({super.key});

  final logic = Get.put(DishPublishLogic());
  final state = Get.find<DishPublishLogic>().state;

  /// 配料表里「比例」列的宽度（表头和每一行必须一致才对得齐）。
  static const double _ratioColumnWidth = 96;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<DishPublishLogic>(
      assignId: true,
      builder: (logic) {
        return PageScaffold(
          backgroundColor: ErgenColors.canvas,
          extendBody: false,
          extendBodyBehindAppBar: false,
          appBar: const AppBarScaffold(titleString: '上架菜品'),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              ErgenSpacing.page,
              ErgenSpacing.md,
              ErgenSpacing.page,
              ErgenSpacing.bottomBarSpace,
            ),
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ErgenTextField(
                  controller: state.nameController,
                  label: '菜名',
                  hintText: '例如：西红柿炒蛋',
                  onChanged: (String value) => state.name = value,
                ),
                ErgenTextField(
                  controller: state.priceController,
                  label: '价格（元）',
                  hintText: '例如：18',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  onChanged: (_) => logic.update(),
                ),
                const SectionTitle('烹饪方式'),
                const SizedBox(height: ErgenSpacing.xs),
                _cookMethodChips(),
                const SizedBox(height: ErgenSpacing.xs),
                Text(
                  '出成率 ${state.cookMethod.cookYield.toStringAsFixed(3)}，'
                  '营养按成品重折算，商家不用管数字。',
                  style: ErgenType.caption
                      .copyWith(color: ErgenColors.inkTertiary),
                ),
                SectionTitle(
                  '配料',
                  trailing: ErgenButton(
                    label: '添加配料',
                    variant: ErgenButtonVariant.ghost,
                    height: 32,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: ErgenSpacing.xs,
                    ),
                    onPressed: () => _showAddIngredientDialog(context, logic),
                  ),
                ),
                const SizedBox(height: ErgenSpacing.xs),
                _ingredientCard(logic),
                const SizedBox(height: ErgenSpacing.xs),
                _ratioSummary(logic),
                const SectionTitle('份量'),
                const SizedBox(height: ErgenSpacing.xs),
                ErgenTextField(
                  controller: state.servingController,
                  label: '一份多少克',
                  hintText: '例如：150',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  onChanged: (_) => logic.update(),
                ),
                const SizedBox(height: ErgenSpacing.xs),
                Text(
                  '份量选项会写成「${formatGrams(logic.servingGrams)}克」——'
                  '必须是数字 + 单位，否则前端显示不出克数。',
                  style: ErgenType.caption
                      .copyWith(color: ErgenColors.inkTertiary),
                ),
              ],
            ),
          ),
          bottomNavigationBar: ErgenBottomBar(
            child: Row(
              children: [
                Expanded(
                  child: ErgenButton(
                    label: '取消',
                    variant: ErgenButtonVariant.secondary,
                    onPressed: Get.back,
                  ),
                ),
                const SizedBox(width: ErgenSpacing.sm),
                Expanded(
                  flex: 2,
                  child: ErgenButton(
                    label: '保存并上架',
                    isLoading: state.submitting,
                    onPressed: () => logic.submit(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 烹饪方式：一排可点的胶囊，选中是炭黑实心。
  Widget _cookMethodChips() {
    return Wrap(
      spacing: ErgenSpacing.xs,
      runSpacing: ErgenSpacing.xs,
      children: <Widget>[
        for (final CookMethod method in CookMethod.values)
          _ChoicePill(
            label: method.label,
            selected: state.cookMethod == method,
            onTap: () => logic.selectCookMethod(method),
          ),
      ],
    );
  }

  Widget _ingredientCard(DishPublishLogic logic) {
    return ContainerCard(
      padding: const EdgeInsets.symmetric(
        horizontal: ErgenSpacing.md,
        vertical: ErgenSpacing.xxs,
      ),
      child: state.ingredients.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: ErgenSpacing.md),
              child: Text(
                '还没有配料。点右上角「添加配料」，搜英文名（tomato / egg / rice）选中后填比例。',
                style: ErgenType.bodySmall
                    .copyWith(color: ErgenColors.inkTertiary),
              ),
            )
          : Column(
              children: <Widget>[
                _ingredientHeader(),
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: ErgenColors.borderSoft,
                ),
                for (int i = 0; i < state.ingredients.length; i++) ...<Widget>[
                  if (i > 0)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: ErgenColors.borderSoft,
                    ),
                  _ingredientRow(logic, state.ingredients[i], i),
                ],
              ],
            ),
    );
  }

  /// 表头：和下面每行的列宽对齐。
  Widget _ingredientHeader() {
    final TextStyle style =
        ErgenType.caption.copyWith(color: ErgenColors.inkTertiary);
    return SizedBox(
      height: 36,
      child: Row(
        children: <Widget>[
          Expanded(child: Text('配料', style: style)),
          SizedBox(
            width: _ratioColumnWidth,
            child: Text('比例', textAlign: TextAlign.right, style: style),
          ),
          const SizedBox(width: ErgenSpacing.xxs),
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _ingredientRow(
      DishPublishLogic logic, IngredientDraft draft, int index) {
    return SizedBox(
      height: 60,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Row(
              children: <Widget>[
                Flexible(
                  child: Text(
                    draft.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ErgenType.body.copyWith(color: ErgenColors.ink),
                  ),
                ),
                if (draft.isSeasoning) ...<Widget>[
                  const SizedBox(width: ErgenSpacing.xxs),
                  Text(
                    '调味',
                    style:
                        ErgenType.caption.copyWith(color: ErgenColors.inkFaint),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(
            width: _ratioColumnWidth,
            child: TextField(
              controller: draft.ratioController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              textAlign: TextAlign.right,
              style: ErgenType.bodySmall.copyWith(color: ErgenColors.ink),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: ErgenSpacing.xs,
                  vertical: ErgenSpacing.xs,
                ),
                suffixText: '%',
                suffixStyle: ErgenType.bodySmall
                    .copyWith(color: ErgenColors.inkSecondary),
                filled: true,
                fillColor: ErgenColors.surfaceSunken,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(ErgenRadius.input),
                  borderSide: const BorderSide(color: ErgenColors.borderSoft),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(ErgenRadius.input),
                  borderSide: const BorderSide(color: ErgenColors.borderSoft),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(ErgenRadius.input),
                  borderSide: const BorderSide(color: ErgenColors.borderStrong),
                ),
              ),
              onChanged: (String value) => logic.updateRatio(draft, value),
            ),
          ),
          const SizedBox(width: ErgenSpacing.xxs),
          // 删除：44 热区里放 20 图标。
          InkWell(
            onTap: () => logic.removeIngredient(index),
            borderRadius: BorderRadius.circular(ErgenRadius.pill),
            child: const SizedBox(
              width: 40,
              height: 40,
              child: Center(
                child: MaterialSymbol(
                  'delete',
                  size: 20,
                  color: ErgenColors.inkFaint,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 比例合计提示：正好 100% 才让上架。
  Widget _ratioSummary(DishPublishLogic logic) {
    if (state.ingredients.isEmpty) {
      return Text(
        '比例由你填：每样配料占多少，合计必须正好 100%。',
        style: ErgenType.caption.copyWith(color: ErgenColors.inkTertiary),
      );
    }
    final double percent = logic.ratioSum * 100;
    final String text;
    final Color color;
    if (logic.ratioValid) {
      text = '合计 ${formatPercentInput(logic.ratioSum)}%，正好 100%，可以上架。';
      color = ErgenColors.success;
    } else if (percent < 100) {
      text = '合计 ${formatPercentInput(logic.ratioSum)}%，还差 '
          '${formatPercentInput(1 - logic.ratioSum)}%。';
      color = ErgenColors.warning;
    } else {
      text = '合计 ${formatPercentInput(logic.ratioSum)}%，超了 '
          '${formatPercentInput(logic.ratioSum - 1)}%。';
      color = ErgenColors.danger;
    }
    return Text(text, style: ErgenType.caption.copyWith(color: color));
  }

  /// 添加配料弹窗：搜 `ingredient` 库 → 选中 → 填比例 → 选是不是调味料。
  ///
  /// 输入控制器交给弹窗自己有状态地持有（见 [_AddIngredientDialog]），
  /// 不能在这个方法里 `await showDialog` 之后再 dispose —— 弹窗退场动画
  /// 还没跑完时输入框仍挂在树上，提前 dispose 会直接触发框架断言。
  Future<void> _showAddIngredientDialog(
    BuildContext context,
    DishPublishLogic logic,
  ) async {
    final IngredientDraft? draft = await showDialog<IngredientDraft>(
      context: context,
      builder: (BuildContext dialogContext) => _AddIngredientDialog(
        initialPercent: logic.ratioRemaining * 100,
      ),
    );
    if (draft != null) {
      logic.addIngredient(draft);
    }
  }
}

/// 添加配料弹窗的内容本身（有状态，自己管输入框的 controller 和搜索防抖）。
class _AddIngredientDialog extends StatefulWidget {
  const _AddIngredientDialog({required this.initialPercent});

  /// 新配料的预填比例（百分数）＝还没分配完的额度。
  final double initialPercent;

  @override
  State<_AddIngredientDialog> createState() => _AddIngredientDialogState();
}

class _AddIngredientDialogState extends State<_AddIngredientDialog> {
  late final TextEditingController _searchController = TextEditingController();
  late final TextEditingController _percentController = TextEditingController(
    text: widget.initialPercent <= 0
        ? ''
        : formatPercentInput(widget.initialPercent / 100),
  );
  final IngredientRemoteDs _ds = IngredientRemoteDs();

  /// 搜索防抖：每敲一个字就发一次请求会把库打穿，400ms 内只发最后一次。
  Timer? _debounce;
  static const Duration _debounceDelay = Duration(milliseconds: 400);

  List<Ingredient> _results = <Ingredient>[];
  Ingredient? _selected;
  bool _searching = false;
  String? _error;
  bool _isSeasoning = false;

  /// 只认最后一次搜索的结果，避免慢请求把新结果覆盖掉。
  int _searchToken = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _percentController.dispose();
    super.dispose();
  }

  void _onKeywordChanged(String keyword) {
    _debounce?.cancel();
    if (keyword.trim().isEmpty) {
      setState(() {
        _results = <Ingredient>[];
        _searching = false;
        _error = null;
      });
      return;
    }
    _debounce = Timer(_debounceDelay, () => _runSearch(keyword));
  }

  Future<void> _runSearch(String keyword) async {
    final int token = ++_searchToken;
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final List<Ingredient> found = await _ds.search(keyword);
      if (!mounted || token != _searchToken) return;
      setState(() {
        _results = found;
        _searching = false;
      });
    } catch (e, st) {
      print('search ingredient, fail, $e, $st');
      if (!mounted || token != _searchToken) return;
      setState(() {
        _results = <Ingredient>[];
        _searching = false;
        _error = '搜索失败，检查网络';
      });
    }
  }

  void _submit() {
    final Ingredient? picked = _selected;
    final double percent = double.tryParse(_percentController.text.trim()) ?? 0;
    if (picked == null) {
      showErrorToast('先搜一个配料并选中');
      return;
    }
    if (percent <= 0 || percent > 100) {
      showErrorToast('比例要填 0~100 之间的数');
      return;
    }
    Navigator.of(context).pop(
      IngredientDraft(
        ingredientId: picked.id,
        name: picked.canonicalName,
        ratio: percent / 100,
        isSeasoning: _isSeasoning,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ErgenDialogCard(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('添加配料', style: ErgenType.headlineSm),
            const SizedBox(height: ErgenSpacing.md),
            ErgenTextField(
              controller: _searchController,
              label: '搜配料',
              hintText: '英文名，例如 tomato / egg / rice',
              autofocus: true,
              onChanged: _onKeywordChanged,
            ),
            const SizedBox(height: ErgenSpacing.sm),
            _resultArea(),
            const SizedBox(height: ErgenSpacing.sm),
            ErgenTextField(
              controller: _percentController,
              label: '比例（%）',
              hintText: '剩下的额度，例如：40',
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
            ),
            const SizedBox(height: ErgenSpacing.xs),
            InkWell(
              onTap: () => setState(() => _isSeasoning = !_isSeasoning),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: _isSeasoning,
                      onChanged: (bool? v) =>
                          setState(() => _isSeasoning = v ?? false),
                      activeColor: ErgenColors.action,
                    ),
                  ),
                  const SizedBox(width: ErgenSpacing.xs),
                  Text(
                    '这是调味料（油、盐、糖、酱油…）',
                    style: ErgenType.bodySmall
                        .copyWith(color: ErgenColors.inkSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: ErgenSpacing.lg),
            Row(
              children: <Widget>[
                Expanded(
                  child: ErgenButton(
                    label: '取消',
                    variant: ErgenButtonVariant.secondary,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: ErgenSpacing.sm),
                Expanded(
                  child: ErgenButton(
                    label: '添加',
                    onPressed: _submit,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 搜索结果区：固定高度，避免结果多少把弹窗撑炸。
  Widget _resultArea() {
    if (_searching) {
      return const SizedBox(
        height: 120,
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (_error != null) {
      return SizedBox(
        height: 60,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            _error!,
            style: ErgenType.bodySmall.copyWith(color: ErgenColors.inkTertiary),
          ),
        ),
      );
    }
    if (_results.isEmpty) {
      return SizedBox(
        height: 60,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            _searchController.text.trim().isEmpty
                ? '配料库里只有英文名，搜 tomato 试试'
                : '没搜到，换个英文关键词',
            style: ErgenType.bodySmall.copyWith(color: ErgenColors.inkTertiary),
          ),
        ),
      );
    }
    return Container(
      height: 160,
      decoration: BoxDecoration(
        border: Border.all(color: ErgenColors.borderSoft),
        borderRadius: BorderRadius.circular(ErgenRadius.input),
      ),
      child: ListView.separated(
        padding: EdgeInsets.zero,
        itemCount: _results.length,
        separatorBuilder: (_, __) =>
            const Divider(height: 1, color: ErgenColors.borderSoft),
        itemBuilder: (BuildContext context, int index) {
          final Ingredient item = _results[index];
          final bool selected = _selected?.id == item.id;
          return InkWell(
            onTap: () => setState(() => _selected = item),
            child: Container(
              color: selected ? ErgenColors.surfacePrimary : Colors.transparent,
              padding: const EdgeInsets.symmetric(
                horizontal: ErgenSpacing.sm,
                vertical: ErgenSpacing.xs,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          item.canonicalName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: ErgenType.bodySmall.copyWith(
                            color: selected
                                ? ErgenColors.brandInk
                                : ErgenColors.ink,
                          ),
                        ),
                        if (item.foodGroup != null)
                          Text(
                            item.foodGroup!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ErgenType.caption
                                .copyWith(color: ErgenColors.inkFaint),
                          ),
                      ],
                    ),
                  ),
                  if (selected)
                    const MaterialSymbol(
                      'check',
                      size: 18,
                      color: ErgenColors.brandInk,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 选中态胶囊（烹饪方式用）。
class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: ErgenMotion.state,
        curve: ErgenMotion.standard,
        padding: const EdgeInsets.symmetric(
          horizontal: ErgenSpacing.md,
          vertical: ErgenSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: selected ? ErgenColors.action : ErgenColors.surfacePrimary,
          borderRadius: BorderRadius.circular(ErgenRadius.pill),
          border: Border.all(
            color: selected ? ErgenColors.action : ErgenColors.borderStrong,
          ),
        ),
        child: Text(
          label,
          style: ErgenType.bodySmall.copyWith(
            color: selected ? ErgenColors.onAction : ErgenColors.ink,
          ),
        ),
      ),
    );
  }
}

/// 克数展示：整数就不带小数点（200g 而不是 200.0g）。
String formatGrams(double grams) {
  if (grams == grams.roundToDouble()) return grams.toStringAsFixed(0);
  return grams.toStringAsFixed(1);
}
