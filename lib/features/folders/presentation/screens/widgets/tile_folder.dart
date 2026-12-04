import 'package:folio/shared/widgets/shimmer_box.dart';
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
    this.asRow = false,
  });

  /// Linha da visão em lista (capa à esquerda, nome e contagem, seta).
  final bool asRow;

  final ScanRow row;
  final List<ScanRow> destinations;
  final LibraryListener? listener;
  final VoidCallback? onReturn;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label:
          'Álbum ${row.name}, ${row.count} '
          '${row.count == 1 ? 'imagem' : 'imagens'}',
      excludeSemantics: true,
      child: GestureDetector(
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
        child: asRow
            ? _FolderRow(row)
            : GlassBox(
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
      ),
    );
  }
}

class _FolderRow extends StatelessWidget {
  const _FolderRow(this.row);

  final ScanRow row;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        spacing: 24,
        children: [
          SizedBox.square(
            dimension: 104,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: row.covers.isEmpty
                        ? const _EmptyCover()
                        : _CoverImage(row.covers.first),
                  ),
                ),
                if (row.isFavorites)
                  const Positioned(left: 8, bottom: 8, child: _FavoriteBadge()),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                Text(
                  formatCount(row.count),
                  style: TextStyle(fontSize: 18, color: AppColors.muted),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, size: 32, color: AppColors.muted),
        ],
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
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.text,
          ),
        ),
        Text(
          '${formatCount(row.count)} $imagesLabel',
          style: TextStyle(fontSize: 14, color: AppColors.muted),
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
      frameBuilder: thumbFrameBuilder,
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
      color: AppColors.text.withValues(alpha: AppColors.isDark ? 0.06 : 0.09),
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
        color: AppColors.isDark
            ? Colors.black.withValues(alpha: 0.45)
            : AppColors.surface,
        border: Border.all(
          color: AppColors.isDark
              ? Colors.white.withValues(alpha: 0.15)
              : AppColors.line,
        ),
      ),
      child: SizedBox.square(
        dimension: 32,
        child: Icon(Icons.favorite, size: 16, color: AppColors.accent),
      ),
    );
  }
}
