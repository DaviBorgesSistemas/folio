import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:folio/features/editor/data/edit_pipeline.dart';
import 'package:folio/features/editor/presentation/widgets/crop_overlay.dart';

/// Imagem editada: giro, espelho, corte, cor, desenho e textos.
///
/// Desenhos e textos vivem nas coordenadas da imagem inteira (0..1), então
/// continuam no lugar mesmo quando o corte muda. Com [isCropping] mostra a
/// imagem inteira com a moldura de corte; senão mostra só a área cortada,
/// que é o que o [boundaryKey] captura ao salvar.
class EditorCanvas extends StatelessWidget {
  const EditorCanvas({
    super.key,
    required this.boundaryKey,
    required this.image,
    required this.turns,
    required this.mirrored,
    required this.crop,
    required this.lockRatio,
    required this.colorFilter,
    required this.strokes,
    required this.texts,
    required this.selectedText,
    required this.isCropping,
    required this.isDrawing,
    required this.isEditingText,
    required this.onCropChanged,
    required this.onStrokeStart,
    required this.onStrokeUpdate,
    required this.onSelectText,
    required this.onMoveText,
  });

  final GlobalKey boundaryKey;
  final ui.Image image;
  final int turns;
  final bool mirrored;

  /// Área cortada, normalizada (0..1) sobre a imagem já girada/espelhada.
  final Rect crop;

  /// Proporção fixa do corte (largura/altura em pixels); null = livre.
  final double? lockRatio;
  final ColorFilter colorFilter;
  final List<Stroke> strokes;
  final List<TextItem> texts;
  final TextItem? selectedText;
  final bool isCropping;
  final bool isDrawing;
  final bool isEditingText;
  final ValueChanged<Rect> onCropChanged;
  final void Function(Offset point) onStrokeStart;
  final void Function(Offset point) onStrokeUpdate;
  final void Function(TextItem? item) onSelectText;
  final void Function(TextItem item, Offset delta) onMoveText;

  double get _rotW => (turns.isOdd ? image.height : image.width).toDouble();
  double get _rotH => (turns.isOdd ? image.width : image.height).toDouble();

  Size _fit(Size available, double ratio) {
    var w = available.width, h = w / ratio;
    if (h > available.height) {
      h = available.height;
      w = h * ratio;
    }
    return Size(w, h);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final area = constraints.biggest;
        if (isCropping) {
          final box = _fit(area, _rotW / _rotH);
          return Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox.fromSize(
                size: box,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Isolada: só a moldura repinta enquanto você arrasta.
                    RepaintBoundary(child: _layer(box, interactive: false)),
                    CropOverlay(
                      crop: crop,
                      lockRatio: lockRatio,
                      imageSize: Size(_rotW, _rotH),
                      onChanged: onCropChanged,
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final box = _fit(area, (crop.width * _rotW) / (crop.height * _rotH));
        final full = Size(box.width / crop.width, box.height / crop.height);
        Offset toImage(Offset p) => Offset(
          (crop.left + p.dx / box.width * crop.width).clamp(0.0, 1.0),
          (crop.top + p.dy / box.height * crop.height).clamp(0.0, 1.0),
        );
        return Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: RepaintBoundary(
              key: boundaryKey,
              child: SizedBox.fromSize(
                size: box,
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Positioned(
                      left: -crop.left * full.width,
                      top: -crop.top * full.height,
                      width: full.width,
                      height: full.height,
                      child: _layer(full, interactive: isEditingText),
                    ),
                    if (isDrawing)
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanStart: (d) =>
                              onStrokeStart(toImage(d.localPosition)),
                          onPanUpdate: (d) =>
                              onStrokeUpdate(toImage(d.localPosition)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// A imagem inteira (com cor, desenhos e textos) no tamanho [size].
  Widget _layer(Size size, {required bool interactive}) {
    return SizedBox.fromSize(
      size: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ColorFiltered(
              colorFilter: colorFilter,
              child: Transform.flip(
                flipX: mirrored,
                child: RotatedBox(
                  quarterTurns: turns,
                  child: RawImage(image: image, fit: BoxFit.fill),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(painter: _StrokesPainter(strokes)),
          ),
          for (final item in texts)
            _TextOverlay(
              item: item,
              size: size,
              selected: identical(item, selectedText),
              interactive: interactive,
              onTap: () => onSelectText(item),
              onMove: (d) => onMoveText(item, d),
            ),
        ],
      ),
    );
  }
}

class _StrokesPainter extends CustomPainter {
  _StrokesPainter(this.strokes);

  final List<Stroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = stroke.width * size.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      final pts = [
        for (final p in stroke.points)
          Offset(p.dx * size.width, p.dy * size.height),
      ];
      if (pts.length == 1) {
        canvas.drawCircle(
          pts.first,
          paint.strokeWidth / 2,
          paint..style = PaintingStyle.fill,
        );
        continue;
      }
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length - 1; i++) {
        final mid = (pts[i] + pts[i + 1]) / 2;
        path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
      }
      path.lineTo(pts.last.dx, pts.last.dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_StrokesPainter old) => true;
}

class _TextOverlay extends StatelessWidget {
  const _TextOverlay({
    required this.item,
    required this.size,
    required this.selected,
    required this.interactive,
    required this.onTap,
    required this.onMove,
  });

  final TextItem item;
  final Size size;
  final bool selected;
  final bool interactive;
  final VoidCallback onTap;
  final void Function(Offset delta) onMove;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: item.position.dx * size.width,
      top: item.position.dy * size.height,
      child: FractionalTranslation(
        translation: const Offset(-0.5, -0.5),
        child: IgnorePointer(
          ignoring: !interactive,
          child: GestureDetector(
            onTap: onTap,
            onPanStart: (_) => onTap(),
            onPanUpdate: (d) => onMove(
              Offset(d.delta.dx / size.width, d.delta.dy / size.height),
            ),
            child: CustomPaint(
              foregroundPainter: selected && interactive
                  ? _DashedBorderPainter()
                  : null,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: item.size * size.width * 0.14,
                  vertical: item.size * size.width * 0.08,
                ),
                child: Text(
                  item.text,
                  style: TextStyle(
                    fontSize: item.size * size.width,
                    fontWeight: FontWeight.w800,
                    color: item.color,
                    shadows: const [
                      Shadow(color: Color(0x66000000), blurRadius: 8),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(size.height / 2),
        ),
      );
    final paint = Paint()
      ..color = const Color(0xFFBFC2FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 7), paint);
        d += 12;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => false;
}
