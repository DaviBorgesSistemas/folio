import 'package:flutter/material.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/navigation/fade_route.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:folio/features/folders/presentation/screens/folders_controller.dart';
import 'package:folio/features/folders/presentation/screens/widgets/photos_loading.dart';
import 'package:folio/features/folders/presentation/screens/widgets/sort_selector.dart';
import 'package:folio/features/folders/presentation/screens/widgets/tile_folder.dart';
import 'package:folio/features/permission/presentation/screens/permission_access_screen.dart';
import 'package:folio/features/read_device/domain/usecases/scan_device.dart';
import 'package:folio/features/read_device/presentation/widgets/scan_error_view.dart';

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
            children: [
              SortSelector(_controller),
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
    return ValueListenableBuilder<String?>(
      valueListenable: controller.query,
      builder: (context, query, _) {
        final isSearching = query != null;
        return AppBar(
          title: isSearching
              ? _SearchField(onChanged: controller.setQuery)
              : const Text(
                  'Pastas',
                  style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
                ),
          centerTitle: false,
          toolbarHeight: 72,
          actions: [
            IconButton(
              tooltip: isSearching ? 'Fechar busca' : 'Buscar pasta',
              icon: Icon(isSearching ? Icons.close : Icons.search),
              onPressed: isSearching
                  ? controller.closeSearch
                  : controller.openSearch,
            ),
            const SizedBox(width: 8),
          ],
        );
      },
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      autofocus: true,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 18, color: AppColors.text),
      cursorColor: AppColors.accent,
      decoration: const InputDecoration(
        hintText: 'Buscar pasta',
        hintStyle: TextStyle(color: AppColors.muted),
        border: InputBorder.none,
      ),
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
        controller.filter,
        controller.query,
      ]),
      builder: (context, _) {
        final rows = controller.gridRows;
        return RefreshIndicator(
          onRefresh: controller.refresh,
          color: AppColors.accent,
          backgroundColor: AppColors.surface2,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 225,
                  ),
                  itemCount: rows.length,
                  itemBuilder: (context, index) =>
                      TileFolder(rows[index], key: ValueKey(rows[index].path)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
