import 'dart:io';

import 'package:flutter/material.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/core/utils/format.dart';
import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:folio/features/folder_images/data/folder_images_loader.dart';
import 'package:folio/features/folders/domain/entities/library_listener.dart';
import 'package:folio/features/viewer/presentation/screens/image_viewer_screen.dart';
import 'package:folio/features/folder_images/presentation/widgets/folder_menu.dart';
import 'package:folio/features/folder_images/presentation/widgets/selection_bar.dart';
import 'package:folio/features/folders/presentation/screens/widgets/photos_loading.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/trash/domain/repositories/trash_repository.dart';
import 'package:folio/shared/widgets/folio_snackbar.dart';

class FolderImagesScreen extends StatefulWidget {
  const FolderImagesScreen(this.row, {super.key, this.listener});

  final ScanRow row;

  /// Avisa a tela anterior, na hora, de exclusões e favoritas.
  final LibraryListener? listener;

  @override
  State<FolderImagesScreen> createState() => _FolderImagesScreenState();
}

class _FolderImagesScreenState extends State<FolderImagesScreen> {
  final _favoritesRepository = getIt<FavoritesRepository>();
  final _trash = getIt<TrashRepository>();
  List<FolderImage>? _images;
  var _favorites = <String>{};
  var _sort = const SortOption(SortBy.created, ascending: false);
  var _columns = 3;
  Set<String>? _selected;
  String? _query;
  final _queryController = TextEditingController();
  final _queryFocus = FocusNode();

  bool get _isSelecting => _selected != null;
  bool get _isSearching => _query != null;

  @override
  void dispose() {
    _queryController.dispose();
    _queryFocus.dispose();
    super.dispose();
  }

  void _openSearch() {
    setState(() => _query = '');
    _queryFocus.requestFocus();
  }

  void _closeSearch() {
    _queryController.clear();
    _queryFocus.unfocus();
    setState(() => _query = null);
  }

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
    final term = (_query ?? '').trim().toLowerCase();
    final list = [
      for (final image in _images ?? const <FolderImage>[])
        if (term.isEmpty || image.name.toLowerCase().contains(term)) image,
    ];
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

  void _openViewer(List<FolderImage> images, int index) {
    Navigator.of(context).push(
      imageViewerRoute(
        ImageViewerScreen(
          images: images,
          initialIndex: index,
          favorites: _favorites,
          onFavorites: (paths) {
            setState(() => _favorites = paths.toSet());
            widget.listener?.onFavorites?.call(paths);
          },
          onRemoved: (entries) {
            final gone = {for (final e in entries) e.originalPath};
            setState(() {
              _images = _images?.where((i) => !gone.contains(i.path)).toList();
            });
            widget.listener?.onRemoved?.call(gone);
          },
          onRestored: (entries) {
            widget.listener?.onRestored?.call([
              for (final e in entries) e.originalPath,
            ]);
            _load();
          },
        ),
      ),
    );
  }

  void _toggleSelected(String path) {
    final selected = _selected;
    if (selected == null) return;
    setState(() {
      if (!selected.remove(path)) selected.add(path);
    });
  }

