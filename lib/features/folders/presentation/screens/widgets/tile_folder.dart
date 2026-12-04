import 'package:flutter/material.dart';
import 'package:folio/shared/media/media_image.dart';
import 'package:folio/core/navigation/fade_route.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/core/utils/format.dart';
import 'package:folio/features/folder_images/presentation/screens/folder_images_screen.dart';
import 'package:folio/features/folders/domain/entities/library_listener.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/shared/widgets/glass.dart';

class TileFolder extends StatelessWidget {
  const TileFolder(
    this.row, {
    super.key,
    this.listener,
    this.onReturn,
    this.destinations = const [],
  });

  final ScanRow row;
  final List<ScanRow> destinations;
  final LibraryListener? listener;
  final VoidCallback? onReturn;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        await Navigator.of(context).push(
          FadeRoute(
            FolderImagesScreen(
              row,
              listener: listener,
              destinations: destinations,
            ),
          ),
        );
        onReturn?.call();
      },
      child: GlassBox(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Center(
                child: _CoverMosaic(
                  covers: row.covers,
                  showFavorite: row.isFavorites,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _FolderCaption(row),
            ),
          ],
        ),
      ),
    );
  }
}

class _FolderCaption extends StatelessWidget {
  const _FolderCaption(this.row);

  final ScanRow row;

  @override
  Widget build(BuildContext context) {
    final imagesLabel = pluralize(row.count, 'imagem', 'imagens');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          row.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.text,
          ),
        ),
        Text(
          '${formatCount(row.count)} $imagesLabel',
          style: const TextStyle(fontSize: 14, color: AppColors.muted),
        ),
      ],
    );
  }
}

class _CoverMosaic extends StatelessWidget {
  const _CoverMosaic({required this.covers, required this.showFavorite});

  final List<String> covers;
  final bool showFavorite;

  static const _gap = 2.0;
  static const _cornerRadius = Radius.circular(20);

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        children: [
          Positioned.fill(child: _grid()),
          if (showFavorite)
            const Positioned(left: 8, bottom: 8, child: _FavoriteBadge()),
        ],
      ),
    );
  }

  Widget _grid() {
    return Column(
      spacing: _gap,
      children: [
        Expanded(
          child: Row(
            spacing: _gap,
            children: [
              _cover(0, const BorderRadius.only(topLeft: _cornerRadius)),
              _cover(1, const BorderRadius.only(topRight: _cornerRadius)),
            ],
          ),
        ),
        Expanded(
          child: Row(
            spacing: _gap,
            children: [
              _cover(2, const BorderRadius.only(bottomLeft: _cornerRadius)),
              _cover(3, const BorderRadius.only(bottomRight: _cornerRadius)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _cover(int index, BorderRadius borderRadius) {
    return Expanded(
      child: ClipRRect(
        borderRadius: borderRadius,
        child: index < covers.length
            ? _CoverImage(covers[index])
            : const _EmptyCover(),
      ),
    );
  }
}

class _CoverImage extends StatelessWidget {
  const _CoverImage(this.path);

  final String path;

  static const _decodeWidth = 300;

  @override
  Widget build(BuildContext context) {
    return Image(
      image: mediaImage(path, cacheWidth: _decodeWidth),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => const _EmptyCover(),
    );
  }
}

class _EmptyCover extends StatelessWidget {
  const _EmptyCover();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.white.withValues(alpha: 0.06),
      child: const SizedBox.expand(),
    );
  }
}

class _FavoriteBadge extends StatelessWidget {
  const _FavoriteBadge();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.black.withValues(alpha: 0.45),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: const SizedBox.square(
        dimension: 32,
        child: Icon(Icons.favorite, size: 16, color: AppColors.accent),
      ),
    );
  }
}
