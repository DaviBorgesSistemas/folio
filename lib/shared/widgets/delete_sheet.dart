import 'package:flutter/material.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/features/settings/data/app_settings.dart';
import 'package:folio/shared/widgets/glass.dart';

enum DeleteChoice { trash, permanent }

/// "Você realmente deseja excluir os arquivos?": lixeira ou para sempre.
/// Com "Mover para a Lixeira" desligado nas definições, só oferece excluir
/// para sempre. Devolve null se o usuário cancelar. Não usar dentro da
/// própria lixeira.
Future<DeleteChoice?> showDeleteSheet(BuildContext context) {
  final useTrash = getIt<AppSettings>().moveToTrash.value;
  return showModalBottomSheet<DeleteChoice>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (context) => GlassBox(
      radius: 28,
      tint: AppColors.glassBarTint,
      padding: EdgeInsets.fromLTRB(
        24,
        28,
        24,
        24 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          const Text(
            'Você realmente deseja excluir os arquivos?',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          if (useTrash)
            _SheetButton(
              label: 'Mover para a Lixeira',
              fill: AppColors.accent,
              color: AppColors.onAccent,
              onTap: () => Navigator.of(context).pop(DeleteChoice.trash),
            ),
          _SheetButton(
            label: 'Excluir permanentemente',
            fill: const Color(0x1AFFFFFF),
            color: AppColors.danger,
            onTap: () => Navigator.of(context).pop(DeleteChoice.permanent),
          ),
        ],
      ),
    ),
  );
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({
    required this.label,
    required this.fill,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color fill;
  final Color color;
  final VoidCallback onTap;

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
            height: 56,
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 17,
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
