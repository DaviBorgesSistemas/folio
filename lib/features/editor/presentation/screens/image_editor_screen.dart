import 'dart:io';
import 'package:folio/core/logging/app_log.dart';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/features/editor/data/edit_pipeline.dart';
import 'package:folio/features/editor/presentation/widgets/editor_canvas.dart';
import 'package:folio/features/editor/presentation/widgets/editor_panels.dart';
import 'package:folio/shared/widgets/folio_dialog.dart';
import 'package:folio/shared/widgets/folio_snackbar.dart';

enum _Tab {
  crop('Cortar', Icons.crop),
  filters('Filtros', Icons.workspaces_outline),
  adjust('Ajustes', Icons.tune),
  draw('Desenhar', Icons.brush_outlined),
  text('Texto', Icons.title);

  const _Tab(this.label, this.icon);
  final String label;
  final IconData icon;
}

const _fullCrop = Rect.fromLTWH(0, 0, 1, 1);
const _stage = Color(0xFF0A0A0B);
const _chrome = Color(0xFF121318);
const _panelHeight = 196.0;

/// Editor de imagem. Ao salvar grava uma cópia ao lado do original e devolve
/// o caminho dela (o original nunca é alterado).
Route<String> imageEditorRoute(String path) =>
    MaterialPageRoute(builder: (_) => ImageEditorScreen(path: path));

class ImageEditorScreen extends StatefulWidget {
  const ImageEditorScreen({super.key, required this.path});

  final String path;

  @override
  State<ImageEditorScreen> createState() => _ImageEditorScreenState();
}

class _ImageEditorScreenState extends State<ImageEditorScreen> {
  final _boundaryKey = GlobalKey();
  final _textController = TextEditingController();
  ui.Image? _image;
  var _failed = false;
  var _saving = false;

  var _tab = _Tab.crop;
  var _aspectIndex = 0;
  var _crop = _fullCrop;
  var _exporting = false;
  var _turns = 0;
  var _mirrored = false;
  var _filterIndex = 0;
  var _adjust = const Adjustments();
  final _strokes = <Stroke>[];
  final _texts = <TextItem>[];
  TextItem? _selectedText;
  var _drawColor = Colors.white;
  var _drawWidth = 0.014;
  var _textColor = Colors.white;
  var _textSize = 0.1;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _loadImage() async {
    try {
      final codec = await ui.instantiateImageCodec(
        await File(widget.path).readAsBytes(),
      );
      final frame = await codec.getNextFrame();
      if (mounted) setState(() => _image = frame.image);
    } catch (e, s) {
      AppLog.error('image_editor_screen', e, s);
      if (mounted) setState(() => _failed = true);
    }
  }

  double get _rotW =>
      (_turns.isOdd ? _image!.height : _image!.width).toDouble();
  double get _rotH =>
      (_turns.isOdd ? _image!.width : _image!.height).toDouble();

  /// Maior corte centralizado com a proporção do chip escolhido.
  Rect _cropFor(AspectOption option) {
    final ratio = option.ratio;
    if (ratio == null) return _fullCrop;
    final imageRatio = _rotW / _rotH;
    if (ratio > imageRatio) {
      final h = imageRatio / ratio;
      return Rect.fromLTWH(0, (1 - h) / 2, 1, h);
    }
    final w = ratio / imageRatio;
    return Rect.fromLTWH((1 - w) / 2, 0, w, 1);
  }

  void _selectAspect(int index) => setState(() {
    _aspectIndex = index;
    final option = aspectOptions[index];
    // "Livre" parte do corte atual; os outros recentralizam.
    if (!option.isFree) _crop = _cropFor(option);
  });

  void _rotate(int delta) => setState(() {
    _turns = (_turns + delta) % 4;
    final option = aspectOptions[_aspectIndex];
    _crop = option.isFree ? _fullCrop : _cropFor(option);
  });

  void _mirror() => setState(() {
    _mirrored = !_mirrored;
    _crop = Rect.fromLTRB(
      1 - _crop.right,
      _crop.top,
      1 - _crop.left,
      _crop.bottom,
    );
  });

  bool get _isDirty =>
      _crop != _fullCrop ||
      _turns != 0 ||
      _mirrored ||
      _filterIndex != 0 ||
      !_adjust.isDefault ||
      _strokes.isNotEmpty ||
      _texts.isNotEmpty;

