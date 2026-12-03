import 'package:flutter/material.dart';

import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/features/folders/presentation/screens/folders_controller.dart';
import 'package:folio/shared/widgets/glass.dart';

import 'header_folders.dart';

class SortSelectorDelegate extends SliverPersistentHeaderDelegate {
  final FoldersController controller;
  const SortSelectorDelegate(this.controller);

  static const double _height = 74; // cabeçalho (~34) + caixa do filtro (40)

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox(height: _height, child: SortSelector(controller));
  }

  @override
  bool shouldRebuild(covariant SortSelectorDelegate oldDelegate) => false;
}

class SortSelector extends StatelessWidget {
  final FoldersController controller;
  const SortSelector(this.controller, {super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HeaderFolders(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SizedBox(
            height: 40,
            child: GlassBox(
              radius: 20,
              blur: 22,
              borderColor: AppColors.line,
              innerHighlight: true,
              highlightColor: Colors.white.withValues(alpha: 0.11),
              highlightSpread: 1,
              child: ValueListenableBuilder<FoldersFilter>(
                valueListenable: controller.filter,
                builder: (context, filter, _) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Segment(
                        label: 'Mais imagens',
                        selected: filter == FoldersFilter.moreImages,
                        onTap: () =>
                            controller.setFilter(FoldersFilter.moreImages),
                      ),
                      const _Divider(),
                      _Segment(
                        label: 'A-Z',
                        selected: filter == FoldersFilter.az,
                        onTap: () => controller.setFilter(FoldersFilter.az),
                      ),
                      const _Divider(),
                      _Segment(
                        label: 'Recentes',
                        selected: filter == FoldersFilter.recent,
                        onTap: () => controller.setFilter(FoldersFilter.recent),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        SizedBox(height: 8),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return const VerticalDivider(width: 1, thickness: 1, color: AppColors.line);
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          color: selected ? AppColors.secContainer : Colors.transparent,
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(Icons.check, size: 14, color: AppColors.onSecContainer),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: selected
                      ? AppColors.onSecContainer
                      : AppColors.onSecContainer.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
