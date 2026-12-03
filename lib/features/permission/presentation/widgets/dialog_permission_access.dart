import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/shared/widgets/primary_button.dart';

void openDialogPermissionAccess(
  BuildContext context, {
  required Future<void> Function() onConfirm,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    builder: (sheetContext) => _GlassSheet(
      child: _PermissionExplanation(
        onConfirm: () {
          Navigator.of(sheetContext).pop();
          onConfirm();
        },
      ),
    ),
  );
}

class _PermissionExplanation extends StatelessWidget {
  const _PermissionExplanation({required this.onConfirm});

  final VoidCallback onConfirm;

  static const _bodyStyle = TextStyle(fontSize: 16, color: AppColors.muted);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        28,
        24,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock_outline, size: 40, color: AppColors.accent),
          const SizedBox(height: 24),
          const Text(
            'Por que precisamos dessa permissão?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              letterSpacing: -0.44,
              color: AppColors.text,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          const Text.rich(
            TextSpan(
              text:
                  'Devido às restrições do sistema, o Android 11 e versões superiores exigem ',
              style: _bodyStyle,
              children: [
                TextSpan(
                  text: '"Acesso a todos os arquivos" ',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextSpan(
                  text: 'para listar as fotos e vídeos no seu dispositivo.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text.rich(
            TextSpan(
              text:
                  '1. Esta permissão será usada somente para acessar fotos e vídeos no seu dispositivo e ',
              style: _bodyStyle,
              children: [
                TextSpan(
                  text:
                      'não permitirá que tenhamos acesso aos seus dados privados, garantindo a segurança de dados no seu dispositivo.',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            '2. "Acesso a todos os arquivos" também é bastante considerado pelo Google. Qualquer app que solicite esta permissão precisa passar por um processo de avaliação rigoroso antes de ser disponibilizado no Google Play.',
            style: _bodyStyle,
          ),
          const SizedBox(height: 24),
          PrimaryButton(label: 'Vá agora', onPressed: onConfirm),
          const SizedBox(height: 56),
        ],
      ),
    );
  }
}

class _GlassSheet extends StatelessWidget {
  const _GlassSheet({required this.child});

  final Widget child;

  static const _shape = _TopOutlineBorder();
  static const _shadowColor = Color(0x59000000);
  static const _blurSigma = 22.0;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned.fill(
          child: ClipPath(
            clipper: _OutsideShapeClipper(_shape),
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: _shape,
                shadows: [
                  BoxShadow(
                    color: _shadowColor,
                    offset: Offset(0, -10),
                    blurRadius: 30,
                  ),
                ],
              ),
            ),
          ),
        ),
        ClipPath(
          clipper: const ShapeBorderClipper(shape: _shape),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: _blurSigma, sigmaY: _blurSigma),
            child: DecoratedBox(
              decoration: const ShapeDecoration(
                color: AppColors.glassBarTint,
                shape: _shape,
              ),
              child: child,
            ),
          ),
        ),
      ],
    );
  }
}

class _TopOutlineBorder extends ShapeBorder {
  const _TopOutlineBorder({
    this.radius = 24,
    this.color = AppColors.glassBorder,
  });

  final double radius;
  final Color color;

  static const _strokeWidth = 1.0;
  static const _topHighlightColor = Color(0x1FFFFFFF);

  @override
  EdgeInsetsGeometry get dimensions => const EdgeInsets.only(top: _strokeWidth);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    return Path()..addRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: Radius.circular(radius),
        topRight: Radius.circular(radius),
      ),
    );
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(_strokeWidth), textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    _paintTopHighlight(canvas, rect);
    _paintInsetOutline(canvas, rect);
  }

  void _paintTopHighlight(Canvas canvas, Rect rect) {
    canvas.save();
    canvas.clipPath(getOuterPath(rect));
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top, rect.width, 1),
      Paint()..color = _topHighlightColor,
    );
    canvas.restore();
  }

  void _paintInsetOutline(Canvas canvas, Rect rect) {
    final inset = rect.deflate(_strokeWidth / 2);
    final corner = Radius.circular(radius - _strokeWidth / 2);
    final outline = Path()
      ..moveTo(inset.left, inset.bottom)
      ..lineTo(inset.left, inset.top + corner.y)
      ..arcToPoint(Offset(inset.left + corner.x, inset.top), radius: corner)
      ..lineTo(inset.right - corner.x, inset.top)
      ..arcToPoint(Offset(inset.right, inset.top + corner.y), radius: corner)
      ..lineTo(inset.right, inset.bottom);
    canvas.drawPath(
      outline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth
        ..color = color,
    );
  }

  @override
  ShapeBorder scale(double t) =>
      _TopOutlineBorder(radius: radius * t, color: color);
}

class _OutsideShapeClipper extends CustomClipper<Path> {
  const _OutsideShapeClipper(this.shape);

  final ShapeBorder shape;

  static const _shadowOverflow = 80.0;

  @override
  Path getClip(Size size) {
    final areaIncludingShadow = Path()
      ..addRect(
        Rect.fromLTRB(
          -_shadowOverflow,
          -_shadowOverflow,
          size.width + _shadowOverflow,
          size.height,
        ),
      );
    return Path.combine(
      PathOperation.difference,
      areaIncludingShadow,
      shape.getOuterPath(Offset.zero & size),
    );
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
