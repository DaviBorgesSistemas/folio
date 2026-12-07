import 'dart:async';
import 'package:folio/shared/widgets/pull_to_refresh.dart';
import 'package:folio/features/folder_images/domain/entities/sort_option.dart';
import 'package:folio/core/utils/media_type.dart';

import 'package:folio/shared/widgets/shimmer_box.dart';
import 'package:flutter/material.dart';
import 'package:folio/features/vault/presentation/screens/vault_screen.dart';
import 'package:folio/features/settings/presentation/screens/settings_screen.dart';
import 'package:folio/features/folder_images/presentation/widgets/selection_bar.dart';
import 'package:folio/features/trash/domain/repositories/trash_repository.dart';
import 'package:folio/shared/widgets/delete_sheet.dart';
import 'package:folio/shared/widgets/folio_snackbar.dart';
import 'package:folio/shared/widgets/select_circle.dart';
import 'package:share_plus/share_plus.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:folio/features/folder_images/data/folder_images_loader.dart';
import 'package:folio/core/navigation/fade_route.dart';
import 'package:folio/features/folder_images/presentation/widgets/folder_menu.dart';
import 'package:folio/features/folders/domain/entities/library_listener.dart';
import 'package:folio/features/folders/presentation/screens/folders_controller.dart';
import 'package:folio/features/folders/presentation/screens/widgets/folders_menu_sheet.dart';
import 'package:folio/features/trash/presentation/screens/trash_screen.dart';
import 'package:folio/shared/widgets/app_snack_bar.dart';
import 'package:folio/features/folders/presentation/screens/widgets/photos_loading.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/viewer/presentation/screens/image_viewer_screen.dart';
import 'package:folio/shared/media/media_image.dart';

/// Todas as fotos e vídeos do aparelho, juntos e agrupados por dia.
class AllFilesScreen extends StatefulWidget {
  const AllFilesScreen({super.key, required this.controller});

  final FoldersController controller;

  @override
  State<AllFilesScreen> createState() => _AllFilesScreenState();
}

class _AllFilesScreenState extends State<AllFilesScreen> {
  List<FolderImage>? _all;
  var _favorites = <String>{};
  var _folders = const <ScanRow>[];
  var _sort = const SortOption(SortBy.modified, ascending: false);
  var _columns = 3;
  String? _query;
  var _monthly = false;

  /// Caminhos marcados; null = fora do modo de seleção.
  Set<String>? _selected;
  final _trash = getIt<TrashRepository>();

