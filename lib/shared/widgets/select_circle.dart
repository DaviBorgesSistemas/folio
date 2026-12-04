import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';

/// Marcador redondo de seleção das miniaturas.
class SelectCircle extends StatelessWidget {
  const SelectCircle(this.selected, {super.key});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? AppColors.accent : const Color(0x59000000),
        border: selected ? null : Border.all(color: Colors.white, width: 2),
      ),
      child: selected
          ? const Icon(Icons.check, size: 16, color: AppColors.onAccent)
          : null,
    );
  }
}
