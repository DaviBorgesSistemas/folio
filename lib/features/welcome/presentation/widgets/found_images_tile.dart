import 'package:flutter/material.dart';
import 'package:folio/core/assets/app_images.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/shared/widgets/glass.dart';

const _sampleFolderName = 'WhatsApp';
const _sampleImageCount = '1500';
const _sampleFoldersFoundLabel = '8 pastas encontradas';

class FoundImagesTile extends StatelessWidget {
  const FoundImagesTile({super.key});

  @override
  Widget build(BuildContext context) {
    return const Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 46),
          child: GlassBox(padding: EdgeInsets.all(16), child: _FolderPreview()),
        ),
        Positioned(bottom: -12, right: 14, child: _FoldersFoundBadge()),
      ],
    );
  }
}

class _FolderPreview extends StatelessWidget {
  const _FolderPreview();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Row(
          children: [
            Icon(Icons.folder_outlined, size: 20, color: AppColors.accent),
            SizedBox(width: 8),
            Text(
              _sampleFolderName,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.text,
                fontWeight: FontWeight.bold,
              ),
            ),
            Spacer(),
            Text(
              _sampleImageCount,
              style: TextStyle(fontSize: 14, color: AppColors.muted),
            ),
          ],
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 3,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            for (final path in AppImages.backgrounds)
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AppImages.asset(path, fit: BoxFit.cover),
              ),
          ],
        ),
      ],
    );
  }
}

class _FoldersFoundBadge extends StatelessWidget {
  const _FoldersFoundBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(36),
        color: AppColors.accent,
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.folder_special_rounded, color: AppColors.onAccentStrong),
          SizedBox(width: 6),
          Text(
            _sampleFoldersFoundLabel,
            style: TextStyle(
              color: AppColors.onAccentStrong,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
