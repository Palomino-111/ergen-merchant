import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:zheergen_merchant_end/common/data/data_source/remote/recipe_remote_ds.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/theme/app_typography.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/container_card.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_app_bar_scaffold.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_bottom_bar.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_button.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_dialog_card.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_loading_indicator.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_text_field.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/material_symbol.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/page_scaffold_v2.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/section_title.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/tag_pill.dart';

import 'logic.dart';
import 'state.dart';

/// 新建食谱：起名定价、选吃几天、每天早中晚各选几个菜。
///
/// 只做「新建」。改已有的食谱要读回 `recipe_sku -> meal -> meal_dish` 再逐层
/// diff，这一轮先不做，列表页只展示。
class RecipeEditPage extends StatelessWidget {
  RecipeEditPage({super.key});

  @override
  Widget build(BuildContext context) {
    final RecipeEditLogic logic = Get.put(RecipeEditLogic());

    return PageScaffold(
      backgroundColor: ErgenColors.canvas,
      // PageScaffold 默认把 body 垫到 AppBar 底下，这里必须关掉，
      // 否则第一屏的「基本信息」会被顶栏盖住、要下拉才看得见。
      extendBody: false,
      extendBodyBehindAppBar: false,
      appBar: const AppBarScaffold(titleString: '新建食谱'),
      body: Obx(() {
        if (logic.state.loading.value && logic.state.skus.isEmpty) {
          return const Center(child: ErgenLoadingIndicator());
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(
            ErgenSpacing.page,
            ErgenSpacing.sm,
            ErgenSpacing.page,
            ErgenSpacing.lg,
          ),
          children: <Widget>[
            const SectionTitle('基本信息'),
            _basicCard(logic),
            const SizedBox(height: ErgenSpacing.lg),
            const SectionTitle('吃几天'),
            _daysCard(logic),
            for (int day = 1; day <= logic.state.days.value; day++) ...<Widget>[
              const SizedBox(height: ErgenSpacing.lg),
              SectionTitle('第 $day 天'),
              _dayCard(logic, day),
            ],
          ],
        );
      }),
      bottomNavigationBar: ErgenBottomBar(
        child: Obx(
          () => ErgenButton(
            label: '保存并上架',
            expand: true,
            isLoading: logic.state.submitting.value,
            onPressed: logic.submit,
          ),
        ),
      ),
    );
  }