  ColorFilter get _colorFilter => ColorFilter.matrix(
    chain(editFilters[_filterIndex].matrix, _adjust.matrix),
  );

  void _reset() => setState(() {
    _aspectIndex = 0;
    _crop = _fullCrop;
    _turns = 0;
    _mirrored = false;
    _filterIndex = 0;
    _adjust = const Adjustments();
    _strokes.clear();
    _texts.clear();
    _selectedText = null;
    _textController.clear();
  });

  Future<void> _close() async {
    if (_saving) return;
    if (_isDirty) {
      final discard = await showFolioConfirm(
        context,
        title: 'Descartar alterações?',
        message: 'As edições feitas nesta imagem serão perdidas.',
        confirmLabel: 'Descartar',
        danger: true,
      );
      if (!discard || !mounted) return;
    }
    Navigator.of(context).pop();
  }

  String _freePath() {
    final slash = widget.path.lastIndexOf('/');
    final dir = widget.path.substring(0, slash);
    final name = widget.path.substring(slash + 1);
    final dot = name.lastIndexOf('.');
    final base = dot <= 0 ? name : name.substring(0, dot);
    var candidate = '$dir/${base}_editado.png';
    for (var i = 1; File(candidate).existsSync(); i++) {
      candidate = '$dir/${base}_editado ($i).png';
    }
    return candidate;
  }

