import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/features/editor/data/edit_pipeline.dart';

const editorPalette = [
  Colors.white,
  Color(0xFF121212),
  Color(0xFFFF5A5F),
  Color(0xFFFFC043),
  Color(0xFFBFC2FF),
  Color(0xFF4D8DFF),
  Color(0xFFC05CFF),
];

const _chipSelected = Color(0xFF4A4A78);

class EditorChip extends StatelessWidget {
  const EditorChip(
    this.label, {
    super.key,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _chipSelected : Colors.transparent,
      shape: StadiumBorder(
        side: selected ? BorderSide.none : BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          height: 44,
          padding: EdgeInsets.symmetric(horizontal: icon == null ? 20 : 16),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              if (icon != null) Icon(icon, size: 22, color: AppColors.text),
              Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: selected ? AppColors.accent : AppColors.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChipRow extends StatelessWidget {
  const _ChipRow(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final (i, c) in children.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            c,
          ],
        ],
      ),
    );
  }
}

class AspectOption {
  const AspectOption(this.label, this.ratio, {this.isFree = false});

  final String label;

  /// Largura / altura; null em "Original" e "Livre".
  final double? ratio;

  /// Corte manual sem proporção fixa.
  final bool isFree;
}

const aspectOptions = [
  AspectOption('Original', null),
  AspectOption('Livre', null, isFree: true),
  AspectOption('1:1', 1),
  AspectOption('4:5', 4 / 5),
  AspectOption('3:4', 3 / 4),
  AspectOption('16:9', 16 / 9),
  AspectOption('9:16', 9 / 16),
];

class CropPanel extends StatelessWidget {
  const CropPanel({
    super.key,
    required this.aspectIndex,
    required this.onAspect,
    required this.onRotateLeft,
    required this.onRotateRight,
    required this.onMirror,
  });

  final int aspectIndex;
  final ValueChanged<int> onAspect;
  final VoidCallback onRotateLeft;
  final VoidCallback onRotateRight;
  final VoidCallback onMirror;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        _ChipRow([
          for (final (i, o) in aspectOptions.indexed)
            EditorChip(
              o.label,
              selected: i == aspectIndex,
              onTap: () => onAspect(i),
            ),
        ]),
        _ChipRow([
          EditorChip(
            'Esquerda',
            icon: Icons.rotate_left,
            selected: false,
            onTap: onRotateLeft,
          ),
          EditorChip(
            'Direita',
            icon: Icons.rotate_right,
            selected: false,
            onTap: onRotateRight,
          ),
          EditorChip(
            'Espelhar',
            icon: Icons.flip,
            selected: false,
            onTap: onMirror,
          ),
        ]),
        Padding(
          padding: EdgeInsets.only(top: 4),
          child: Text(
            'Arraste a moldura e os cantos para cortar manualmente.',
            style: TextStyle(fontSize: 15, color: AppColors.muted),
          ),
        ),
      ],
    );
  }
}

class FiltersPanel extends StatelessWidget {
  const FiltersPanel({
    super.key,
    required this.image,
    required this.selected,
    required this.onSelect,
  });

