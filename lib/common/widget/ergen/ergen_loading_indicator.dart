import 'package:flutter/material.dart';
import 'package:zheergen_merchant_end/common/theme/app_colors.dart';
import 'package:zheergen_merchant_end/common/widget/ergen/material_symbol.dart';

/// 折耳根品牌加载动画。
///
/// 白圆 + 中心品牌叶子，底层绿色水波纹从白圆边缘向外扩散。
/// 叶子只做轻微呼吸和上下浮动，不旋转。
class ErgenLoadingIndicator extends StatefulWidget {
  const ErgenLoadingIndicator({
    super.key,
    this.size = 64,
    this.color = ErgenColors.brandLime,
  });

  /// 白色圆底直径。外部水波纹会自动留出空间。
  final double size;

  /// 水波纹颜色，默认品牌绿。
  final Color color;

  @override
  State<ErgenLoadingIndicator> createState() => _ErgenLoadingIndicatorState();
}

class _ErgenLoadingIndicatorState extends State<ErgenLoadingIndicator>
    with TickerProviderStateMixin {
  late final AnimationController _waveCtrl;
  late final AnimationController _pulseCtrl;

  late final Animation<double> _leafScale;
  late final Animation<double> _leafOpacity;
  late final Animation<double> _leafLift;

  @override
  void initState() {
    super.initState();

    // 水波纹扩散周期
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();

    // 叶子呼吸周期
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    final pulse = CurvedAnimation(
      parent: _pulseCtrl,
      curve: Curves.easeInOutSine,
    );

    _leafScale = Tween<double>(begin: 0.96, end: 1.04).animate(pulse);
    _leafOpacity = Tween<double>(begin: 0.90, end: 1.0).animate(pulse);
    _leafLift = Tween<double>(begin: 0.015, end: -0.015).animate(pulse);
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 给水波纹留出外扩空间
    final overallSize = widget.size * 1.6;
    final circleSize = widget.size;
    final leafSize = widget.size;
    final circleRadius = circleSize / 2;
    final maxRadius = overallSize / 2;

    return RepaintBoundary(
      child: Semantics(
        label: '加载中',
        container: true,
        child: SizedBox(
          width: overallSize,
          height: overallSize,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // 底层：绿色水波纹
              AnimatedBuilder(
                animation: _waveCtrl,
                builder: (context, child) {
                  return CustomPaint(
                    size: Size.square(overallSize),
                    painter: _WaterRipplePainter(
                      progress: _waveCtrl.value,
                      color: widget.color,
                      circleRadius: circleRadius,
                      maxRadius: maxRadius,
                      waveCount: 3,
                      baseStrokeWidth: widget.size * 0.035,
                      blurSigma: widget.size * 0.025,
                    ),
                  );
                },
              ),

              // 白色圆底
              Container(
                width: circleSize,
                height: circleSize,
                decoration: const BoxDecoration(
                  color: ErgenColors.surfacePrimary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: ErgenColors.cardShadow,
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
              ),

              // 中心叶子：轻微呼吸 + 上下浮动，不旋转
              AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(0, _leafLift.value * widget.size),
                    child: FadeTransition(
                      opacity: _leafOpacity,
                      child: ScaleTransition(
                        scale: _leafScale,
                        child: child,
                      ),
                    ),
                  );
                },
                child: MaterialSymbol(
                  'eco',
                  size: leafSize,
                  color: ErgenColors.brandLime,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WaterRipplePainter extends CustomPainter {
  _WaterRipplePainter({
    required this.progress,
    required this.color,
    required this.circleRadius,
    required this.maxRadius,
    required this.waveCount,
    required this.baseStrokeWidth,
    required this.blurSigma,
  });

  final double progress;
  final Color color;
  final double circleRadius;
  final double maxRadius;
  final int waveCount;
  final double baseStrokeWidth;
  final double blurSigma;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    for (var i = 0; i < waveCount; i++) {
      final phase = i / waveCount;
      final p = (progress + phase) % 1.0;

      // 先快后慢，更像水波扩散
      final eased = Curves.easeOutCubic.transform(p);

      final radius = circleRadius + (maxRadius - circleRadius) * eased;
      final opacity = (1.0 - p) * 0.34;
      final strokeWidth = baseStrokeWidth * (1.0 - eased * 0.55);

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = color.withValues(alpha: opacity)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma);

      canvas.drawCircle(center, radius, paint);
    }

    // 最外层极淡光晕，让水波更通透
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = baseStrokeWidth * 0.6
      ..color = color.withValues(alpha: 0.06)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma * 2.4);

    canvas.drawCircle(center, maxRadius * 0.94, glowPaint);
  }

  @override
  bool shouldRepaint(covariant _WaterRipplePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.circleRadius != circleRadius ||
        oldDelegate.maxRadius != maxRadius ||
        oldDelegate.waveCount != waveCount ||
        oldDelegate.baseStrokeWidth != baseStrokeWidth ||
        oldDelegate.blurSigma != blurSigma;
  }
}
