import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';

class GlassBox extends StatelessWidget {
  const GlassBox({
    super.key,
    required this.child,
    this.radius = 28,
    this.padding = EdgeInsets.zero,
    this.tint,
    this.blur = 22,
    this.innerHighlight = false,
    this.borderColor,
    this.highlightColor,
    this.highlightSpread = 0,
  });

  final Widget child;
  final double radius;
  final EdgeInsets padding;
  final Color? tint;
  final double blur;
  final bool innerHighlight;
  final Color? borderColor;
  final Color? highlightColor;
  final double highlightSpread;

  Border? get _border {
    if (borderColor != null) return Border.all(color: borderColor!);
    if (innerHighlight) return null;
    return Border.all(color: AppColors.glassBorder);
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: CustomPaint(
          foregroundPainter: innerHighlight
              ? _InnerHighlightPainter(
                  radius,
                  highlightColor ?? AppColors.glassBorder,
                  highlightSpread,
                )
              : null,
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: tint ?? AppColors.glassTint,
              borderRadius: BorderRadius.circular(radius),
              border: _border,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _InnerHighlightPainter extends CustomPainter {
  _InnerHighlightPainter(this.radius, this.color, this.spread);

  final double radius;
  final Color color;
  final double spread;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final shape = Path()..addRRect(outline);
    final interior = Path()..addRRect(outline.deflate(spread));
    final shiftedInterior = interior.shift(const Offset(0, 1));
    final topBand = Path.combine(
      PathOperation.difference,
      shape,
      shiftedInterior,
    );
    canvas.drawPath(topBand, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_InnerHighlightPainter old) =>
      old.radius != radius || old.color != color || old.spread != spread;
}
