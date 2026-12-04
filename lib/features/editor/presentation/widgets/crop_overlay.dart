import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum _Grab { none, move, tl, tr, bl, br, left, right, top, bottom }

/// Moldura de corte: arraste os cantos (e as bordas, no modo livre) ou o
/// interior para mover. Tudo em coordenadas normalizadas (0..1).
class CropOverlay extends StatefulWidget {
  const CropOverlay({
    super.key,
    required this.crop,
    required this.lockRatio,
    required this.imageSize,
    required this.onChanged,
  });

  final Rect crop;
  final double? lockRatio;
  final Size imageSize;
  final ValueChanged<Rect> onChanged;

  @override
  State<CropOverlay> createState() => _CropOverlayState();
}

class _CropOverlayState extends State<CropOverlay> {
  static const _cornerSlop = 44.0;
  static const _edgeSlop = 26.0;
  static const _minSize = 0.1;

  var _grab = _Grab.none;
  var _lastPoint = Offset.zero;

  /// Distância entre o dedo e o ponto agarrado: evita o "pulo" ao começar.
  var _grabOffset = Offset.zero;

  Rect _px(Size size) => Rect.fromLTRB(
    widget.crop.left * size.width,
    widget.crop.top * size.height,
    widget.crop.right * size.width,
    widget.crop.bottom * size.height,
  );

  _Grab _pick(Offset p, Size size) {
    final r = _px(size);
    // Cantos primeiro: vence o mais próximo do dedo.
    final corners = {
      _Grab.tl: r.topLeft,
      _Grab.tr: r.topRight,
      _Grab.bl: r.bottomLeft,
      _Grab.br: r.bottomRight,
    };
    _Grab best = _Grab.none;
    var bestDistance = _cornerSlop;
    for (final entry in corners.entries) {
      final distance = (p - entry.value).distance;
      if (distance <= bestDistance) {
        best = entry.key;
        bestDistance = distance;
      }
    }
    if (best != _Grab.none) return best;

    if (widget.lockRatio == null) {
      final edges = {
        _Grab.top: (p.dy - r.top).abs(),
        _Grab.bottom: (p.dy - r.bottom).abs(),
        _Grab.left: (p.dx - r.left).abs(),
        _Grab.right: (p.dx - r.right).abs(),
      };
      final inX = p.dx > r.left - _edgeSlop && p.dx < r.right + _edgeSlop;
      final inY = p.dy > r.top - _edgeSlop && p.dy < r.bottom + _edgeSlop;
      var bestEdgeDistance = _edgeSlop;
      for (final entry in edges.entries) {
        final horizontal = entry.key == _Grab.top || entry.key == _Grab.bottom;
        if (horizontal ? !inX : !inY) continue;
        if (entry.value <= bestEdgeDistance) {
          best = entry.key;
          bestEdgeDistance = entry.value;
        }
      }
      if (best != _Grab.none) return best;
    }
    return r.inflate(_edgeSlop / 2).contains(p) ? _Grab.move : _Grab.none;
  }

  Offset _handlePoint(_Grab grab, Rect r) => switch (grab) {
    _Grab.tl => r.topLeft,
    _Grab.tr => r.topRight,
    _Grab.bl => r.bottomLeft,
    _Grab.br => r.bottomRight,
    _Grab.left => r.centerLeft,
    _Grab.right => r.centerRight,
    _Grab.top => r.topCenter,
    _Grab.bottom => r.bottomCenter,
    _ => r.center,
  };

  void _down(Offset local, Size size) {
    _grab = _pick(local, size);
    _lastPoint = local;
    _grabOffset = _grab == _Grab.move || _grab == _Grab.none
        ? Offset.zero
        : local - _handlePoint(_grab, _px(size));
    if (_grab != _Grab.none) HapticFeedback.selectionClick();
  }

  void _update(Offset local, Size size) {
    if (_grab == _Grab.none) return;
    final c = widget.crop;
    final target = local - _grabOffset;
    final p = Offset(
      (target.dx / size.width).clamp(0.0, 1.0),
      (target.dy / size.height).clamp(0.0, 1.0),
    );
    Rect next;
    switch (_grab) {
      case _Grab.none:
        return;
      case _Grab.move:
        final dx = ((local.dx - _lastPoint.dx) / size.width).clamp(
          -c.left,
          1 - c.right,
        );
        final dy = ((local.dy - _lastPoint.dy) / size.height).clamp(
          -c.top,
          1 - c.bottom,
        );
        next = c.shift(Offset(dx, dy));
      case _Grab.left:
        next = Rect.fromLTRB(
          math.min(p.dx, c.right - _minSize),
          c.top,
          c.right,
          c.bottom,
        );
      case _Grab.right:
        next = Rect.fromLTRB(
          c.left,
          c.top,
          math.max(p.dx, c.left + _minSize),
          c.bottom,
        );
      case _Grab.top:
        next = Rect.fromLTRB(
          c.left,
          math.min(p.dy, c.bottom - _minSize),
          c.right,
          c.bottom,
        );
      case _Grab.bottom:
        next = Rect.fromLTRB(
          c.left,
          c.top,
          c.right,
          math.max(p.dy, c.top + _minSize),
        );
      case _Grab.tl:
      case _Grab.tr:
      case _Grab.bl:
      case _Grab.br:
        next = _corner(p, c);
    }
    // No movimento só avançamos o ponto de referência se o corte andou;
    // assim, ao encostar na borda, o dedo "recupera" o deslocamento.
    if (_grab == _Grab.move) {
      _lastPoint = Offset(
        _lastPoint.dx + (next.left - c.left) * size.width,
        _lastPoint.dy + (next.top - c.top) * size.height,
      );
    } else {
      _lastPoint = local;
    }
    if (next != c) widget.onChanged(next);
  }