  Widget _basicCard(RecipeEditLogic logic) {
    return ContainerCard(
      padding: const EdgeInsets.all(ErgenSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ErgenTextField(
            controller: logic.state.nameController,
            label: '食谱名',
            hintText: '例如：三日轻食体验餐',
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: ErgenSpacing.md),
          ErgenTextField(
            controller: logic.state.descriptionController,
            label: '一句话介绍（可选）',
            hintText: '例如：三天低脂高蛋白，配好的',
            maxLines: 2,
            minLines: 2,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: ErgenSpacing.md),
          ErgenTextField(
            controller: logic.state.priceController,
            label: '整份食谱价格（元）',
            hintText: '例如：88',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _daysCard(RecipeEditLogic logic) {
    return ContainerCard(
      padding: const EdgeInsets.all(ErgenSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                '一共吃几天',
                style: ErgenType.body.copyWith(color: ErgenColors.ink),
              ),
              const Spacer(),
              _StepButton(
                icon: 'remove',
                onTap: logic.state.days.value <= 1
                    ? null
                    : () => logic.setDays(logic.state.days.value - 1),
              ),
              SizedBox(
                width: 64,
                child: Text(
                  '${logic.state.days.value} 天',
                  textAlign: TextAlign.center,
                  style: ErgenType.body.copyWith(
                    color: ErgenColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _StepButton(
                icon: 'add',
                onTap: logic.state.days.value >= 30
                    ? null
                    : () => logic.setDays(logic.state.days.value + 1),
              ),
            ],
          ),
          const SizedBox(height: ErgenSpacing.sm),
          Wrap(
            spacing: ErgenSpacing.xs,
            runSpacing: ErgenSpacing.xs,
            children: <Widget>[
              for (final int quick in <int>[1, 3, 7, 14, 30])
                GestureDetector(
                  onTap: () => logic.setDays(quick),
                  child: TagPill(
                    '$quick 天',
                    backgroundColor: logic.state.days.value == quick
                        ? ErgenColors.ink
                        : ErgenColors.surfaceMuted,
                    textColor: logic.state.days.value == quick
                        ? ErgenColors.onAction
                        : ErgenColors.inkSecondary,
                  ),
                ),
            ],
          ),
          if (logic.state.days.value > 1) ...<Widget>[
            const SizedBox(height: ErgenSpacing.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: ErgenButton(
                label: '把第 1 天复制到所有天',
                variant: ErgenButtonVariant.ghost,
                height: 36,
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                onPressed: logic.copyFirstDayToAll,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _dayCard(RecipeEditLogic logic, int day) {
    return ContainerCard(
      padding: const EdgeInsets.symmetric(
        horizontal: ErgenSpacing.md,
        vertical: ErgenSpacing.sm,
      ),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < MealSlot.values.length; i++) ...<Widget>[
            if (i > 0) const Divider(height: 1, color: ErgenColors.borderSoft),
            _mealRow(logic, day, MealSlot.values[i]),
          ],
        ],
      ),
    );
  }

  Widget _mealRow(RecipeEditLogic logic, int day, MealSlot slot) {
    final List<DishSkuOption> picks = logic.picksOf(day, slot);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ErgenSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 48,
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                slot.label,
                style: ErgenType.body.copyWith(color: ErgenColors.ink),
              ),
            ),
          ),
          const SizedBox(width: ErgenSpacing.xs),
          Expanded(
            child: picks.isEmpty
                ? Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '还没选菜',
                      style: ErgenType.bodySmall.copyWith(
                        color: ErgenColors.inkTertiary,
                      ),
                    ),
                  )
                : Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      for (final DishSkuOption option in picks)
                        TagPill(option.name, height: 22),
                    ],
                  ),
          ),
          const SizedBox(width: ErgenSpacing.xs),
          ErgenButton(
            label: picks.isEmpty ? '选菜' : '换菜',
            variant: ErgenButtonVariant.ghost,
            height: 32,
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            onPressed: () => _pickDishes(logic, day, slot, picks),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDishes(
    RecipeEditLogic logic,
    int day,
    MealSlot slot,
    List<DishSkuOption> current,
  ) async {
    if (logic.state.skus.isEmpty) {
      logic.showNeedDishesToast();
      return;
    }

    final BuildContext? context = Get.context;
    if (context == null) return;

    final List<DishSkuOption>? result = await showDialog<List<DishSkuOption>>(
      context: context,
      builder: (BuildContext dialogContext) => _DishPickerDialog(
        skus: logic.state.skus,
        initial: current,
        title: '第 $day 天${slot.label}',
      ),
    );
    if (result != null) {
      logic.setPicks(day, slot, result);
    }
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});

  final String icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          border: Border.all(color: ErgenColors.borderStrong),
          borderRadius: BorderRadius.circular(12),
        ),
        child: MaterialSymbol(
          icon,
          size: 18,
          color: onTap != null ? ErgenColors.ink : ErgenColors.inkFaint,
        ),
      ),
    );
  }
}

/// 一餐选菜：可搜索、可多选。
///
/// 用 StatefulWidget 自己管 controller 的释放——在菜品上架页踩过
/// `_dependents.isEmpty` 断言，就是因为在 await 之后 dispose 了还在树上的
/// TextEditingController。
class _DishPickerDialog extends StatefulWidget {
  const _DishPickerDialog({
    required this.skus,
    required this.initial,
    required this.title,
  });

