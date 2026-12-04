import 'dart:async';
import 'package:folio/core/utils/media_type.dart';
import 'package:folio/core/logging/app_log.dart';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/core/utils/format.dart';
import 'package:folio/features/editor/presentation/screens/image_editor_screen.dart';
import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:folio/features/folder_images/data/folder_images_loader.dart';
import 'package:folio/features/folder_images/data/image_file_operations.dart';
import 'package:folio/features/folder_images/presentation/widgets/folder_action_dialogs.dart';
import 'package:folio/features/folder_images/presentation/widgets/folder_menu.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/trash/domain/repositories/trash_repository.dart';
import 'package:folio/features/vault/domain/repositories/vault_repository.dart';
import 'package:folio/features/vault/presentation/screens/vault_screen.dart';
import 'package:folio/features/viewer/presentation/widgets/image_info_sheet.dart';
import 'package:folio/features/viewer/presentation/widgets/viewer_action_bar.dart';
import 'package:folio/features/viewer/presentation/widgets/video_page.dart';
import 'package:folio/features/viewer/presentation/widgets/zoomable_image.dart';
import 'package:folio/shared/widgets/delete_sheet.dart';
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

enum _More { rename, slideshow, copy, move, openWith, print, setAs }

class ImageViewerScreen extends StatefulWidget {
  const ImageViewerScreen({
    super.key,
    required this.images,
    required this.initialIndex,
    required this.favorites,
    this.autoPlay = false,
    this.slideshowSeconds = 3,
    this.destinations = const [],
    this.onFavorites,
    this.onChanged,
    this.onRemoved,
    this.onRestored,
  });

  final List<FolderImage> images;
  final int initialIndex;
  final Set<String> favorites;

  /// Avança sozinho de imagem (slideshow) até o usuário tocar na tela.
  final bool autoPlay;
  final int slideshowSeconds;
  final List<ScanRow> destinations;
  final void Function(List<String> favoritePaths)? onFavorites;

  /// Arquivos que mudaram de caminho (renomear/mover) ou foram criados
  /// (copiar): [removed] sai da lista, [added] entra.
  final void Function(Iterable<String> removed, Iterable<String> added)?
  onChanged;
  final void Function(List<TrashEntry> entries)? onRemoved;
  final void Function(List<TrashEntry> entries)? onRestored;

  @override
  State<ImageViewerScreen> createState() => _ImageViewerScreenState();
}

class _ImageViewerScreenState extends State<ImageViewerScreen> {
  final _favoritesRepository = getIt<FavoritesRepository>();
  final _trash = getIt<TrashRepository>();
  final _vault = getIt<VaultRepository>();
  late final List<FolderImage> _images = List.of(widget.images);
  late final Set<String> _favorites = {...widget.favorites};
  late final PageController _pages = PageController(
    initialPage: widget.initialIndex,
  );
  late int _index = widget.initialIndex;
  var _isZoomed = false;
  final _turns = <String, int>{};

  FolderImage get _current => _images[_index];

  Timer? _slideshow;

  @override
  void initState() {
    super.initState();
    if (widget.autoPlay) _startTimer(widget.slideshowSeconds);
  }

