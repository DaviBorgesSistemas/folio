import 'package:flutter/painting.dart';

/// Matriz de cor 4x5 (formato do [ColorFilter.matrix]).
typedef ColorMatrix = List<double>;

const ColorMatrix identityMatrix = [
  1, 0, 0, 0, 0, //
  0, 1, 0, 0, 0,
  0, 0, 1, 0, 0,
  0, 0, 0, 1, 0,
];

/// Aplica [first] e depois [second].
ColorMatrix chain(ColorMatrix first, ColorMatrix second) {
  final out = List<double>.filled(20, 0);
  for (var row = 0; row < 4; row++) {
    for (var col = 0; col < 5; col++) {
      var sum = col == 4 ? second[row * 5 + 4] : 0.0;
      for (var k = 0; k < 4; k++) {
        sum += second[row * 5 + k] * first[k * 5 + col];
      }
      out[row * 5 + col] = sum;
    }
  }
  return out;
}

ColorMatrix saturationMatrix(double s) {
  const lr = 0.2126, lg = 0.7152, lb = 0.0722;
  final i = 1 - s;
  return [
    lr * i + s, lg * i, lb * i, 0, 0, //
    lr * i, lg * i + s, lb * i, 0, 0,
    lr * i, lg * i, lb * i + s, 0, 0,
    0, 0, 0, 1, 0,
  ];
}

ColorMatrix contrastMatrix(double f) {
  final o = 128 * (1 - f);
  return [
    f, 0, 0, 0, o, //
    0, f, 0, 0, o,
    0, 0, f, 0, o,
    0, 0, 0, 1, 0,
  ];
}

ColorMatrix brightnessMatrix(double offset) => [
  1, 0, 0, 0, offset, //
  0, 1, 0, 0, offset,
  0, 0, 1, 0, offset,
  0, 0, 0, 1, 0,
];

/// [w] > 0 esquenta (mais vermelho, menos azul); < 0 esfria.
ColorMatrix warmthMatrix(double w) => [
  1 + 0.18 * w, 0, 0, 0, 0, //
  0, 1, 0, 0, 0,
  0, 0, 1 - 0.18 * w, 0, 0,
  0, 0, 0, 1, 0,
];

class EditFilter {
  const EditFilter(this.label, this.matrix);

  final String label;
  final ColorMatrix matrix;
}

final editFilters = <EditFilter>[
  const EditFilter('Original', identityMatrix),
  EditFilter('Vívido', chain(saturationMatrix(1.4), contrastMatrix(1.12))),
  EditFilter('Quente', chain(warmthMatrix(1), saturationMatrix(1.1))),
  EditFilter('Frio', chain(warmthMatrix(-1), saturationMatrix(1.05))),
  EditFilter('P&B', saturationMatrix(0)),
  const EditFilter('Sépia', [
    0.393, 0.769, 0.189, 0, 0, //
    0.349, 0.686, 0.168, 0, 0,
    0.272, 0.534, 0.131, 0, 0,
    0, 0, 0, 1, 0,
  ]),
  EditFilter(
    'Dramático',
    chain(
      saturationMatrix(0.8),
      chain(contrastMatrix(1.3), brightnessMatrix(-12)),
    ),
  ),
];

/// Valores dos ajustes, de -100 a 100.
class Adjustments {
  const Adjustments({
    this.brightness = 0,
    this.contrast = 0,
    this.saturation = 0,
    this.warmth = 0,
  });

  final double brightness;
  final double contrast;
  final double saturation;
  final double warmth;

  bool get isDefault =>
      brightness == 0 && contrast == 0 && saturation == 0 && warmth == 0;

  Adjustments copyWith({
    double? brightness,
    double? contrast,
    double? saturation,
    double? warmth,
  }) => Adjustments(
    brightness: brightness ?? this.brightness,
    contrast: contrast ?? this.contrast,
    saturation: saturation ?? this.saturation,
    warmth: warmth ?? this.warmth,
  );

  ColorMatrix get matrix {
    var m = brightnessMatrix(brightness / 100 * 60);
    m = chain(m, contrastMatrix(1 + contrast / 100 * 0.6));
    m = chain(m, saturationMatrix(1 + saturation / 100));
    return chain(m, warmthMatrix(warmth / 100));
  }
}

class Stroke {
  Stroke(this.color, this.width) : points = [];

  final Color color;

  /// Espessura relativa à largura da imagem.
  final double width;

  /// Pontos normalizados (0..1) na área cortada.
  final List<Offset> points;
}

class TextItem {
  TextItem({
    required this.text,
    required this.color,
    required this.size,
    this.position = const Offset(0.5, 0.5),
  });

  String text;
  Color color;

  /// Tamanho da fonte relativo à largura da imagem.
  double size;

  /// Centro normalizado (0..1).
  Offset position;
}
