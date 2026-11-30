import 'package:flutter/material.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';

/// Stitch 稿使用的 Material Symbols Outlined 图标。
///
/// HTML 里是字体连字（`<span class="material-symbols-outlined">female</span>`），
/// 不是 SVG；这里用同一份 Google Fonts TTF 的连字渲染，避免语义相同的
/// MaterialIcons 字形差异。图标不随系统字号缩放。
class MaterialSymbol extends StatelessWidget {
  final String name;
  final double size;
  final Color color;

  const MaterialSymbol(
    this.name, {
    super.key,
    this.size = 24,
    this.color = ErgenColors.ink,
  });

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Text(
            name,
            maxLines: 1,
            softWrap: false,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontFamily: 'MaterialSymbolsOutlined',
              fontSize: size,
              height: 1,
              color: color,
              fontFeatures: const [FontFeature.enable('liga')],
              leadingDistribution: TextLeadingDistribution.even,
            ),
          ),
        ),
      ),
    );
  }
}