  void _startTimer(int seconds) {
    _slideshow?.cancel();
    _slideshow = Timer.periodic(Duration(seconds: seconds), (_) {
      if (!_pages.hasClients || _images.length < 2) return;
      final next = (_index + 1) % _images.length;
      _pages.animateToPage(
        next,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  late var _isSlideshow = widget.autoPlay;
  var _showStoppedToast = false;
  Timer? _toastTimer;

  void _stopSlideshow() {
    _slideshow?.cancel();
    _slideshow = null;
  }

  // Com dois dedos na tela a pinça tem prioridade sobre a troca de página.
  var _pointers = 0;

  void _pointerDown() {
    _onTouch();
    if (++_pointers == 2) setState(() {});
  }

  void _pointerUp() {
    if (_pointers > 0 && --_pointers == 1) setState(() {});
  }

  /// Toque durante o slideshow: para na imagem atual e avisa com um toast.
  void _onTouch() {
    if (!_isSlideshow) return;
    _stopSlideshow();
    setState(() {
      _isSlideshow = false;
      _showStoppedToast = true;
    });
    _toastTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _showStoppedToast = false);
    });
  }

  @override
  void dispose() {
    _stopSlideshow();
    _toastTimer?.cancel();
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
    final choice = await showDeleteSheet(context);
    if (choice == null || !mounted) return;
    final permanent = choice == DeleteChoice.permanent;
    final moved = await runOrWarn(context, () async {
      final moved = await _trash.moveToTrash([image.path]);
      if (permanent) await _trash.deleteForever(moved);
      return moved;
    }, 'Não foi possível excluir');
    if (moved == null || !mounted) return;
    if (moved.isEmpty) {
      showFolioSnackBar(context, 'Não foi possível excluir');
      return;
    }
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
    if (permanent) {
      showFolioSnackBar(context, 'Imagem excluída permanentemente');
      return;
    }
    showFolioSnackBar(
      context,
      'Imagem excluída',
      actionLabel: 'Desfazer',
      onAction: () async {
        if (!mounted) return;
        final ok = await tryOrWarn(
          context,
          () => _trash.restore(moved),
          'Não foi possível desfazer',
        );
        if (!ok) return;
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

  /// "Bloquear": tira a imagem da galeria e guarda no Cofre.
  Future<void> _lock() async {
    final image = _current;
    final position = _index;
    if (!await ensureVaultPin(context) || !mounted) return;
    List<TrashEntry> moved;
    try {
      moved = await _vault.lock([image.path]);
    } catch (e, s) {
      AppLog.error('image_viewer_screen', e, s);
      moved = const [];
    }
    if (!mounted) return;
    if (moved.isEmpty) {
      showFolioSnackBar(context, 'Não foi possível mover para o Cofre');
      return;
    }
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
      'Movida para o Cofre',
      actionLabel: 'Desfazer',
      onAction: () async {
        try {
          await _vault.unlock(moved);
        } catch (e, s) {
          AppLog.error('image_viewer_screen', e, s);
          if (mounted) {
            showFolioSnackBar(context, 'Não foi possível desfazer');
          }
          return;
        }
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

  Future<void> _share() =>
      SharePlus.instance.share(ShareParams(files: [XFile(_current.path)]));

  Future<void> _openMore(BuildContext anchor) async {
    final action = await showFolioMenu<_More>(
      context,
      anchor,
      items: [
        (value: _More.rename, icon: Icons.edit_outlined, label: 'Renomear'),
        (
          value: _More.slideshow,
          icon: Icons.play_arrow_outlined,
          label: 'Slideshow',
        ),
        (value: _More.copy, icon: Icons.copy_outlined, label: 'Copiar para'),
        (
          value: _More.move,
          icon: Icons.drive_file_move_outline,
          label: 'Mover para',
        ),
        (value: _More.openWith, icon: Icons.ios_share, label: 'Abrir com'),
        (value: _More.print, icon: Icons.print_outlined, label: 'Imprimir'),
        (value: _More.setAs, icon: Icons.smartphone, label: 'Definir como'),
      ],
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _More.rename:
        await _rename();
      case _More.slideshow:
        await _startSlideshow();
      case _More.copy:
        await _transfer(move: false);
      case _More.move:
        await _transfer(move: true);
      case _More.openWith:
        await _openWith();
      case _More.print:
        await _print();
      case _More.setAs:
        _comingSoon('Definir como');
    }
  }

  Future<void> _edit() async {
    final path = _current.path;
    if (isVideoPath(path)) {
      showFolioSnackBar(context, 'Só é possível editar imagens');
      return;
    }
    final saved = await Navigator.of(
      context,
    ).push<String>(imageEditorRoute(path));
    if (saved == null || !mounted) return;
    final image = await readFolderImage(File(saved));
    if (!mounted) return;
    setState(() {
      _images.insert(_index + 1, image);
      _isZoomed = false;
    });
    widget.onChanged?.call(const [], [saved]);
    if (_pages.hasClients) {
      unawaited(
        _pages.animateToPage(
          _index + 1,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        ),
      );
    }
    showFolioSnackBar(context, 'Edição salva como nova imagem');
  }

  Future<void> _openWith() async {
    final result = await OpenFilex.open(_current.path);
    if (!mounted || result.type == ResultType.done) return;
    showFolioSnackBar(context, 'Nenhum app para abrir este arquivo');
  }

  Future<void> _print() async {
    final path = _current.path;
    if (isVideoPath(path)) {
      showFolioSnackBar(context, 'Só é possível imprimir imagens');
      return;
    }
    try {
      // Re-codifica em PNG: o pacote pdf só lê JPEG/PNG (e não HEIC/WebP).
      final codec = await ui.instantiateImageCodec(
        await File(path).readAsBytes(),
      );
      final frame = await codec.getNextFrame();
      final png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      if (png == null) throw StateError('Sem dados');
      final image = pw.MemoryImage(png.buffer.asUint8List());
      final doc = pw.Document()
        ..addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(24),
            build: (_) =>
                pw.Center(child: pw.Image(image, fit: pw.BoxFit.contain)),
          ),
        );
      await Printing.layoutPdf(
        name: path.split('/').last,
        onLayout: (_) => doc.save(),
      );
    } catch (e, s) {
      AppLog.error('image_viewer_screen', e, s);
      if (mounted) showFolioSnackBar(context, 'Não foi possível imprimir');
    }
  }

  Future<void> _startSlideshow() async {
    final seconds = await showSlideshowIntervalDialog(
      context,
      widget.slideshowSeconds,
    );
    if (seconds == null || !mounted) return;
    _startTimer(seconds);
    setState(() => _isSlideshow = true);
  }

  /// Favoritas seguem o arquivo quando ele muda de caminho.
  Future<void> _carryFavorite(String from, String to) async {
    if (!_favorites.contains(from)) return;
    await _favoritesRepository.remove(from);
    await _favoritesRepository.add(to);
    final all = await _favoritesRepository.list();
    if (!mounted) return;
    setState(() {
      _favorites
        ..remove(from)
        ..add(to);
    });
    widget.onFavorites?.call(all);
  }

  Future<void> _rename() async {
    final path = _current.path;
    final newName = await showRenameDialog(context, path.split('/').last);
    if (newName == null || !mounted) return;
    final target = await renameImage(path, newName);
    if (!mounted) return;
    if (target == null) {
      showFolioSnackBar(context, 'Já existe um arquivo com esse nome');
      return;
    }
    final renamed = await readFolderImage(File(target));
    if (!mounted) return;
    setState(
      () => _images[_images.indexWhere((i) => i.path == path)] = renamed,
    );
    widget.onChanged?.call([path], [target]);
    await _carryFavorite(path, target);
  }

  Future<void> _transfer({required bool move}) async {
    final image = _current;
    final position = _index;
    final here = image.path.substring(0, image.path.lastIndexOf('/'));
    final dest = await showDestinationSheet(
      context,
      title: move ? 'Mover para' : 'Copiar para',
      folders: [
        for (final folder in widget.destinations)
          if (folder.path != here) folder,
      ],
    );
    if (dest == null || !mounted) return;
    final String target;
    try {
      target = move
          ? await moveImage(image.path, dest.path)
          : await copyImage(image.path, dest.path);
    } catch (e, s) {
      AppLog.error('image_viewer_screen', e, s);
      if (mounted) {
        showFolioSnackBar(context, 'Não foi possível concluir a operação');
      }
      return;
    }
    if (!mounted) return;
    widget.onChanged?.call(move ? [image.path] : const [], [target]);
    if (move) {
      await _carryFavorite(image.path, target);
      if (!mounted) return;
      if (_images.length == 1) {
        Navigator.of(context).pop();
      } else {
        setState(() {
          _images.removeAt(position);
          _index = position.clamp(0, _images.length - 1);
          _isZoomed = false;
        });
      }
    }
    if (!mounted) return;
    showFolioSnackBar(
      context,
      '${move ? 'Movida' : 'Copiada'} para ${dest.name}',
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
      body: Listener(
        onPointerDown: (_) => _pointerDown(),
        onPointerUp: (_) => _pointerUp(),
        onPointerCancel: (_) => _pointerUp(),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // A foto termina acima da barra do aparelho: os botões dele ficam
            // sobre o fundo escuro, nunca sobre a imagem.
            Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewPaddingOf(context).bottom,
              ),
              child: PageView.builder(
                controller: _pages,
                physics: _isZoomed || _pointers >= 2
                    ? const NeverScrollableScrollPhysics()
                    : const PageScrollPhysics(),
                itemCount: _images.length,
                onPageChanged: (i) => setState(() {
                  _index = i;
                  _isZoomed = false;
                }),
                itemBuilder: (context, i) => isVideoPath(_images[i].path)
                    ? VideoPage(
                        key: ValueKey(_images[i].path),
                        path: _images[i].path,
                        isActive: i == _index,
                      )
                    : ZoomableImage(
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
            ),
            if (!_isSlideshow)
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
            if (!_isSlideshow)
              Positioned(
                left: 14,
                right: 14,
                bottom: 14 + MediaQuery.viewPaddingOf(context).bottom,
                child: ViewerActionBar(
                  onShare: _share,
                  onLock: _lock,
                  onDelete: _delete,
                  onEdit: _edit,
                  onMore: _openMore,
                ),
              ),
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: AnimatedOpacity(
                    opacity: _showStoppedToast ? 1 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const _StoppedToast(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoppedToast extends StatelessWidget {
  const _StoppedToast();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
      decoration: BoxDecoration(
        color: const Color(0xFFFF9500),
        borderRadius: BorderRadius.circular(40),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 14,
        children: [
          Icon(Icons.error, color: Color(0x80FFFFFF), size: 30),
          Text(
            'O slideshow parou',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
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
                      style: TextStyle(fontSize: 13, color: AppColors.muted),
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