  LibraryListener get _listener => widget.controller.listener;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final favorites = await getIt<FavoritesRepository>().list();
    final folders = widget.controller.destinations;
    final lists = await Future.wait([
      for (final row in folders)
        if (row.count > 0) loadFolderImages(row.path),
    ]);
    final all = [for (final list in lists) ...list];
    if (!mounted) return;
    setState(() {
      _folders = folders;
      _all = all;
      _favorites = favorites.toSet();
    });
  }

  /// Varre o aparelho de novo (pastas novas ou apagadas) e relê os arquivos.
  Future<void> _refresh() async {
    await widget.controller.refresh();
    if (mounted) await _load();
  }

  void _openViewer(List<FolderImage> images, int index) {
    Navigator.of(context).push(
      imageViewerRoute(
        ImageViewerScreen(
          images: images,
          initialIndex: index,
          favorites: _favorites,
          destinations: _folders,
          onChanged: (removed, added) {
            if (removed.isNotEmpty) _listener.onRemoved?.call(removed);
            _listener.onRestored?.call(added);
            _load();
          },
          onFavorites: (paths) {
            setState(() => _favorites = paths.toSet());
            _listener.onFavorites?.call(paths);
          },
          onRemoved: (entries) {
            final gone = {for (final e in entries) e.originalPath};
            setState(() {
              _all = _all?.where((i) => !gone.contains(i.path)).toList();
            });
            _listener.onRemoved?.call(gone);
          },
          onRestored: (entries) {
            _listener.onRestored?.call([
              for (final e in entries) e.originalPath,
            ]);
            _load();
          },
        ),
      ),
    );
  }

  /// Imagens filtradas pela busca e ordenadas pela escolha atual.
  List<FolderImage> get _visible {
    final term = (_query ?? '').trim().toLowerCase();
    final list = [
      for (final image in _all ?? const <FolderImage>[])
        if (term.isEmpty || image.name.toLowerCase().contains(term)) image,
    ];
    final int Function(FolderImage, FolderImage) compare = switch (_sort.by) {
      SortBy.created => (a, b) => a.created.compareTo(b.created),
      SortBy.name => (a, b) => a.name.toLowerCase().compareTo(
        b.name.toLowerCase(),
      ),
      SortBy.size => (a, b) => a.size.compareTo(b.size),
      SortBy.modified => (a, b) => a.modified.compareTo(b.modified),
    };
    list.sort(_sort.ascending ? compare : (a, b) => compare(b, a));
    return list;
  }

  bool get _groupByDay =>
      _sort.by == SortBy.created || _sort.by == SortBy.modified;

  Future<void> _openTrash() async {
    await Navigator.of(
      context,
    ).push(FadeRoute(TrashScreen(listener: _listener)));
    unawaited(_load());
  }

  Future<void> _openMenu() async {
    final action = await showFoldersMenuSheet(
      context,
      inAllFiles: true,
      monthly: _monthly,
    );
    if (action == null || !mounted) return;
    switch (action) {
      case FoldersMenuAction.allFiles:
        Navigator.of(context).pop();
      case FoldersMenuAction.sort:
        final option = await showSortDialog(context, _sort);
        if (option != null) setState(() => _sort = option);
      case FoldersMenuAction.columns:
        final n = await showColumnsSheet(
          context,
          _columns,
          options: const [2, 3, 4],
        );
        if (n != null) setState(() => _columns = n);
      case FoldersMenuAction.trash:
        await _openTrash();
      case FoldersMenuAction.vault:
        await openVault(context, listener: _listener);
        unawaited(_load());
      case FoldersMenuAction.monthly:
        setState(() => _monthly = !_monthly);
      case FoldersMenuAction.select:
        setState(() => _selected = {});
      case FoldersMenuAction.settings:
        await openSettings(
          context,
          onWhatsAppChanged: () async {
            await widget.controller.refresh();
            await _load();
          },
        );
      case FoldersMenuAction.listView || FoldersMenuAction.newAlbum:
        AppSnackBar.show(context, 'Em breve');
    }
  }

  static const _months = [
    'janeiro',
    'fevereiro',
    'março',
    'abril',
    'maio',
    'junho',
    'julho',
    'agosto',
    'setembro',
    'outubro',
    'novembro',
    'dezembro',
  ];

  static String _monthLabel(DateTime date) {
    final name = _months[date.month - 1];
    return date.year == DateTime.now().year ? name : '$name de ${date.year}';
  }

  void _toggle(String path) {
    final selected = _selected;
    if (selected == null) return;
    setState(() {
      if (!selected.remove(path)) selected.add(path);
    });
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
    final repo = getIt<FavoritesRepository>();
    final allFavorite = selected.every(_favorites.contains);
    for (final path in selected) {
      if (_favorites.contains(path) == allFavorite) await repo.toggle(path);
    }
    final favorites = await repo.list();
    if (!mounted) return;
    setState(() {
      _favorites = favorites.toSet();
      _selected = null;
    });
    _listener.onFavorites?.call(favorites);
    showFolioSnackBar(
      context,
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
      _all = _all?.where((image) => !gone.contains(image.path)).toList();
      _selected = null;
    });
    _listener.onRemoved?.call(gone);
    final n = moved.length;
    final message = n == 1 ? 'Imagem excluída' : '$n imagens excluídas';
    if (permanent) {
      showFolioSnackBar(context, message);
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
        _listener.onRestored?.call(gone);
        await _load();
      },
    );
  }

  static String _label(DateTime date) {
    final now = DateTime.now();
    final days = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(date.year, date.month, date.day)).inDays;
    if (days == 0) return 'Hoje';
    if (days == 1) return 'Ontem';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final selected = _selected;
    return PopScope(
      canPop: selected == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _selected = null);
      },
      child: Scaffold(
        appBar: selected != null
            ? AppBar(
                toolbarHeight: 72,
                leading: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _selected = null),
                ),
                title: Text(
                  '${selected.length} selecionado(s)',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              )
            : AppBar(
                title: _query == null
                    ? const Text(
                        'Folio',
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    : TextField(
                        autofocus: true,
                        cursorColor: AppColors.accent,
                        style: const TextStyle(fontSize: 18),
                        decoration: const InputDecoration(
                          hintText: 'Buscar arquivo',
                          border: InputBorder.none,
                        ),
                        onChanged: (text) => setState(() => _query = text),
                      ),
                centerTitle: false,
                toolbarHeight: 72,
                actions: [
                  IconButton(
                    tooltip: _query == null ? 'Buscar arquivo' : 'Fechar busca',
                    icon: Icon(
                      _query == null ? Icons.search : Icons.close,
                      color: _query == null ? null : AppColors.accent,
                    ),
                    onPressed: () =>
                        setState(() => _query = _query == null ? '' : null),
                  ),
                  IconButton(
                    tooltip: 'Lixeira',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: _openTrash,
                  ),
                  IconButton(
                    tooltip: 'Mais opções',
                    icon: const Icon(Icons.more_vert),
                    onPressed: _openMenu,
                  ),
                  const SizedBox(width: 4),
                ],
              ),
        body: _all == null
            ? const PhotosLoading()
            : PullToRefresh(
                enabled: selected == null,
                onRefresh: _refresh,
                child: _buildGrid(bottom + 16),
              ),
        bottomNavigationBar: selected == null
            ? null
            : Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 12 + bottom),
                child: SelectionBar(
                  enabled: selected.isNotEmpty,
                  onShare: _shareSelected,
                  onFavorite: _favoriteSelected,
                  onDelete: _deleteSelected,
                ),
              ),
      ),
    );
  }

  Widget _buildGrid(double bottomPadding) {
    final images = _visible;
    if (images.isEmpty) {
      return PullableMessage(
        child: Center(
          child: Text(
            'Nenhum arquivo encontrado',
            style: TextStyle(fontSize: 16, color: AppColors.muted),
          ),
        ),
      );
    }

    final groups = <(String?, int, List<FolderImage>)>[];
    for (var i = 0; i < images.length; i++) {
      final label = !_groupByDay
          ? null
          : _monthly
          ? _monthLabel(images[i].modified)
          : _label(images[i].modified);
      if (groups.isEmpty || groups.last.$1 != label) {
        groups.add((label, i, []));
      }
      groups.last.$3.add(images[i]);
    }

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        for (final group in groups) ...[
          if (group.$1 != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Text(
                  group.$1!,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: _columns,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),
              itemCount: group.$3.length,
              itemBuilder: (context, index) {
                final image = group.$3[index];
                final isSelected = _selected?.contains(image.path) ?? false;
                return GestureDetector(
                  onTap: () => _selected != null
                      ? _toggle(image.path)
                      : _openViewer(images, group.$2 + index),
                  onLongPress: () {
                    if (_selected == null) {
                      setState(() => _selected = {image.path});
                    }
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Opacity(
                          opacity: isSelected ? 0.6 : 1,
                          child: Image(
                            image: mediaImage(image.path, cacheWidth: 360),
                            frameBuilder: thumbFrameBuilder,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => ColoredBox(
                              color: Colors.white.withValues(alpha: 0.06),
                            ),
                          ),
                        ),
                        if (_selected != null)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: SelectCircle(isSelected),
                          ),
                        if (isVideoPath(image.path))
                          const Positioned(
                            left: 8,
                            bottom: 8,
                            child: Icon(
                              Icons.play_circle_fill,
                              size: 22,
                              color: Colors.white,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        SliverToBoxAdapter(child: SizedBox(height: bottomPadding)),
      ],
    );
  }
}
