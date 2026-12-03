import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/core/utils/format.dart';
import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:folio/features/folder_images/data/folder_images_loader.dart';
import 'package:folio/features/trash/domain/repositories/trash_repository.dart';
import 'package:folio/features/viewer/presentation/widgets/image_info_sheet.dart';
import 'package:folio/features/viewer/presentation/widgets/viewer_action_bar.dart';
import 'package:folio/features/viewer/presentation/widgets/zoomable_image.dart';
import 'package:folio/shared/widgets/folio_snackbar.dart';

const _stage = Color(0xFF0A0A0B);

/// Tag usada no Hero entre a miniatura da grade e o visualizador.
String imageHeroTag(String path) => 'image:$path';

/// Abre o visualizador com transição em fade; a imagem "voa" via Hero.
Route<void> imageViewerRoute(ImageViewerScreen screen) =>
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, _, _) => screen,
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      ),
    );

class ImageViewerScreen extends StatefulWidget {
  const ImageViewerScreen({
    super.key,
    required this.images,
    required this.initialIndex,
    required this.favorites,
    this.onFavorites,
    this.onRemoved,
    this.onRestored,
  });

  final List<FolderImage> images;
  final int initialIndex;
  final Set<String> favorites;
  final void Function(List<String> favoritePaths)? onFavorites;
  final void Function(List<TrashEntry> entries)? onRemoved;
  final void Function(List<TrashEntry> entries)? onRestored;

  @override
  State<ImageViewerScreen> createState() => _ImageViewerScreenState();
}

class _ImageViewerScreenState extends State<ImageViewerScreen> {
  final _favoritesRepository = getIt<FavoritesRepository>();
  final _trash = getIt<TrashRepository>();
  late final List<FolderImage> _images = List.of(widget.images);
  late final Set<String> _favorites = {...widget.favorites};
  late final PageController _pages = PageController(
    initialPage: widget.initialIndex,
  );
  late int _index = widget.initialIndex;
  var _isZoomed = false;
  final _turns = <String, int>{};

  FolderImage get _current => _images[_index];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _rotate() {
    final path = _current.path;
    setState(() => _turns[path] = ((_turns[path] ?? 0) + 1) % 4);
  }

  Future<void> _toggleFavorite() async {
    final path = _current.path;
    final isNowFavorite = await _favoritesRepository.toggle(path);
    final all = await _favoritesRepository.list();
    if (!mounted) return;
    setState(() {
      isNowFavorite ? _favorites.add(path) : _favorites.remove(path);
    });
    widget.onFavorites?.call(all);
    showFolioSnackBar(
      context,
      isNowFavorite ? 'Adicionada às favoritas' : 'Removida das favoritas',
    );
  }

  Future<void> _delete() async {
    final image = _current;
    final position = _index;
    final moved = await _trash.moveToTrash([image.path]);
    if (!mounted || moved.isEmpty) return;
    widget.onRemoved?.call(moved);
    if (_images.length == 1) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _images.removeAt(position);
        _index = position.clamp(0, _images.length - 1);
        _isZoomed = false;
      });
    }
    if (!mounted) return;
    showFolioSnackBar(
      context,
      'Imagem excluída',
      actionLabel: 'Desfazer',
      onAction: () async {
        await _trash.restore(moved);
        widget.onRestored?.call(moved);
        if (!mounted) return;
        setState(() {
          _images.insert(position.clamp(0, _images.length), image);
          _index = position.clamp(0, _images.length - 1);
        });
        if (_pages.hasClients) _pages.jumpToPage(_index);
      },
    );
  }

  void _comingSoon(String what) =>
      showFolioSnackBar(context, '$what ainda não está disponível');

  @override
  Widget build(BuildContext context) {
    final image = _current;
    final isFavorite = _favorites.contains(image.path);
    return Scaffold(
      backgroundColor: _stage,
      body: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _pages,
            physics: _isZoomed
                ? const NeverScrollableScrollPhysics()
                : const PageScrollPhysics(),
            itemCount: _images.length,
            onPageChanged: (i) => setState(() {
              _index = i;
              _isZoomed = false;
            }),
            itemBuilder: (context, i) => ZoomableImage(
              key: ValueKey(_images[i].path),
              path: _images[i].path,
              heroTag: imageHeroTag(_images[i].path),
              quarterTurns: _turns[_images[i].path] ?? 0,
              onZoomChanged: (zoomed) {
                if (i == _index && zoomed != _isZoomed) {
                  setState(() => _isZoomed = zoomed);
                }
              },
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _TopBar(
              date: formatImageDate(image.modified),
              position: '${_index + 1} de ${_images.length}',
              isFavorite: isFavorite,
              onRotate: _rotate,
              onFavorite: _toggleFavorite,
              onInfo: () => showImageInfoSheet(context, image),
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 14 + MediaQuery.viewPaddingOf(context).bottom,
            child: ViewerActionBar(
              onShare: () => _comingSoon('Compartilhar'),
              onLock: () => _comingSoon('Bloquear'),
              onDelete: _delete,
              onEdit: () => _comingSoon('Editar'),
              onMore: () => _comingSoon('Mais opções'),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.date,
    required this.position,
    required this.isFavorite,
    required this.onRotate,
    required this.onFavorite,
    required this.onInfo,
  });

  final String date;
  final String position;
  final bool isFavorite;
  final VoidCallback onRotate;
  final VoidCallback onFavorite;
  final VoidCallback onInfo;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xCC0A0A0B), Color(0x000A0A0B)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 72,
          child: Row(
            children: [
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Voltar',
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      date,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      position,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Girar 90°',
                icon: const Icon(Icons.rotate_right),
                onPressed: onRotate,
              ),
              IconButton(
                tooltip: isFavorite ? 'Remover das favoritas' : 'Favoritar',
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: isFavorite ? AppColors.accent : null,
                ),
                onPressed: onFavorite,
              ),
              IconButton(
                tooltip: 'Informações',
                icon: const Icon(Icons.info_outline),
                onPressed: onInfo,
              ),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Hoje 14:32", "Ontem 09:10" ou "04/11/2026".
String formatImageDate(DateTime date) {
  String two(int n) => n.toString().padLeft(2, '0');
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(date.year, date.month, date.day);
  final diff = today.difference(day).inDays;
  final time = '${two(date.hour)}:${two(date.minute)}';
  if (diff == 0) return 'Hoje $time';
  if (diff == 1) return 'Ontem $time';
  return '${two(date.day)}/${two(date.month)}/${date.year}';
}

/// Dimensões reais da imagem (decodificada pelo Flutter).
Future<Size?> imageSize(String path) {
  final completer = Completer<Size?>();
  final stream = FileImage(File(path)).resolve(ImageConfiguration.empty);
  late ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      completer.complete(
        Size(info.image.width.toDouble(), info.image.height.toDouble()),
      );
      stream.removeListener(listener);
    },
    onError: (_, _) {
      completer.complete(null);
      stream.removeListener(listener);
    },
  );
  stream.addListener(listener);
  return completer.future;
}

/// Formata bytes como "412,5 KB" ou "3,2 MB".
String formatBytes(int bytes) {
  String one(double v) => v.toStringAsFixed(1).replaceAll('.', ',');
  if (bytes >= 1024 * 1024) return '${one(bytes / (1024 * 1024))} MB';
  return '${one(bytes / 1024)} KB';
}

String formatImageCount(int n) =>
    '${formatCount(n)} ${pluralize(n, 'imagem', 'imagens')}';
