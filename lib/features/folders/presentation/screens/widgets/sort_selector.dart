import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/features/folders/presentation/screens/folders_controller.dart';
import 'package:folio/features/folders/presentation/screens/widgets/header_folders.dart';
import 'package:folio/shared/widgets/glass.dart';

class SortSelector extends StatelessWidget {
  const SortSelector(this.controller, {super.key});

  final FoldersController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HeaderFolders(controller),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SizedBox(
            height: 40,
            child: GlassBox(
              radius: 20,
              borderColor: AppColors.line,
              innerHighlight: true,
              highlightColor: Colors.white.withValues(alpha: 0.11),
              highlightSpread: 1,
              child: _FilterSegments(controller),
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _FilterSegments extends StatelessWidget {
  const _FilterSegments(this.controller);

  final FoldersController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<FoldersFilter>(
      valueListenable: controller.filter,
      builder: (context, selectedFilter, _) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Segment(
              label: 'Mais imagens',
              selected: selectedFilter == FoldersFilter.moreImages,
              onTap: () => controller.setFilter(FoldersFilter.moreImages),
            ),
            const _SegmentDivider(),
            _Segment(
              label: 'A-Z',
              selected: selectedFilter == FoldersFilter.az,
              onTap: () => controller.setFilter(FoldersFilter.az),
            ),
            const _SegmentDivider(),
            _Segment(
              label: 'Recentes',
              selected: selectedFilter == FoldersFilter.recent,
              onTap: () => controller.setFilter(FoldersFilter.recent),
            ),
          ],
        );
      },
    );
  }
}

class _SegmentDivider extends StatelessWidget {
  const _SegmentDivider();

  @override
  Widget build(BuildContext context) {
    return const VerticalDivider(width: 1, thickness: 1, color: AppColors.line);
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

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
                const Icon(
                  Icons.check,
                  size: 14,
                  color: AppColors.onSecContainer,
                ),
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