  Future<void> _save() async {
    if (_image == null || _saving) return;
    if (!_isDirty) {
      showFolioSnackBar(context, 'Nenhuma alteração para salvar');
      return;
    }
    setState(() {
      _saving = true;
      _exporting = true;
      _selectedText = null;
    });
    try {
      // Mostra a área cortada (sem moldura nem seleção) antes de capturar.
      await WidgetsBinding.instance.endOfFrame;
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          _boundaryKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) throw StateError('Sem imagem');
      final pixelRatio = ((_crop.width * _rotW) / boundary.size.width).clamp(
        1.0,
        4.0,
      );
      final captured = await boundary.toImage(pixelRatio: pixelRatio);
      final data = await captured.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('Sem dados');
      final target = _freePath();
      await File(target).writeAsBytes(data.buffer.asUint8List(), flush: true);
      if (mounted) Navigator.of(context).pop(target);
    } catch (e, s) {
      AppLog.error('image_editor_screen', e, s);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _exporting = false;
      });
      showFolioSnackBar(context, 'Não foi possível salvar a edição');
    }
  }

  // Desenho -----------------------------------------------------------------

  void _strokeStart(Offset p) => setState(
    () => _strokes.add(Stroke(_drawColor, _drawWidth)..points.add(p)),
  );

  void _strokeUpdate(Offset p) =>
      setState(() => _strokes.lastOrNull?.points.add(p));

  // Texto -------------------------------------------------------------------

  void _selectText(TextItem? item) => setState(() {
    _selectedText = item;
    if (item != null) {
      _textController.text = item.text;
      _textColor = item.color;
      _textSize = item.size;
    }
  });

  void _addText() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    final item = TextItem(
      text: text,
      color: _textColor,
      size: _textSize,
      position: _crop.center,
    );
    setState(() {
      _texts.add(item);
      _selectedText = item;
    });
  }

  void _editSelected(void Function(TextItem item) change) {
    final item = _selectedText;
    if (item == null) return;
    setState(() => change(item));
  }

  void _deleteText() {
    final item = _selectedText;
    if (item == null) return;
    setState(() {
      _texts.remove(item);
      _selectedText = null;
      _textController.clear();
    });
  }

  // Layout ------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: _stage,
        resizeToAvoidBottomInset: true,
        body: Column(
          children: [
            _TopBar(
              saving: _saving,
              onClose: _close,
              onReset: _reset,
              onSave: _save,
            ),
            Expanded(child: _buildStage()),
            _buildPanel(),
            _TabBar(tab: _tab, onTab: (t) => setState(() => _tab = t)),
          ],
        ),
      ),
    );
  }

  Widget _buildStage() {
    final image = _image;
    if (_failed) {
      return Center(
        child: Text(
          'Não foi possível abrir a imagem',
          style: TextStyle(color: AppColors.muted),
        ),
      );
    }
    if (image == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Padding(
      padding: const EdgeInsets.all(12),
      child: EditorCanvas(
        boundaryKey: _boundaryKey,
        image: image,
        turns: _turns,
        mirrored: _mirrored,
        crop: _crop,
        lockRatio: aspectOptions[_aspectIndex].ratio,
        isCropping: _tab == _Tab.crop && !_exporting,
        onCropChanged: (r) => setState(() => _crop = r),
        colorFilter: _colorFilter,
        strokes: _strokes,
        texts: _texts,
        selectedText: _selectedText,
        isDrawing: _tab == _Tab.draw && !_exporting,
        isEditingText: _tab == _Tab.text && !_exporting,
        onStrokeStart: _strokeStart,
        onStrokeUpdate: _strokeUpdate,
        onSelectText: _selectText,
        onMoveText: (item, d) => setState(
          () => item.position = Offset(
            (item.position.dx + d.dx).clamp(0.0, 1.0),
            (item.position.dy + d.dy).clamp(0.0, 1.0),
          ),
        ),
      ),
    );
  }

  Widget _buildPanel() {
    final image = _image;
    final Widget content = switch (_tab) {
      _Tab.crop => CropPanel(
        aspectIndex: _aspectIndex,
        onAspect: _selectAspect,
        onRotateLeft: () => _rotate(3),
        onRotateRight: () => _rotate(1),
        onMirror: _mirror,
      ),
      _Tab.filters =>
        image == null
            ? const SizedBox.shrink()
            : FiltersPanel(
                image: image,
                selected: _filterIndex,
                onSelect: (i) => setState(() => _filterIndex = i),
              ),
      _Tab.adjust => AdjustPanel(
        value: _adjust,
        onChanged: (v) => setState(() => _adjust = v),
      ),
      _Tab.draw => DrawPanel(
        color: _drawColor,
        width: _drawWidth,
        canUndo: _strokes.isNotEmpty,
        onColor: (c) => setState(() => _drawColor = c),
        onWidth: (w) => setState(() => _drawWidth = w),
        onUndo: () => setState(_strokes.removeLast),
      ),
      _Tab.text => TextPanel(
        controller: _textController,
        color: _textColor,
        size: _textSize,
        canDelete: _selectedText != null,
        onChangedText: (t) => _editSelected((i) => i.text = t),
        onAdd: _addText,
        onColor: (c) {
          setState(() => _textColor = c);
          _editSelected((i) => i.color = c);
        },
        onSize: (s) {
          setState(() => _textSize = s);
          _editSelected((i) => i.size = s);
        },
        onDelete: _deleteText,
      ),
    };
    return Container(
      height: _panelHeight,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      decoration: const BoxDecoration(
        color: _chrome,
        border: Border(top: BorderSide(color: Color(0xFF26272E))),
      ),
      child: SingleChildScrollView(child: content),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.saving,
    required this.onClose,
    required this.onReset,
    required this.onSave,
  });

  final bool saving;
  final VoidCallback onClose;
  final VoidCallback onReset;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _chrome,
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
      child: SizedBox(
        height: 64,
        child: Row(
          children: [
            IconButton(
              tooltip: 'Fechar',
              iconSize: 28,
              onPressed: onClose,
              icon: const Icon(Icons.close),
            ),
            const Expanded(
              child: Text(
                'Editar',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
            ),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                side: BorderSide(color: AppColors.line),
                foregroundColor: AppColors.text,
                padding: const EdgeInsets.symmetric(horizontal: 18),
              ),
              onPressed: onReset,
              child: const Text(
                'Restaurar',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 44),
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.onAccent,
                padding: const EdgeInsets.symmetric(horizontal: 26),
              ),
              onPressed: saving ? null : onSave,
              child: saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Text(
                      'Salvar',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.tab, required this.onTab});

  final _Tab tab;
  final ValueChanged<_Tab> onTab;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewPaddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: _chrome,
        border: Border(top: BorderSide(color: Color(0xFF26272E))),
      ),
      child: SizedBox(
        height: 72,
        child: Row(
          children: [
            for (final t in _Tab.values)
              Expanded(
                child: InkWell(
                  onTap: () => onTab(t),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 6,
                    children: [
                      Icon(
                        t.icon,
                        size: 26,
                        color: t == tab ? AppColors.accent : AppColors.text,
                      ),
                      Text(
                        t.label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: t == tab ? AppColors.accent : AppColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
