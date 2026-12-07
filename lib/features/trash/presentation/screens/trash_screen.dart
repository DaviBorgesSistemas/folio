import 'package:folio/shared/widgets/pull_to_refresh.dart';
import 'package:flutter/material.dart';
import 'package:folio/features/folder_images/presentation/widgets/folder_menu.dart';
import 'package:folio/shared/media/media_image.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/core/utils/format.dart';
import 'package:folio/features/folders/domain/entities/library_listener.dart';
import 'package:folio/features/folders/presentation/screens/widgets/photos_loading.dart';
import 'package:folio/features/trash/domain/repositories/trash_repository.dart';
import 'package:folio/shared/widgets/folio_dialog.dart';
import 'package:folio/shared/widgets/folio_snackbar.dart';
import 'package:folio/shared/widgets/glass.dart';
import 'package:folio/shared/widgets/select_circle.dart';

class TrashScreen extends StatefulWidget {
  const TrashScreen({super.key, this.listener, this.trash});

  /// Avisa a tela anterior que a biblioteca mudou (restauração).
  final LibraryListener? listener;

  /// Para testes; por padrão usa o repositório registrado.
  final TrashRepository? trash;

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

enum _TrashAction { select, restoreAll, empty }

class _TrashScreenState extends State<TrashScreen> {
  late final _trash = widget.trash ?? getIt<TrashRepository>();
  List<TrashEntry>? _entries;
  Set<String>? _selected;

  bool get _isSelecting => _selected != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final entries = await _trash.list();
    if (!mounted) return;
    setState(() {
      _entries = entries;
      _selected = null;
    });
  }

  void _toggle(String path) {
    final selected = _selected;
    if (selected == null) return;
    setState(() {
      if (!selected.remove(path)) selected.add(path);
    });
  }

  void _toggleAll() {
    final selected = _selected;
    final entries = _entries;
    if (selected == null || entries == null) return;
    setState(() {
      if (selected.length == entries.length) {
        selected.clear();
      } else {
        selected.addAll([for (final e in entries) e.trashPath]);
      }
    });
  }

  List<TrashEntry> get _selectedEntries => [
    for (final e in _entries ?? const <TrashEntry>[])
      if (_selected?.contains(e.trashPath) ?? false) e,
  ];

  Future<void> _deleteSelected() async {
    final chosen = _selectedEntries;
    if (chosen.isEmpty) return;
    final n = chosen.length;
    final ok = await showFolioConfirm(
      context,
      title: 'Excluir permanentemente?',
      message: n == 1
          ? 'A imagem será excluída para sempre.'
          : 'As $n imagens serão excluídas para sempre.',
      confirmLabel: 'Excluir',
      danger: true,
    );
    if (!ok) return;
    if (!mounted) return;
    final done = await tryOrWarn(
      context,
      () => _trash.deleteForever(chosen),
      'Não foi possível excluir',
    );
    if (!done) return;
    await _load();
    if (!mounted) return;
    showFolioSnackBar(
      context,
      n == 1 ? 'Imagem excluída' : '$n imagens excluídas',
    );
  }

  Future<void> _restore(List<TrashEntry> entries) async {
    if (!mounted) return;
    final done = await tryOrWarn(
      context,
      () => _trash.restore(entries),
      'Não foi possível restaurar',
    );
    if (!done) return;
    widget.listener?.onRestored?.call([
      for (final entry in entries) entry.originalPath,
    ]);
    await _load();
    if (!mounted) return;
    showFolioSnackBar(
      context,
      entries.length > 1
          ? '${entries.length} imagens restauradas'
          : 'Imagem restaurada',
    );
  }

