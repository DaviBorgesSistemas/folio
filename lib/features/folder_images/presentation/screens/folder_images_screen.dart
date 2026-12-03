import 'dart:io';

import 'package:flutter/material.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/core/utils/format.dart';
import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:folio/features/folder_images/data/folder_images_loader.dart';
import 'package:folio/features/folder_images/presentation/widgets/folder_menu.dart';
import 'package:folio/features/folder_images/presentation/widgets/selection_bar.dart';
import 'package:folio/features/folders/presentation/screens/widgets/photos_loading.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';

class FolderImagesScreen extends StatefulWidget {
  const FolderImagesScreen(this.row, {super.key});

  final ScanRow row;

  @override
  State<FolderImagesScreen> createState() => _FolderImagesScreenState();
}

class _FolderImagesScreenState extends State<FolderImagesScreen> {
  final _favoritesRepository = getIt<FavoritesRepository>();
  List<FolderImage>? _images;
  var _favorites = <String>{};
  var _sort = const SortOption(SortBy.created, ascending: false);
  var _columns = 3;
  Set<String>? _selected;

  bool get _isSelecting => _selected != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final favorites = await _favoritesRepository.list();
    final images = widget.row.isFavorites
        ? [
            for (final path in favorites.reversed)
              if (File(path).existsSync()) _stub(path),
          ]
        : await loadFolderImages(widget.row.path);
    if (!mounted) return;
    setState(() {
      _favorites = favorites.toSet();
      _images = images;
    });
  }

  FolderImage _stub(String path) {
    final stat = File(path).statSync();
    return FolderImage(
      path: path,
      modified: stat.modified,
      created: stat.changed,
      size: stat.size,
    );
  }

  List<FolderImage> get _sorted {
    final list = List.of(_images ?? const <FolderImage>[]);
    int Function(FolderImage, FolderImage) compare;
    switch (_sort.by) {
      case SortBy.created:
        compare = (a, b) => a.created.compareTo(b.created);
      case SortBy.name:
        compare = (a, b) =>
            a.name.toLowerCase().compareTo(b.name.toLowerCase());
      case SortBy.size:
        compare = (a, b) => a.size.compareTo(b.size);
      case SortBy.modified:
        compare = (a, b) => a.modified.compareTo(b.modified);
    }
    list.sort(_sort.ascending ? compare : (a, b) => compare(b, a));
    return list;
  }

  void _toggleSelected(String path) {
    final selected = _selected;
    if (selected == null) return;
    setState(() {
      if (!selected.remove(path)) selected.add(path);
    });
  }

  Future<void> _favoriteSelected() async {
    final selected = _selected;
    if (selected == null || selected.isEmpty) return;
    final allFavorite = selected.every(_favorites.contains);
    for (final path in selected) {
      if (_favorites.contains(path) == allFavorite) {
        await _favoritesRepository.toggle(path);
      }
    }
    final favorites = await _favoritesRepository.list();
    if (!mounted) return;
    setState(() {
      _favorites = favorites.toSet();
      _selected = null;
    });
    _showMessage(
      allFavorite ? 'Removidas das favoritas' : 'Adicionadas às favoritas',
    );
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final images = _images;
    final count = images?.length ?? widget.row.count;
    return PopScope(
      canPop: !_isSelecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _selected = null);
      },
      child: Scaffold(
        appBar: _buildAppBar(count),
        body: images == null
            ? const PhotosLoading()
            : Stack(
                children: [
                  _buildGrid(),
                  if (_isSelecting)
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 14,
                      child: SelectionBar(
                        enabled: _selected!.isNotEmpty,
                        onFavorite: _favoriteSelected,
                        onDelete: () => _showMessage(
                          'Excluir ainda não está disponível no app',
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(int count) {
    if (_isSelecting) {
      final n = _selected!.length;
      return AppBar(
        toolbarHeight: 64,
        leading: IconButton(
          tooltip: 'Sair da seleção',
          icon: const Icon(Icons.close),
          onPressed: () => setState(() => _selected = null),
        ),
        title: Text(
          n == 0
              ? 'Selecionar itens'
              : '$n ${pluralize(n, 'selecionada', 'selecionadas')}',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
      );
    }
    return AppBar(
      toolbarHeight: 64,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.row.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          Text(
            '${formatCount(count)} ${pluralize(count, 'imagem', 'imagens')}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
      actions: [
        FolderMenu(
          onSelect: () => setState(() => _selected = <String>{}),
          onSort: () async {
            final result = await showSortDialog(context, _sort);
            if (result != null) setState(() => _sort = result);
          },
          onColumns: () async {
            final result = await showColumnsSheet(context, _columns);
            if (result != null) setState(() => _columns = result);
          },
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildGrid() {
    final images = _sorted;
    if (images.isEmpty) {
      return const Center(
        child: Text(
          'Esta pasta está vazia.',
          style: TextStyle(fontSize: 16, color: AppColors.muted),
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 96),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _columns,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
      ),
      itemCount: images.length,
      itemBuilder: (context, index) {
        final path = images[index].path;
        return _ImageTile(
          path,
          decodeWidth: (1080 / _columns).round(),
          isFavorite: _favorites.contains(path),
          isSelecting: _isSelecting,
          isSelected: _selected?.contains(path) ?? false,
          onTap: () => _toggleSelected(path),
          onLongPress: () {
            if (_isSelecting) return;
            setState(() => _selected = {path});
          },
        );
      },
    );
  }
}

class _ImageTile extends StatelessWidget {
  const _ImageTile(
    this.path, {
    required this.decodeWidth,
    required this.isFavorite,
    required this.isSelecting,
    required this.isSelected,
    required this.onTap,
    required this.onLongPress,
  });

  final String path;
  final int decodeWidth;
  final bool isFavorite;
  final bool isSelecting;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isSelecting ? onTap : null,
      onLongPress: onLongPress,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: isSelected ? 0.6 : 1,
              child: Image.file(
                File(path),
                fit: BoxFit.cover,
                cacheWidth: decodeWidth,
                errorBuilder: (_, _, _) =>
                    ColoredBox(color: Colors.white.withValues(alpha: 0.06)),
              ),
            ),
            if (isSelecting)
              Positioned(left: 8, top: 8, child: _SelectCircle(isSelected)),
            if (isFavorite)
              const Positioned(
                right: 8,
                bottom: 8,
                child: Icon(
                  Icons.favorite,
                  size: 18,
                  color: AppColors.accent,
                  shadows: [Shadow(blurRadius: 4, color: Color(0xA6000000))],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SelectCircle extends StatelessWidget {
  const _SelectCircle(this.selected);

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
