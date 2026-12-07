import 'package:folio/shared/widgets/pull_to_refresh.dart';
import 'package:folio/shared/widgets/shimmer_box.dart';
import 'package:folio/features/folder_images/domain/entities/sort_option.dart';
import 'package:folio/core/utils/media_type.dart';
import 'package:folio/core/logging/app_log.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:folio/shared/media/media_image.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/platform/media_sync.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/core/utils/format.dart';
import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:folio/features/editor/presentation/screens/image_editor_screen.dart';
import 'package:folio/features/folder_images/data/folder_images_loader.dart';
import 'package:folio/features/folder_images/data/image_file_operations.dart';
import 'package:folio/features/folder_images/presentation/screens/collage_screen.dart';
import 'package:folio/features/folder_images/presentation/widgets/folder_action_dialogs.dart';
import 'package:folio/features/viewer/presentation/widgets/image_info_sheet.dart';
import 'package:folio/features/folders/domain/entities/library_listener.dart';
import 'package:folio/features/viewer/presentation/screens/image_viewer_screen.dart';
import 'package:folio/features/folder_images/presentation/widgets/folder_menu.dart';
import 'package:folio/features/folder_images/presentation/widgets/selection_bar.dart';
import 'package:folio/features/folders/presentation/screens/widgets/photos_loading.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/trash/domain/repositories/trash_repository.dart';
import 'package:folio/shared/widgets/delete_sheet.dart';
import 'package:folio/shared/widgets/folio_snackbar.dart';
import 'package:folio/shared/widgets/select_circle.dart';
import 'package:share_plus/share_plus.dart';

class FolderImagesScreen extends StatefulWidget {
  const FolderImagesScreen(
    this.row, {
    super.key,
    this.listener,
    this.destinations = const [],
  });

  final ScanRow row;

