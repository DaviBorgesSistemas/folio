import 'package:flutter/material.dart';

/// Bloco cinza com um brilho que varre da esquerda para a direita.
class ShimmerBox extends StatefulWidget {
  const ShimmerBox({super.key});

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value * 3 - 1; // -1 → 2: entra e sai do bloco.
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(t - 1, 0),
              end: Alignment(t + 1, 0),
              colors: const [
                Color(0x14FFFFFF),
                Color(0x2EFFFFFF),
                Color(0x14FFFFFF),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// `Image.frameBuilder` das miniaturas: shimmer até o primeiro quadro, depois
/// a imagem aparece com um fade rápido.
Widget thumbFrameBuilder(
  BuildContext context,
  Widget child,
  int? frame,
  bool wasSynchronouslyLoaded,
) {
  if (wasSynchronouslyLoaded) return child;
  return Stack(
    fit: StackFit.expand,
    children: [
      const ShimmerBox(),
      AnimatedOpacity(
        opacity: frame == null ? 0 : 1,
        duration: const Duration(milliseconds: 200),
        child: child,
      ),
    ],
  );
}
