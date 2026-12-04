import 'package:flutter/material.dart';
import 'package:folio/features/vault/presentation/screens/vault_screen.dart';
import 'package:folio/features/settings/presentation/screens/settings_screen.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/navigation/fade_route.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:folio/features/folder_images/presentation/screens/all_files_screen.dart';
import 'package:folio/features/folder_images/presentation/widgets/folder_menu.dart';
import 'package:folio/features/folders/presentation/screens/widgets/create_album_flow.dart';
import 'package:folio/features/folders/presentation/screens/widgets/folders_menu_sheet.dart';
import 'package:folio/shared/widgets/app_snack_bar.dart';
import 'package:folio/features/folders/presentation/screens/folders_controller.dart';
import 'package:folio/features/folders/presentation/screens/widgets/folder_search_field.dart';
import 'package:folio/features/folders/presentation/screens/widgets/photos_loading.dart';
import 'package:folio/features/folders/presentation/screens/widgets/sort_selector.dart';
import 'package:folio/features/folders/presentation/screens/widgets/tile_folder.dart';
import 'package:folio/features/permission/presentation/screens/permission_access_screen.dart';
import 'package:folio/features/read_device/domain/usecases/scan_device.dart';
import 'package:folio/features/trash/presentation/screens/trash_screen.dart';
import 'package:folio/features/read_device/presentation/widgets/scan_error_view.dart';
import 'package:folio/shared/widgets/glass.dart';

class FoldersScreen extends StatefulWidget {
  const FoldersScreen({super.key});

  @override
  State<FoldersScreen> createState() => _FoldersScreenState();
}

class _FoldersScreenState extends State<FoldersScreen>
    with WidgetsBindingObserver {
  final _controller = FoldersController(
    getIt<ScanDevice>(),
    getIt<FavoritesRepository>(),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final isActiveScreen = ModalRoute.of(context)?.isCurrent ?? false;
    if (state == AppLifecycleState.resumed && isActiveScreen) {
      _controller.reload();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  void _openPermission() {
    Navigator.of(
      context,
    ).pushReplacement(FadeRoute(const PermissionAccessScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _FoldersAppBar(_controller),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          _controller.isLoading,
          _controller.failure,
        ]),
        builder: (context, _) {
          if (_controller.failure.value != null) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: ScanErrorView(
                isPermissionDenied: _controller.isPermissionDenied,
                onBack: _controller.reload,
                onOpenPermission: _openPermission,
              ),
            );
          }
          if (_controller.isInitialLoading) return const PhotosLoading();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FoldersTop(_controller),
              Expanded(child: _FoldersGrid(_controller)),
            ],
          );
        },
      ),
    );
  }
}

class _FoldersAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _FoldersAppBar(this.controller);

  final FoldersController controller;

  @override
  Size get preferredSize => const Size.fromHeight(72);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text(
        'Pastas',
        style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
      ),
      centerTitle: false,
      toolbarHeight: 72,
      actions: [
        _SearchToggle(controller),
        IconButton(
          tooltip: 'Lixeira',
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            await Navigator.of(
              context,
            ).push(FadeRoute(TrashScreen(listener: controller.listener)));
            controller.reconcile();
          },
        ),
        IconButton(
          tooltip: 'Mais opções',
          icon: const Icon(Icons.more_vert),
          onPressed: () => _openMenu(context),
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Future<void> _openMenu(BuildContext context) async {
    final action = await showFoldersMenuSheet(
      context,
      isList: controller.isList.value,
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case FoldersMenuAction.sort:
        final option = await showSortDialog(context, controller.sort.value);
        if (option != null) controller.setSort(option);
      case FoldersMenuAction.columns:
        final n = await showColumnsSheet(
          context,
          controller.columns.value,
          options: const [2, 3, 4],
        );
        if (n != null) controller.setColumns(n);
      case FoldersMenuAction.trash:
        await Navigator.of(
          context,
        ).push(FadeRoute(TrashScreen(listener: controller.listener)));
        controller.reconcile();
      case FoldersMenuAction.vault:
        await openVault(context, listener: controller.listener);
        controller.reconcile();
      case FoldersMenuAction.newAlbum:
        await createAlbumFlow(context, controller);
      case FoldersMenuAction.allFiles:
        await Navigator.of(
          context,
        ).push(FadeRoute(AllFilesScreen(controller: controller)));
        controller.reconcile();
      case FoldersMenuAction.listView:
        controller.toggleList();
      case FoldersMenuAction.settings:
        await openSettings(context, onWhatsAppChanged: controller.refresh);
      case FoldersMenuAction.monthly || FoldersMenuAction.select:
        AppSnackBar.show(context, 'Em breve');
    }
  }
}

class _SearchToggle extends StatelessWidget {
  const _SearchToggle(this.controller);

  final FoldersController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: controller.query,
      builder: (context, query, _) {
        final isSearching = query != null;
        final button = IconButton(
          tooltip: isSearching ? 'Fechar busca' : 'Buscar pasta',
          icon: Icon(
            Icons.search,
            color: isSearching ? AppColors.accent : null,
          ),
          onPressed: isSearching
              ? controller.closeSearch
              : controller.openSearch,
        );
        if (!isSearching) return button;
        return SizedBox(
          width: 44,
          height: 44,
          child: GlassBox(radius: 22, child: Center(child: button)),
        );
      },
    );
  }
}

class _FoldersTop extends StatelessWidget {
  const _FoldersTop(this.controller);

  final FoldersController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: controller.query,
      builder: (context, query, _) {
        return AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: query == null
                ? SortSelector(controller, key: const ValueKey('sort'))
                : FolderSearchField(controller, key: const ValueKey('search')),
          ),
        );
      },
    );
  }
}

class _FoldersGrid extends StatelessWidget {
  const _FoldersGrid(this.controller);

  final FoldersController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        controller.scan,
        controller.favorites,
        controller.sort,
        controller.query,
        controller.columns,
        controller.isList,
        controller.createdAlbums,
      ]),
      builder: (context, _) {
        final rows = controller.gridRows;
        // Termina acima da barra de navegação do sistema (sem imagens por baixo).
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: RefreshIndicator(
            onRefresh: controller.refresh,
            color: AppColors.accent,
            backgroundColor: AppColors.surface2,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (rows.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Text(
                        'Nenhuma pasta encontrada',
                        style: TextStyle(fontSize: 16, color: AppColors.muted),
                      ),
                    ),
                  )
                else if (controller.isList.value)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    sliver: SliverList.builder(
                      itemCount: rows.length,
                      itemBuilder: (context, index) => TileFolder(
                        rows[index],
                        key: ValueKey(rows[index].path),
                        asRow: true,
                        listener: controller.listener,
                        destinations: controller.destinations,
                        onReturn: controller.reconcile,
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    sliver: SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: controller.columns.value,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: 225,
                      ),
                      itemCount: rows.length,
                      itemBuilder: (context, index) => TileFolder(
                        rows[index],
                        key: ValueKey(rows[index].path),
                        listener: controller.listener,
                        destinations: controller.destinations,
                        onReturn: controller.reconcile,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