  final List<DishSkuOption> skus;
  final List<DishSkuOption> initial;
  final String title;

  @override
  State<_DishPickerDialog> createState() => _DishPickerDialogState();
}

class _DishPickerDialogState extends State<_DishPickerDialog> {
  /// 列表高度上限：正好 7 行（每行 40），再多就滚动。
  /// 条目少时由内容撑开、比这个矮；键盘弹起时再被外层 Flexible 压到可用空间内。
  static const double _listMaxHeight = 280;
  static const double _rowHeight = 40;

  final TextEditingController _keyword = TextEditingController();

  late final Set<String> _selectedIds =
      widget.initial.map((DishSkuOption option) => option.id).toSet();

  @override
  void dispose() {
    _keyword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String keyword = _keyword.text.trim().toLowerCase();
    final List<DishSkuOption> visible = widget.skus
        .where((DishSkuOption option) =>
            keyword.isEmpty || option.name.toLowerCase().contains(keyword))
        .toList();

    // 键盘弹起时 Dialog 自己会把弹窗顶到键盘上方（Dialog 内部已经处理了
    // viewInsets），这里不能再把键盘高度减进 insetPadding——否则可用高度被
    // 扣两遍，列表被压成一条缝、底部还会溢出。
    final bool typing = MediaQuery.of(context).viewInsets.bottom > 0;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ErgenDialogSurface(
        maxWidth: 380,
        padding: EdgeInsets.all(typing ? ErgenSpacing.sm : ErgenSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // 打字时把标题让出去，把高度还给列表
            if (!typing) ...<Widget>[
              Text(
                '${widget.title} · 选菜',
                style: ErgenType.headlineSm.copyWith(color: ErgenColors.ink),
              ),
              const SizedBox(height: ErgenSpacing.sm),
            ],
            ErgenTextField(
              controller: _keyword,
              hintText: '搜菜名，例如：鸡肉',
              textInputAction: TextInputAction.search,
              onChanged: (String _) => setState(() {}),
            ),
            const SizedBox(height: ErgenSpacing.sm),
            // 上限 280（7 个整行），条目少时由内容撑开；不用固定高度，
            // 所以不会出现半行被按钮切掉。
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: _listMaxHeight),
                child: visible.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: ErgenSpacing.lg,
                        ),
                        child: Text(
                          '没有匹配的菜',
                          style: ErgenType.bodySmall.copyWith(
                            color: ErgenColors.inkTertiary,
                          ),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        itemExtent: _rowHeight,
                        itemCount: visible.length,
                        itemBuilder: (BuildContext context, int index) {
                          final DishSkuOption option = visible[index];
                          final bool checked = _selectedIds.contains(option.id);
                          return InkWell(
                            onTap: () => setState(() {
                              if (checked) {
                                _selectedIds.remove(option.id);
                              } else {
                                _selectedIds.add(option.id);
                              }
                            }),
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  checked
                                      ? Icons.check_circle
                                      : Icons.circle_outlined,
                                  size: 20,
                                  color: checked
                                      ? ErgenColors.ink
                                      : ErgenColors.inkFaint,
                                ),
                                const SizedBox(width: ErgenSpacing.xs),
                                Expanded(
                                  child: Text(
                                    option.name,
                                    style: ErgenType.body.copyWith(
                                      color: ErgenColors.ink,
                                    ),
                                  ),
                                ),
                                if (option.price != null)
                                  Text(
                                    '¥${option.price!.toStringAsFixed(0)}',
                                    style: ErgenType.bodySmall.copyWith(
                                      color: ErgenColors.inkTertiary,
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ),
            const SizedBox(height: ErgenSpacing.sm),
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
                    label: '确定',
                    onPressed: () => Navigator.of(context).pop(
                      widget.skus
                          .where((DishSkuOption option) =>
                              _selectedIds.contains(option.id))
                          .toList(),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
