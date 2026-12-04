import 'package:folio/shared/widgets/shimmer_box.dart';
import 'package:folio/core/logging/app_log.dart';
import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/features/folder_images/data/folder_images_loader.dart';
import 'package:folio/features/folder_images/data/image_file_operations.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/shared/media/media_image.dart';
import 'package:folio/shared/widgets/app_snack_bar.dart';
import 'package:folio/shared/widgets/glass.dart';
import 'package:folio/shared/widgets/primary_button.dart';
import 'package:folio/shared/widgets/select_circle.dart';

/// Escolhe imagens de outras pastas e copia para o álbum [target].
/// Fecha devolvendo quantas imagens foram importadas (null se nenhuma).
class ImportImagesScreen extends StatefulWidget {
  const ImportImagesScreen({
    super.key,
    required this.target,
    required this.sources,
  });

  final ScanRow target;

  /// Pastas de onde dá para importar (sem o próprio álbum).
  final List<ScanRow> sources;

  @override
  State<ImportImagesScreen> createState() => _ImportImagesScreenState();
}

class _ImportImagesScreenState extends State<ImportImagesScreen> {
  late ScanRow _source = _initialSource();
  List<FolderImage>? _images;
  final _selected = <String>{};
  var _picking = false;
  var _importing = false;

  ScanRow _initialSource() {
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    final rows = [...widget.sources];
    rows.sort((a, b) => (b.modified ?? epoch).compareTo(a.modified ?? epoch));
    return rows.first;
  }

  @override
  void initState() {
    super.initState();
    _loadSource();
  }

  Future<void> _loadSource() async {
    final source = _source;
    setState(() => _images = null);
    final images = await loadFolderImages(source.path);
    images.sort((a, b) => b.modified.compareTo(a.modified));
    if (!mounted || source != _source) return;
    setState(() => _images = images);
  }

  void _chooseSource(ScanRow row) {
    setState(() {
      _source = row;
      _picking = false;
    });
    _loadSource();
  }

  void _toggle(String path) => setState(() {
    if (!_selected.remove(path)) _selected.add(path);
  });

  void _toggleAll() {
    final paths = [for (final i in _images ?? const <FolderImage>[]) i.path];
    setState(() {
      if (paths.every(_selected.contains)) {
        _selected.removeAll(paths);
      } else {
        _selected.addAll(paths);
      }
    });
  }

  Future<void> _import() async {
    setState(() => _importing = true);
    var done = 0;
    for (final path in _selected) {
      try {
        await copyImage(path, widget.target.path);
        done++;
      } catch (e, s) {
        AppLog.error('import_images_screen', e, s);
      }
    }
    if (!mounted) return;
    if (done < _selected.length) {
      AppSnackBar.show(
        context,
        'Só $done de ${_selected.length} imagens foram importadas',
        type: AppSnackBarType.error,
      );
    }
    Navigator.of(context).pop(done > 0 ? done : null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _Header(
              title: _source.name,
              open: _picking,
              onBack: () => Navigator.of(context).pop(),
              onTitle: () => setState(() => _picking = !_picking),
            ),
            Expanded(
              child: _picking
                  ? _SourceList(widget.sources, _chooseSource)
                  : _Grid(
                      images: _images,
                      selected: _selected,
                      onToggle: _toggle,
                      onToggleAll: _toggleAll,
                    ),
            ),
            _ImportBar(
              count: _selected.length,
              onImport: _selected.isEmpty || _importing ? null : _import,
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.open,
    required this.onBack,
    required this.onTitle,
  });

  final String title;
  final bool open;
  final VoidCallback onBack;
  final VoidCallback onTitle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 72,
      child: Row(
        children: [
          const SizedBox(width: 8),
          IconButton(onPressed: onBack, icon: const Icon(Icons.arrow_back)),
          Flexible(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTitle,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Icon(
                      open ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                      color: AppColors.accent,
                      size: 32,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SourceList extends StatelessWidget {
  const _SourceList(this.rows, this.onTap);

  final List<ScanRow> rows;
  final ValueChanged<ScanRow> onTap;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[index];
        return InkWell(
          onTap: () => onTap(row),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              spacing: 20,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: SizedBox(
                    width: 84,
                    height: 84,
                    child: ColoredBox(
                      color: const Color(0x1AFFFFFF),
                      child: row.covers.isEmpty
                          ? Icon(
                              Icons.folder_outlined,
                              size: 36,
                              color: AppColors.muted,
                            )
                          : Image(
                              image: mediaImage(
                                row.covers.first,
                                cacheWidth: 200,
                              ),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const Icon(Icons.folder_outlined),
                            ),
                    ),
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
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${row.count}',
                        style: TextStyle(fontSize: 16, color: AppColors.muted),
                      ),
                    ],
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

class _Grid extends StatelessWidget {
  const _Grid({
    required this.images,
    required this.selected,
    required this.onToggle,
    required this.onToggleAll,
  });

  final List<FolderImage>? images;
  final Set<String> selected;
  final ValueChanged<String> onToggle;
  final VoidCallback onToggleAll;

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
    final images = this.images;
    if (images == null) {
      return Center(child: CircularProgressIndicator(color: AppColors.accent));
    }
    if (images.isEmpty) {
      return Center(
        child: Text(
          'Nenhuma imagem nesta pasta',
          style: TextStyle(fontSize: 16, color: AppColors.muted),
        ),
      );
    }

    final groups = <(String, List<FolderImage>)>[];
    for (final image in images) {
      final label = _label(image.modified);
      if (groups.isEmpty || groups.last.$1 != label) {
        groups.add((label, []));
      }
      groups.last.$2.add(image);
    }

    return CustomScrollView(
      slivers: [
        for (var g = 0; g < groups.length; g++) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      groups[g].$1,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (g == 0)
                    TextButton(
                      onPressed: onToggleAll,
                      child: Text(
                        'Selecione',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),
              itemCount: groups[g].$2.length,
              itemBuilder: (context, index) {
                final path = groups[g].$2[index].path;
                final isSelected = selected.contains(path);
                return GestureDetector(
                  onTap: () => onToggle(path),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Opacity(
                          opacity: isSelected ? 0.6 : 1,
                          child: Image(
                            image: mediaImage(path, cacheWidth: 360),
                            frameBuilder: thumbFrameBuilder,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => ColoredBox(
                              color: Colors.white.withValues(alpha: 0.06),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: SelectCircle(isSelected),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
      ],
    );
  }
}

class _ImportBar extends StatelessWidget {
  const _ImportBar({required this.count, required this.onImport});

  final int count;
  final VoidCallback? onImport;

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 28,
      tint: AppColors.glassBarTint,
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 20,
        children: [
          Text(
            '$count selecionado(s)',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          PrimaryButton(label: 'Importar', onPressed: onImport),
        ],
      ),
    );
  }
}
