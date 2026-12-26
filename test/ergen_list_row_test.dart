import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zheergen_merchant_end/common/theme/app_size.dart';
import 'package:zheergen_merchant_end/common/theme/app_spacing.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/ergen_list_row.dart';

void main() {
  testWidgets('ErgenListRow 的短值也贴右边界，和长值对齐', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 328,
              child: ErgenListCard(
                margin: EdgeInsets.zero,
                rows: [
                  ErgenListRow(
                    label: '店铺名称',
                    value: '测试店铺',
                    onTap: () {},
                  ),
                  ErgenListRow(
                    label: '联系电话',
                    value: '13800138000',
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final rowRect = tester.getRect(find.byType(ErgenListRow).first);
    // 行右侧内边距 + 值/箭头间距 + 箭头宽度 = 值文本的右边界。
    final rightBoundary =
        rowRect.right - ErgenSpacing.md - ErgenSpacing.xxs - ErgenSize.iconXs;

    expect(
        tester.getRect(find.text('测试店铺')).right, closeTo(rightBoundary, 0.01));
    expect(
      tester.getRect(find.text('13800138000')).right,
      closeTo(rightBoundary, 0.01),
    );
  });
}
