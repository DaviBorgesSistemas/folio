import 'dart:io';

import 'package:flutter/material.dart';

/// Imagem em tela cheia com pinça, arrastar e toque duplo para ampliar.
class ZoomableImage extends StatefulWidget {
  const ZoomableImage({
    super.key,
    required this.path,
    required this.heroTag,
    required this.onZoomChanged,
    this.quarterTurns = 0,
  });

  final String path;
  final String heroTag;
  final ValueChanged<bool> onZoomChanged;

  /// Giro de visualização em passos de 90° (não altera o arquivo).
  final int quarterTurns;

  @override
  State<ZoomableImage> createState() => _ZoomableImageState();
}

class _ZoomableImageState extends State<ZoomableImage>
    with SingleTickerProviderStateMixin {
  static const _doubleTapScale = 2.5;

  final _transform = TransformationController();
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  );
  Animation<Matrix4>? _tween;
  Offset _doubleTapAt = Offset.zero;
  var _wasZoomed = false;

  double get _scale => _transform.value.getMaxScaleOnAxis();

  @override
  void initState() {
    super.initState();
    _animation.addListener(() {
      final value = _tween?.value;
      if (value != null) _transform.value = value;
    });
  }

  @override
  void didUpdateWidget(ZoomableImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quarterTurns != widget.quarterTurns) {
      _transform.value = Matrix4.identity();
      _notifyZoom();
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    _transform.dispose();
    super.dispose();
  }

  void _notifyZoom() {
    final zoomed = _scale > 1.01;
    if (zoomed == _wasZoomed) return;
    _wasZoomed = zoomed;
    widget.onZoomChanged(zoomed);
  }

  void _toggleZoom() {
    final end = _scale > 1.01
        ? Matrix4.identity()
        : (Matrix4.identity()
            ..translateByDouble(
              -_doubleTapAt.dx * (_doubleTapScale - 1),
              -_doubleTapAt.dy * (_doubleTapScale - 1),
              0,
              1,
            )
            ..scaleByDouble(_doubleTapScale, _doubleTapScale, 1, 1));
    _tween = Matrix4Tween(
      begin: _transform.value,
      end: end,
    ).animate(CurvedAnimation(parent: _animation, curve: Curves.easeOut));
    _animation.forward(from: 0).whenComplete(_notifyZoom);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (details) => _doubleTapAt = details.localPosition,
      onDoubleTap: _toggleZoom,
      child: InteractiveViewer(
        transformationController: _transform,
        minScale: 1,
        maxScale: 5,
        onInteractionUpdate: (_) => _notifyZoom(),
        onInteractionEnd: (_) => _notifyZoom(),
        child: SizedBox.expand(
          child: Hero(
            tag: widget.heroTag,
            child: RotatedBox(
              quarterTurns: widget.quarterTurns,
              child: Image.file(
                File(widget.path),
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Center(
                  child: Icon(Icons.broken_image_outlined, size: 48),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
