import 'package:flutter/material.dart';

import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/shared/widgets/glass.dart';

class SortSelectorDelegate extends SliverPersistentHeaderDelegate {
  const SortSelectorDelegate();

  @override
  double get minExtent => 40; // altura mínima

  @override
  double get maxExtent => 40; // altura máxima (igual = altura fixa)

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    // transparente de propósito: o blur do vidro precisa da lista por baixo
    return ColoredBox(color: Colors.transparent, child: const SortSelector());
  }

  @override
  bool shouldRebuild(covariant SortSelectorDelegate oldDelegate) => false;
}

class SortSelector extends StatelessWidget {
  const SortSelector({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: GlassBox(
        radius: 20,
        blur: 22,
        borderColor: AppColors.line,
        innerHighlight: true,
        highlightColor: Colors.white.withValues(alpha: 0.11),
        highlightSpread: 1,
        // SizedBox.expand: o vidro precisa ocupar os 40 px do delegate.
        child: SizedBox.expand(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: const [
              Text('Mais imagens'),
              Text('Mais imagens'),
              Text('Mais imagens'),
            ],
          ),
        ),
      ),
    );
  }
}