  /// Pastas do aparelho disponíveis para copiar ou mover imagens.
  final List<ScanRow> destinations;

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
  late var _row = widget.row;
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
    final images = _row.isFavorites
        ? [
            for (final path in favorites.reversed)
              if (File(path).existsSync()) _stub(path),
          ]
        : await loadFolderImages(_row.path);
    if (!mounted) return;
    setState(() {
      _favorites = favorites.toSet();
      _images = images;
    });
  }

  /// Relê a pasta e conta à tela anterior o que mudou por fora do app.
  Future<void> _refresh() async {
    Set<String> paths() => {
      for (final i in _images ?? const <FolderImage>[]) i.path,
    };
    final before = paths();
    await _load();
    if (!mounted) return;
    if (_row.isFavorites) {
      widget.listener?.onFavorites?.call(await _favoritesRepository.list());
      return;
    }
    final after = paths();
    widget.listener?.onRemoved?.call(before.difference(after));
    widget.listener?.onRestored?.call(after.difference(before));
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

  void _openViewer(
    List<FolderImage> images,
    int index, {
    bool autoPlay = false,
    int interval = 3,
  }) {
    Navigator.of(context).push(
      imageViewerRoute(
        ImageViewerScreen(
          images: images,
          initialIndex: index,
          autoPlay: autoPlay,
          slideshowSeconds: interval,
          favorites: _favorites,
          destinations: widget.destinations,
          onChanged: (removed, added) {
            if (removed.isNotEmpty) widget.listener?.onRemoved?.call(removed);
            widget.listener?.onRestored?.call(added);
            _load();
          },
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

  Future<void> _openCollage() async {
    final paths = [
      for (final i in _images ?? const <FolderImage>[])
        if (_selected?.contains(i.path) ?? false) i.path,
    ];
    if (paths.length < 2) return;
    final saved = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => CollageScreen(
          paths: paths,
          saveDir: _row.isFavorites ? File(paths.first).parent.path : _row.path,
        ),
      ),
    );
    if (saved == null || !mounted) return;
    setState(() => _selected = null);
    widget.listener?.onRestored?.call([saved]);
    await _load();
    if (mounted) _showMessage('Colagem salva');
  }

  var _slideshowSeconds = 3;

  Future<void> _startSlideshow() async {
    final images = _sorted;
    if (images.isEmpty) return;
    final seconds = await showSlideshowIntervalDialog(
      context,
      _slideshowSeconds,
    );
    if (seconds == null || !mounted) return;
    _slideshowSeconds = seconds;
    // Como entrar na primeira imagem do álbum e ir passando.
    const start = 0;
    _openViewer(images, start, autoPlay: true, interval: seconds);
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

  void _onMore(MoreAction action) {
    switch (action) {
      case MoreAction.copyTo:
        _transferSelected(move: false);
      case MoreAction.moveTo:
        _transferSelected(move: true);
      case MoreAction.rename:
        _renameSelected();
      case MoreAction.favorite:
        _favoriteSelected();
      case MoreAction.edit:
        _editSelected();
      case MoreAction.setAs:
        _showMessage('Definir como ainda não está disponível');
      case MoreAction.collage:
        _openCollage();
      case MoreAction.info:
        final chosen = [
          for (final i in _images ?? const <FolderImage>[])
            if (_selected?.contains(i.path) ?? false) i,
        ];
        if (chosen.length == 1) {
          showImageInfoSheet(context, chosen.first);
        } else if (chosen.isNotEmpty) {
          showSelectionInfoSheet(context, chosen);
        }
    }
  }

  /// Favoritas seguem o arquivo quando ele muda de caminho.
  Future<void> _carryFavorites(Map<String, String> moved) async {
    for (final entry in moved.entries) {
      if (!_favorites.contains(entry.key)) continue;
      await _favoritesRepository.remove(entry.key);
      await _favoritesRepository.add(entry.value);
    }
    final favorites = await _favoritesRepository.list();
    if (!mounted) return;
    setState(() => _favorites = favorites.toSet());
    widget.listener?.onFavorites?.call(favorites);
  }

  Future<void> _transferSelected({required bool move}) async {
    final selected = _selected;
    if (selected == null || selected.isEmpty) return;
    final dest = await showDestinationSheet(
      context,
      title: move ? 'Mover para' : 'Copiar para',
      folders: [
        for (final folder in widget.destinations)
          if (folder.path != _row.path) folder,
      ],
    );
    if (dest == null || !mounted) return;
    final done = <String, String>{};
    try {
      for (final path in selected) {
        done[path] = move
            ? await moveImage(path, dest.path)
            : await copyImage(path, dest.path);
      }
    } catch (e, s) {
      AppLog.error('folder_images_screen', e, s);
      if (mounted) _showMessage('Não foi possível concluir a operação');
    }
    if (!mounted || done.isEmpty) return;
    setState(() {
      if (move) {
        _images = _images?.where((i) => !done.containsKey(i.path)).toList();
      }
      _selected = null;
    });
    if (move) {
      widget.listener?.onRemoved?.call(done.keys);
      await _carryFavorites(done);
      if (_row.isFavorites) await _load();
    }
    widget.listener?.onRestored?.call(done.values);
    if (!mounted) return;
    final n = done.length;
    _showMessage(
      '${move ? 'Movida' : 'Copiada'}${n == 1 ? '' : 's'} '
      '${n == 1 ? '' : '$n imagens '}para ${dest.name}',
    );
  }

  /// Renomeia a pasta (álbum) no aparelho e acompanha os caminhos novos.
  Future<void> _renameFolder() async {
    final newName = await showNameDialog(
      context,
      title: 'Renomear álbum',
      initial: _row.name,
    );
    if (newName == null || newName == _row.name || !mounted) return;
    if (!isValidFileName(newName)) {
      _showMessage('Nome inválido');
      return;
    }
    final parent = _row.path.substring(0, _row.path.lastIndexOf('/'));
    final target = '$parent/$newName';
    if (Directory(target).existsSync()) {
      _showMessage('Já existe uma pasta com esse nome');
      return;
    }
    try {
      await Directory(_row.path).rename(target);
    } catch (e, s) {
      AppLog.error('folder_images_screen', e, s);
      if (mounted) _showMessage('Não foi possível renomear a pasta');
      return;
    }
    final oldImages = [
      for (final i in _images ?? const <FolderImage>[]) i.path,
    ];
    final moved = {
      for (final path in oldImages)
        path: '$target/${path.substring(path.lastIndexOf('/') + 1)}',
    };
    final oldPath = _row.path;
    setState(() {
      _row = ScanRow(
        name: newName,
        path: target,
        count: _row.count,
        isDone: true,
        covers: [for (final c in _row.covers) c.replaceFirst(oldPath, target)],
        modified: _row.modified,
      );
      _images = [
        for (final i in _images ?? const <FolderImage>[])
          FolderImage(
            path: moved[i.path]!,
            modified: i.modified,
            created: i.created,
            size: i.size,
          ),
      ];
    });
    unawaited(MediaSync.scan([...oldImages, ...moved.values]));
    widget.listener?.onRemoved?.call(oldImages);
    widget.listener?.onRestored?.call(moved.values);
    await _carryFavorites(moved);
  }

  Future<void> _renameSelected() async {
    final path = _selected?.singleOrNull;
    if (path == null) return;
    final newName = await showRenameDialog(context, path.split('/').last);
    if (newName == null || !mounted) return;
    final target = await renameImage(path, newName);
    if (!mounted) return;
    if (target == null) {
      _showMessage('Já existe um arquivo com esse nome');
      return;
    }
    setState(() {
      _images = [
        for (final image in _images ?? const <FolderImage>[])
          image.path == path ? _stub(target) : image,
      ];
      _selected = null;
    });
    widget.listener?.onRemoved?.call([path]);
    widget.listener?.onRestored?.call([target]);
    await _carryFavorites({path: target});
  }

  Future<void> _editSelected() async {
    final path = _selected?.singleOrNull;
    if (path == null) return;
    if (isVideoPath(path)) {
      _showMessage('Só é possível editar imagens');
      return;
    }
    final saved = await Navigator.of(
      context,
    ).push<String>(imageEditorRoute(path));
    if (saved == null || !mounted) return;
    setState(() => _selected = null);
    widget.listener?.onRestored?.call([saved]);
    await _load();
    if (mounted) _showMessage('Edição salva como nova imagem');
  }

  Future<void> _shareSelected() async {
    final selected = _selected;
    if (selected == null || selected.isEmpty) return;
    await SharePlus.instance.share(
      ShareParams(files: [for (final path in selected) XFile(path)]),
    );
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
    final choice = await showDeleteSheet(context);
    if (choice == null || !mounted) return;
    final permanent = choice == DeleteChoice.permanent;
    final moved = await runOrWarn(context, () async {
      final moved = await _trash.moveToTrash(selected.toList());
      if (permanent) await _trash.deleteForever(moved);
      return moved;
    }, 'Não foi possível excluir');
    if (moved == null || !mounted) return;
    final gone = {for (final entry in moved) entry.originalPath};
    setState(() {
      _images = _images?.where((image) => !gone.contains(image.path)).toList();
      _selected = null;
    });
    widget.listener?.onRemoved?.call(gone);
    final n = moved.length;
    final message = n == 1 ? 'Imagem excluída' : '$n imagens excluídas';
    if (permanent) {
      _showMessage(message);
      return;
    }
    showFolioSnackBar(
      context,
      message,
      actionLabel: 'Desfazer',
      onAction: () async {
        if (!mounted) return;
        final ok = await tryOrWarn(
          context,
          () => _trash.restore(moved),
          'Não foi possível desfazer',
        );
        if (!ok) return;
        widget.listener?.onRestored?.call(gone);
        await _load();
      },
    );
  }

  void _showMessage(String text) => showFolioSnackBar(context, text);

  @override
  Widget build(BuildContext context) {
    final images = _images;
    final count = images?.length ?? _row.count;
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
            // A grade termina acima da barra de navegação do sistema, que
            // fica sobre o fundo do app em vez de mostrar as imagens por baixo.
            : Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewPaddingOf(context).bottom,
                ),
                child: Stack(
                  children: [
                    _buildGrid(),
                    if (_isSelecting)
                      Positioned(
                        left: 14,
                        right: 14,
                        bottom: 14,
                        child: SelectionBar(
                          enabled: _selected!.isNotEmpty,
                          onShare: _shareSelected,
                          onFavorite: _favoriteSelected,
                          onDelete: _deleteSelected,
                          single: _selected!.length == 1,
                          onMore: _onMore,
                        ),
                      ),
                  ],
                ),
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
          FolderMenu(
            onLock: () => _showMessage('Bloquear ainda não está disponível'),
            onSelect: null,
            onRename: n == 1 ? _renameSelected : null,
            onSlideshow: _startSlideshow,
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
    if (_isSearching) return _buildSearchBar();
    return AppBar(
      toolbarHeight: 64,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _row.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          Text(
            '${formatCount(count)} ${pluralize(count, 'imagem', 'imagens')}',
            style: TextStyle(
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
          onLock: () => _showMessage('Bloquear ainda não está disponível'),
          onSelect: () => setState(() => _selected = <String>{}),
          onRename: _row.isFavorites ? null : _renameFolder,
          onSlideshow: _startSlideshow,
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
                  Icon(Icons.search, color: AppColors.muted),
                  Expanded(
                    child: TextField(
                      controller: _queryController,
                      focusNode: _queryFocus,
                      autofocus: true,
                      cursorColor: AppColors.accent,
                      textInputAction: TextInputAction.search,
                      style: const TextStyle(fontSize: 16),
                      decoration: InputDecoration(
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
                      child: Icon(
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
            child: Text(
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
      return PullToRefresh(
        enabled: !_isSelecting,
        onRefresh: _refresh,
        child: PullableMessage(
          child: Center(
            child: Text(
              _isSearching
                  ? 'Nenhuma imagem encontrada'
                  : 'Esta pasta está vazia.',
              style: TextStyle(fontSize: 16, color: AppColors.muted),
            ),
          ),
        ),
      );
    }
    return PullToRefresh(
      enabled: !_isSelecting,
      onRefresh: _refresh,
      child: GridView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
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
            label: _isSearching ? images[index].name : null,
            highlight: (_query ?? '').trim(),
            isFavorite: _favorites.contains(path),
            isSelecting: _isSelecting,
            isSelected: _selected?.contains(path) ?? false,
            onTap: () => _isSelecting
                ? _toggleSelected(path)
                : _openViewer(images, index),
            onLongPress: () {
              if (_isSelecting) return;
              setState(() => _selected = {path});
            },
          );
        },
      ),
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
    return Semantics(
      image: true,
      button: true,
      selected: isSelected,
      label:
          '${label ?? path.substring(path.lastIndexOf('/') + 1)}'
          '${isFavorite ? ', favorita' : ''}',
      onTap: onTap,
      onLongPress: onLongPress,
      excludeSemantics: true,
      child: GestureDetector(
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
                  child: Image(
                    image: mediaImage(path, cacheWidth: decodeWidth),
                    frameBuilder: thumbFrameBuilder,
                    fit: BoxFit.cover,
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
                Positioned(left: 8, top: 8, child: SelectCircle(isSelected)),
              if (isFavorite)
                Positioned(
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
      ),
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
              style: TextStyle(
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
