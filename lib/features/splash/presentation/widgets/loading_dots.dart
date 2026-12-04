import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';

class LoadingDots extends StatefulWidget {
  const LoadingDots({super.key, this.dotSize = 8, this.gap = 4});

  final double dotSize;
  final double gap;

  @override
  State<LoadingDots> createState() => _LoadingDotsState();
}

class _LoadingDotsState extends State<LoadingDots>
    with SingleTickerProviderStateMixin {
  static const _cycle = Duration(milliseconds: 1800);
  static const _dotDelays = [0.0, 0.35 / 1.8, 0.7 / 1.8];

  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: _cycle,
  )..repeat();

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _loop,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final delay in _dotDelays)
              _Dot(
                pulse: _pulseAt(delay),
                size: widget.dotSize,
                gap: widget.gap,
              ),
          ],
        );
      },
    );
  }

  double _pulseAt(double delay) {
    final phase = ((_loop.value - delay) % 1.0 + 1.0) % 1.0;
    final risingThenFalling = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
    return Curves.easeInOut.transform(risingThenFalling);
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.pulse, required this.size, required this.gap});

  final double pulse;
  final double size;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: gap),
      child: Transform.scale(
        scale: 1 + 0.18 * pulse,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color.lerp(AppColors.dotIdle, AppColors.accent, pulse),
            boxShadow: pulse == 0
                ? null
                : [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.6 * pulse),
                      blurRadius: 8,
                    ),
                  ],
          ),
        ),
      ),
    );
  }
}