  Rect _corner(Offset p, Rect c) {
    final left = _grab == _Grab.tl || _grab == _Grab.bl;
    final top = _grab == _Grab.tl || _grab == _Grab.tr;
    final anchor = Offset(left ? c.right : c.left, top ? c.bottom : c.top);
    final ratio = widget.lockRatio;
    if (ratio == null) {
      final x = left
          ? math.min(p.dx, anchor.dx - _minSize)
          : math.max(p.dx, anchor.dx + _minSize);
      final y = top
          ? math.min(p.dy, anchor.dy - _minSize)
          : math.max(p.dy, anchor.dy + _minSize);
      return Rect.fromPoints(anchor, Offset(x, y));
    }
    // Proporção fixa: largura = altura * k (em coordenadas normalizadas).
    final k = ratio * widget.imageSize.height / widget.imageSize.width;
    final roomX = left ? anchor.dx : 1 - anchor.dx;
    final roomY = top ? anchor.dy : 1 - anchor.dy;
    final maxW = math.min(roomX, roomY * k);
    // Segue a diagonal: usa a projeção do dedo, mais suave que o máximo.
    final dx = (p.dx - anchor.dx).abs();
    final dy = (p.dy - anchor.dy).abs() * k;
    var w = (dx + dy) / 2;
    w = w.clamp(math.min(_minSize, maxW), maxW);
    final h = w / k;
    return Rect.fromPoints(
      anchor,
      Offset(anchor.dx + (left ? -w : w), anchor.dy + (top ? -h : h)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        // Listener: reage ao primeiro toque, sem esperar a "folga" do pan.
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _down(e.localPosition, size),
          onPointerMove: (e) => _update(e.localPosition, size),
          onPointerUp: (_) => _grab = _Grab.none,
          onPointerCancel: (_) => _grab = _Grab.none,
          child: CustomPaint(
            size: size,
            painter: _CropPainter(_px(size), free: widget.lockRatio == null),
          ),
        );
      },
    );
  }
}

class _CropPainter extends CustomPainter {
  _CropPainter(this.rect, {required this.free});

  final Rect rect;
  final bool free;

  @override
  void paint(Canvas canvas, Size size) {
    final dim = Path()
      ..addRect(Offset.zero & size)
      ..addRect(rect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(dim, Paint()..color = const Color(0xA6000000));

    final thin = Paint()
      ..color = const Color(0x99FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawRect(rect, thin);
    for (var i = 1; i < 3; i++) {
      final dx = rect.left + rect.width * i / 3;
      final dy = rect.top + rect.height * i / 3;
      canvas.drawLine(
        Offset(dx, rect.top),
        Offset(dx, rect.bottom),
        thin..color = const Color(0x40FFFFFF),
      );
      canvas.drawLine(Offset(rect.left, dy), Offset(rect.right, dy), thin);
    }

    final bold = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    const len = 26.0;
    void corner(Offset o, double sx, double sy) {
      canvas.drawLine(o, o + Offset(sx * len, 0), bold);
      canvas.drawLine(o, o + Offset(0, sy * len), bold);
    }

    corner(rect.topLeft, 1, 1);
    corner(rect.topRight, -1, 1);
    corner(rect.bottomLeft, 1, -1);
    corner(rect.bottomRight, -1, -1);

    if (free) {
      const half = 12.0;
      canvas.drawLine(
        rect.topCenter - const Offset(half, 0),
        rect.topCenter + const Offset(half, 0),
        bold,
      );
      canvas.drawLine(
        rect.bottomCenter - const Offset(half, 0),
        rect.bottomCenter + const Offset(half, 0),
        bold,
      );
      canvas.drawLine(
        rect.centerLeft - const Offset(0, half),
        rect.centerLeft + const Offset(0, half),
        bold,
      );
      canvas.drawLine(
        rect.centerRight - const Offset(0, half),
        rect.centerRight + const Offset(0, half),
        bold,
      );
    }
  }

  @override
  bool shouldRepaint(_CropPainter old) => old.rect != rect || old.free != free;
}
