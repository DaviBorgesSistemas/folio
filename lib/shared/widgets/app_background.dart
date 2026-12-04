import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';

class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(painter: _GlowPainter(AppColors.isDark)),
          ),
        ),
        child,
      ],
    );
  }
}

class _Glow {
  const _Glow({
    required this.centerX,
    required this.centerY,
    required this.radiusX,
    required this.radiusY,
    required this.color,
  });

  final double centerX;
  final double centerY;
  final double radiusX;
  final double radiusY;
  final Color color;
}

class _GlowPainter extends CustomPainter {
  const _GlowPainter(this.dark);

  final bool dark;

  static const _fadeOutStop = 0.7;
  static List<_Glow> get _glows => [
    _Glow(
      centerX: 0.08,
      centerY: 0.00,
      radiusX: 0.70,
      radiusY: 0.38,
      color: AppColors.blobViolet,
    ),
    _Glow(
      centerX: 1.00,
      centerY: 0.28,
      radiusX: 0.55,
      radiusY: 0.34,
      color: AppColors.blobPink,
    ),
    _Glow(
      centerX: 0.20,
      centerY: 1.00,
      radiusX: 0.70,
      radiusY: 0.40,
      color: AppColors.blobTeal,
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final screen = Offset.zero & size;
    canvas.drawRect(screen, Paint()..color = AppColors.bg);
    for (final glow in _glows) {
      canvas.drawRect(screen, _glowPaint(glow, size));
    }
  }

  Paint _glowPaint(_Glow glow, Size size) {
    final center = Offset(
      size.width * glow.centerX,
      size.height * glow.centerY,
    );
    final unitCircleToEllipse = Matrix4.identity()
      ..translateByDouble(center.dx, center.dy, 0, 1)
      ..scaleByDouble(
        size.width * glow.radiusX,
        size.height * glow.radiusY,
        1,
        1,
      );
    return Paint()
      ..shader = RadialGradient(
        radius: 1,
        colors: [glow.color, glow.color.withValues(alpha: 0)],
        stops: const [0, _fadeOutStop],
        transform: _MatrixGradientTransform(unitCircleToEllipse),
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1));
  }

  @override
  bool shouldRepaint(covariant _GlowPainter oldDelegate) =>
      oldDelegate.dark != dark;
}

class _MatrixGradientTransform extends GradientTransform {
  const _MatrixGradientTransform(this.matrix);

  final Matrix4 matrix;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) => matrix;
}