  final ui.Image image;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: editFilters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 24),
        itemBuilder: (context, i) {
          final isSelected = i == selected;
          return GestureDetector(
            onTap: () => onSelect(i),
            child: Column(
              spacing: 8,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: isSelected ? AppColors.accent : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: ColorFiltered(
                      colorFilter: ColorFilter.matrix(editFilters[i].matrix),
                      child: RawImage(image: image, fit: BoxFit.cover),
                    ),
                  ),
                ),
                Text(
                  editFilters[i].label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? AppColors.accent : AppColors.text,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

enum AdjustKind { brightness, contrast, saturation, warmth }

extension on AdjustKind {
  String get label => switch (this) {
    AdjustKind.brightness => 'Brilho',
    AdjustKind.contrast => 'Contraste',
    AdjustKind.saturation => 'Saturação',
    AdjustKind.warmth => 'Calor',
  };

  double read(Adjustments a) => switch (this) {
    AdjustKind.brightness => a.brightness,
    AdjustKind.contrast => a.contrast,
    AdjustKind.saturation => a.saturation,
    AdjustKind.warmth => a.warmth,
  };

  Adjustments write(Adjustments a, double v) => switch (this) {
    AdjustKind.brightness => a.copyWith(brightness: v),
    AdjustKind.contrast => a.copyWith(contrast: v),
    AdjustKind.saturation => a.copyWith(saturation: v),
    AdjustKind.warmth => a.copyWith(warmth: v),
  };
}

SliderThemeData editorSliderTheme(BuildContext context) =>
    SliderTheme.of(context).copyWith(
      trackHeight: 6,
      activeTrackColor: AppColors.accent,
      inactiveTrackColor: const Color(0xFF2A2B33),
      thumbColor: AppColors.accent,
      overlayColor: Colors.transparent,
      trackShape: const RoundedRectSliderTrackShape(),
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 11),
    );

class AdjustPanel extends StatefulWidget {
  const AdjustPanel({super.key, required this.value, required this.onChanged});

  final Adjustments value;
  final ValueChanged<Adjustments> onChanged;

  @override
  State<AdjustPanel> createState() => _AdjustPanelState();
}

class _AdjustPanelState extends State<AdjustPanel> {
  var _kind = AdjustKind.brightness;

  @override
  Widget build(BuildContext context) {
    final current = _kind.read(widget.value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 18,
      children: [
        _ChipRow([
          for (final k in AdjustKind.values)
            EditorChip(
              k.label,
              selected: k == _kind,
              onTap: () => setState(() => _kind = k),
            ),
        ]),
        Row(
          children: [
            Expanded(
              child: SliderTheme(
                data: editorSliderTheme(context),
                child: Slider(
                  value: current,
                  min: -100,
                  max: 100,
                  onChanged: (v) => widget.onChanged(
                    _kind.write(widget.value, v.roundToDouble()),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 44,
              child: Text(
                '${current.round()}',
                textAlign: TextAlign.end,
                style: TextStyle(fontSize: 18, color: AppColors.text),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class ColorDots extends StatelessWidget {
  const ColorDots({super.key, required this.selected, required this.onSelect});

  final Color selected;
  final ValueChanged<Color> onSelect;

  @override
  Widget build(BuildContext context) {
    // As bolinhas encolhem para caber na largura disponível.
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        final count = editorPalette.length;
        final diameter = ((constraints.maxWidth - gap * (count - 1)) / count)
            .clamp(24.0, 40.0);
        return Row(
          spacing: gap,
          children: [
            for (final color in editorPalette)
              GestureDetector(
                onTap: () => onSelect(color),
                child: Container(
                  width: diameter,
                  height: diameter,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: color == selected
                          ? Colors.white
                          : const Color(0xFF3A3B44),
                      width: color == selected ? 2.5 : 2,
                    ),
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class DrawPanel extends StatelessWidget {
  const DrawPanel({
    super.key,
    required this.color,
    required this.width,
    required this.canUndo,
    required this.onColor,
    required this.onWidth,
    required this.onUndo,
  });

  final Color color;
  final double width;
  final bool canUndo;
  final ValueChanged<Color> onColor;
  final ValueChanged<double> onWidth;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 14,
      children: [
        Row(
          children: [
            Expanded(
              child: ColorDots(selected: color, onSelect: onColor),
            ),
            IconButton(
              tooltip: 'Desfazer',
              iconSize: 26,
              onPressed: canUndo ? onUndo : null,
              icon: const Icon(Icons.undo),
            ),
          ],
        ),
        Row(
          spacing: 16,
          children: [
            Text(
              'Espessura',
              style: TextStyle(fontSize: 18, color: AppColors.muted),
            ),
            Expanded(
              child: SliderTheme(
                data: editorSliderTheme(context),
                child: Slider(
                  value: width,
                  min: 0.004,
                  max: 0.04,
                  onChanged: onWidth,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class TextPanel extends StatelessWidget {
  const TextPanel({
    super.key,
    required this.controller,
    required this.color,
    required this.size,
    required this.canDelete,
    required this.onChangedText,
    required this.onAdd,
    required this.onColor,
    required this.onSize,
    required this.onDelete,
  });

  final TextEditingController controller;
  final Color color;
  final double size;
  final bool canDelete;
  final ValueChanged<String> onChangedText;
  final VoidCallback onAdd;
  final ValueChanged<Color> onColor;
  final ValueChanged<double> onSize;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 12,
      children: [
        Row(
          spacing: 16,
          children: [
            Expanded(
              child: SizedBox(
                height: 44,
                child: TextField(
                  controller: controller,
                  onChanged: onChangedText,
                  onSubmitted: (_) => onAdd(),
                  cursorColor: AppColors.accent,
                  style: const TextStyle(fontSize: 18),
                  decoration: InputDecoration(
                    hintText: 'Digite o texto',
                    filled: true,
                    fillColor: const Color(0xFF1C1D23),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide(color: AppColors.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide(color: AppColors.line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide(color: AppColors.accent),
                    ),
                  ),
                ),
              ),
            ),
            Material(
              color: AppColors.accent,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: onAdd,
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  alignment: Alignment.center,
                  child: Text(
                    'Adicionar',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onAccent,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: ColorDots(selected: color, onSelect: onColor),
            ),
            Material(
              color: const Color(0xFF3A2B2C),
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: 'Remover texto',
                onPressed: canDelete ? onDelete : null,
                icon: Icon(Icons.delete_outline, color: AppColors.danger),
              ),
            ),
          ],
        ),
        Row(
          spacing: 16,
          children: [
            Text(
              'Tamanho',
              style: TextStyle(fontSize: 18, color: AppColors.muted),
            ),
            Expanded(
              child: SliderTheme(
                data: editorSliderTheme(context),
                child: Slider(
                  value: size,
                  min: 0.04,
                  max: 0.16,
                  onChanged: onSize,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
