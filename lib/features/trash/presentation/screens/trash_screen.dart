import 'dart:io';

import 'package:flutter/material.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/core/utils/format.dart';
import 'package:folio/features/folders/domain/entities/library_listener.dart';
import 'package:folio/features/folders/presentation/screens/widgets/photos_loading.dart';
import 'package:folio/features/trash/domain/repositories/trash_repository.dart';
import 'package:folio/shared/widgets/folio_dialog.dart';
import 'package:folio/shared/widgets/folio_snackbar.dart';

class TrashScreen extends StatefulWidget {
  const TrashScreen({super.key, this.listener});

  /// Avisa a tela anterior que a biblioteca mudou (restauração).
  final LibraryListener? listener;

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

enum _TrashAction { restoreAll, empty }

class _TrashScreenState extends State<TrashScreen> {
  final _trash = getIt<TrashRepository>();
  List<TrashEntry>? _entries;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final entries = await _trash.list();
    if (mounted) setState(() => _entries = entries);
  }

  Future<void> _restore(List<TrashEntry> entries) async {
    await _trash.restore(entries);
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

  Future<void> _restoreOne(TrashEntry entry) async {
    final ok = await showFolioConfirm(
      context,
      title: 'Restaurar imagem?',
      message: entry.folderName.isEmpty
          ? 'Ela volta para a pasta de origem.'
          : 'Ela volta para a pasta ${entry.folderName}.',
      confirmLabel: 'Restaurar',
    );
    if (ok) await _restore([entry]);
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
    await _trash.deleteForever(entries);
    await _load();
    if (mounted) showFolioSnackBar(context, 'Lixeira esvaziada');
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries;
    final count = entries?.length ?? 0;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Lixeira',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            if (entries != null)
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
          if (count > 0)
            PopupMenuButton<_TrashAction>(
              tooltip: 'Mais opções',
              color: const Color(0xF022232C),
              surfaceTintColor: Colors.transparent,
              constraints: const BoxConstraints.tightFor(width: 236),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: const BorderSide(color: AppColors.glassBorder),
              ),
              offset: const Offset(0, 48),
              onSelected: (action) => switch (action) {
                _TrashAction.restoreAll => _restore(entries!),
                _TrashAction.empty => _empty(entries!),
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: _TrashAction.restoreAll,
                  height: 52,
                  child: Text('Restaurar tudo'),
                ),
                PopupMenuItem(
                  value: _TrashAction.empty,
                  height: 52,
                  child: Text('Esvaziar lixeira'),
                ),
              ],
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: entries == null
          ? const PhotosLoading()
          : entries.isEmpty
          ? const _EmptyTrash()
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                return GestureDetector(
                  onTap: () => _restoreOne(entry),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(entry.trashPath),
                      fit: BoxFit.cover,
                      cacheWidth: 360,
                      errorBuilder: (_, _, _) => ColoredBox(
                        color: Colors.white.withValues(alpha: 0.06),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _EmptyTrash extends StatelessWidget {
  const _EmptyTrash();

  @override
  Widget build(BuildContext context) {
    return const Center(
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
