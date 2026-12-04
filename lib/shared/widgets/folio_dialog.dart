import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/shared/widgets/glass.dart';

/// Diálogo de confirmação no padrão do design. Devolve true se confirmou.
Future<bool> showFolioConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: GlassBox(
        tint: AppColors.glassBarTint,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            Text(
              message,
              style: TextStyle(
                fontSize: 15,
                height: 1.45,
                color: AppColors.muted,
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 10,
              children: [
                _Pill(
                  'Cancelar',
                  onTap: () => Navigator.of(context).pop(false),
                ),
                _Pill(
                  confirmLabel,
                  fill: danger ? AppColors.danger : AppColors.accent,
                  color: danger ? const Color(0xFF690005) : AppColors.onAccent,
                  onTap: () => Navigator.of(context).pop(true),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}

class _Pill extends StatelessWidget {
  _Pill(
    this.label, {
    required this.onTap,
    this.fill = const Color(0x1AFFFFFF),
    Color? color,
  }) : color = color ?? AppColors.text;

  final String label;
  final VoidCallback onTap;
  final Color fill;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: fill,
      shape: const StadiumBorder(),
      child: Semantics(
        button: true,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 22),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