  Future<void> _empty(List<TrashEntry> entries) async {
    final ok = await showFolioConfirm(
      context,
      title: 'Esvaziar lixeira?',
      message: 'As imagens serão excluídas para sempre.',
      confirmLabel: 'Esvaziar',
      danger: true,
    );
    if (!ok) return;
    if (!mounted) return;
    final done = await tryOrWarn(
      context,
      () => _trash.deleteForever(entries),
      'Não foi possível esvaziar a lixeira',
    );
    if (!done) return;
    await _load();
    if (mounted) showFolioSnackBar(context, 'Lixeira esvaziada');
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries;
    final count = entries?.length ?? 0;
    return PopScope(
      canPop: !_isSelecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _selected = null);
      },
      child: Scaffold(
        appBar: _isSelecting
            ? _selectionAppBar(entries?.length ?? 0)
            : AppBar(
                toolbarHeight: 64,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Lixeira',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (entries != null)
                      Text(
                        '${formatCount(count)} ${pluralize(count, 'imagem', 'imagens')}'
                        ' · apagadas após ${trashRetention.inDays} dias',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: AppColors.muted,
                        ),
                      ),
                  ],
                ),
                actions: [
                  if (count > 0)
                    FolioMenuButton<_TrashAction>(
                      items: const [
                        (
                          value: _TrashAction.select,
                          icon: Icons.check_circle_outline,
                          label: 'Selecionar',
                        ),
                        (
                          value: _TrashAction.restoreAll,
                          icon: Icons.restore,
                          label: 'Restaurar tudo',
                        ),
                        (
                          value: _TrashAction.empty,
                          icon: Icons.delete_sweep_outlined,
                          label: 'Esvaziar lixeira',
                        ),
                      ],
                      onSelected: (action) => switch (action) {
                        _TrashAction.select => setState(
                          () => _selected = <String>{},
                        ),
                        _TrashAction.restoreAll => _restore(entries!),
                        _TrashAction.empty => _empty(entries!),
                      },
                    ),
                  const SizedBox(width: 8),
                ],
              ),
        body: entries == null
            ? const PhotosLoading()
            : entries.isEmpty
            ? PullToRefresh(
                onRefresh: _load,
                child: const PullableMessage(child: _EmptyTrash()),
              )
            : Stack(
                children: [
                  PullToRefresh(
                    enabled: !_isSelecting,
                    onRefresh: _load,
                    child: GridView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        8,
                        4,
                        8,
                        (_isSelecting ? 96 : 24) +
                            MediaQuery.viewPaddingOf(context).bottom,
                      ),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 4,
                            crossAxisSpacing: 4,
                          ),
                      itemCount: entries.length,
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        final isSelected =
                            _selected?.contains(entry.trashPath) ?? false;
                        return GestureDetector(
                          onTap: () {
                            if (_isSelecting) {
                              _toggle(entry.trashPath);
                            } else {
                              setState(() => _selected = {entry.trashPath});
                            }
                          },
                          onLongPress: () {
                            if (!_isSelecting) {
                              setState(() => _selected = {entry.trashPath});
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
                                    image: mediaImage(
                                      entry.trashPath,
                                      cacheWidth: 360,
                                    ),
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => ColoredBox(
                                      color: Colors.white.withValues(
                                        alpha: 0.06,
                                      ),
                                    ),
                                  ),
                                ),
                                if (_isSelecting)
                                  Positioned(
                                    left: 8,
                                    top: 8,
                                    child: SelectCircle(isSelected),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (_isSelecting)
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 14,
                      child: _TrashSelectionBar(
                        enabled: _selected!.isNotEmpty,
                        onRestore: () => _restore(_selectedEntries),
                        onDelete: _deleteSelected,
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  PreferredSizeWidget _selectionAppBar(int total) {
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
          onPressed: _toggleAll,
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}

class _TrashSelectionBar extends StatelessWidget {
  const _TrashSelectionBar({
    required this.enabled,
    required this.onRestore,
    required this.onDelete,
  });

  final bool enabled;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 68,
      child: GlassBox(
        tint: AppColors.glassBarTint,
        child: Row(
          children: [
            Expanded(
              child: _BarAction(
                icon: Icons.restore,
                label: 'Restaurar',
                color: AppColors.text,
                onTap: enabled ? onRestore : null,
              ),
            ),
            Expanded(
              child: _BarAction(
                icon: Icons.delete_outline,
                label: 'Excluir',
                color: AppColors.danger,
                onTap: enabled ? onDelete : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarAction extends StatelessWidget {
  const _BarAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.45 : 1,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 4,
          children: [
            Icon(icon, size: 24, color: color),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyTrash extends StatelessWidget {
  const _EmptyTrash();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.delete_outline, size: 48, color: AppColors.accent),
            SizedBox(height: 16),
            Text(
              'A lixeira está vazia',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 8),
            Text(
              'As imagens excluídas aparecem aqui e podem ser restauradas.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