  /// Seleciona todas as imagens; se já estiverem todas selecionadas, limpa.
  void _toggleSelectAll() {
    final all = [
      for (final image in _images ?? const <FolderImage>[]) image.path,
    ];
    final selected = _selected;
    if (selected == null) return;
    setState(() {
      if (selected.length == all.length) {
        selected.clear();
      } else {
        selected.addAll(all);
      }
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
    widget.listener?.onFavorites?.call(favorites);
    _showMessage(
      allFavorite ? 'Removidas das favoritas' : 'Adicionadas às favoritas',
    );
  }

  Future<void> _deleteSelected() async {
    final selected = _selected;
    if (selected == null || selected.isEmpty) return;
    final moved = await _trash.moveToTrash(selected.toList());
    if (!mounted) return;
    final gone = {for (final entry in moved) entry.originalPath};
    setState(() {
      _images = _images?.where((image) => !gone.contains(image.path)).toList();
      _selected = null;
    });
    widget.listener?.onRemoved?.call(gone);
    final n = moved.length;
    showFolioSnackBar(
      context,
      n == 1 ? 'Imagem excluída' : '$n imagens excluídas',
      actionLabel: 'Desfazer',
      onAction: () async {
        await _trash.restore(moved);
        widget.listener?.onRestored?.call(gone);
        await _load();
      },
    );
  }

  void _showMessage(String text) => showFolioSnackBar(context, text);

  @override
  Widget build(BuildContext context) {
    final images = _images;
    final count = images?.length ?? widget.row.count;
    return PopScope(
      canPop: !_isSelecting && !_isSearching,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_isSelecting) {
          setState(() => _selected = null);
        } else {
          _closeSearch();
        }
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
                      bottom: 14 + MediaQuery.viewPaddingOf(context).bottom,
                      child: SelectionBar(
                        enabled: _selected!.isNotEmpty,
                        onFavorite: _favoriteSelected,
                        onDelete: _deleteSelected,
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
        actions: [
          IconButton(
            tooltip: 'Selecionar tudo',
            icon: const Icon(Icons.select_all),
            onPressed: _toggleSelectAll,
          ),
          const SizedBox(width: 8),
        ],
      );
    }
    if (_isSearching) return _buildSearchBar();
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
        IconButton(
          tooltip: 'Buscar por nome',
          icon: const Icon(Icons.search),
          onPressed: _openSearch,
        ),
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

  PreferredSizeWidget _buildSearchBar() {
    return AppBar(
      toolbarHeight: 64,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      title: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.glassTint,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: Row(
                spacing: 12,
                children: [
                  const Icon(Icons.search, color: AppColors.muted),
                  Expanded(
                    child: TextField(
                      controller: _queryController,
                      focusNode: _queryFocus,
                      autofocus: true,
                      cursorColor: AppColors.accent,
                      textInputAction: TextInputAction.search,
                      style: const TextStyle(fontSize: 16),
                      decoration: const InputDecoration(
                        hintText: 'Nome',
                        hintStyle: TextStyle(color: AppColors.muted),
                        border: InputBorder.none,
                        isCollapsed: true,
                      ),
                      onChanged: (text) => setState(() => _query = text),
                    ),
                  ),
                  if ((_query ?? '').isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _queryController.clear();
                        setState(() => _query = '');
                      },
                      child: const Icon(
                        Icons.cancel,
                        size: 22,
                        color: AppColors.muted,
                      ),
                    ),
                ],
              ),
            ),
          ),
          TextButton(
            onPressed: _closeSearch,
            child: const Text(
              'Cancelar',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid() {
    final images = _sorted;
    if (images.isEmpty) {
      return Center(
        child: Text(
          _isSearching ? 'Nenhuma imagem encontrada' : 'Esta pasta está vazia.',
          style: TextStyle(fontSize: 16, color: AppColors.muted),
        ),
      );
    }
    return GridView.builder(
      padding: EdgeInsets.fromLTRB(
        8,
        4,
        8,
        96 + MediaQuery.viewPaddingOf(context).bottom,
      ),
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
          label: _isSearching ? images[index].name : null,
          highlight: (_query ?? '').trim(),
          isFavorite: _favorites.contains(path),
          isSelecting: _isSelecting,
          isSelected: _selected?.contains(path) ?? false,
          onTap: () =>
              _isSelecting ? _toggleSelected(path) : _openViewer(images, index),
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
    required this.label,
    required this.highlight,
    required this.isFavorite,
    required this.isSelecting,
    required this.isSelected,
    required this.onTap,
    required this.onLongPress,
  });

  final String path;
  final int decodeWidth;
  final String? label;
  final String highlight;
  final bool isFavorite;
  final bool isSelecting;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: isSelected ? 0.6 : 1,
              child: Hero(
                tag: imageHeroTag(path),
                child: Image.file(
                  File(path),
                  fit: BoxFit.cover,
                  cacheWidth: decodeWidth,
                  errorBuilder: (_, _, _) =>
                      ColoredBox(color: Colors.white.withValues(alpha: 0.06)),
                ),
              ),
            ),
            if (label != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _NameLabel(label!, highlight),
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

/// Nome do arquivo sobre a miniatura, com o trecho buscado em destaque.
class _NameLabel extends StatelessWidget {
  const _NameLabel(this.name, this.term);

  final String name;
  final String term;

  @override
  Widget build(BuildContext context) {
    const base = TextStyle(fontSize: 12, color: Colors.white);
    final lower = name.toLowerCase();
    final at = term.isEmpty ? -1 : lower.indexOf(term.toLowerCase());
    final spans = at < 0
        ? [TextSpan(text: name)]
        : [
            TextSpan(text: name.substring(0, at)),
            TextSpan(
              text: name.substring(at, at + term.length),
              style: const TextStyle(
                backgroundColor: AppColors.accent,
                color: AppColors.onAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
            TextSpan(text: name.substring(at + term.length)),
          ];
    return Container(
      color: const Color(0x99000000),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Text.rich(
        TextSpan(style: base, children: spans),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
