import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/shared/widgets/glass.dart';

class ViewerActionBar extends StatelessWidget {
  const ViewerActionBar({
    super.key,
    required this.onShare,
    required this.onLock,
    required this.onDelete,
    required this.onEdit,
    required this.onMore,
  });

  final VoidCallback onShare;
  final VoidCallback onLock;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  /// Recebe o contexto do botão para ancorar o menu nele.
  final void Function(BuildContext anchor) onMore;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 68,
      child: GlassBox(
        tint: AppColors.glassBarTint,
        child: Row(
          children: [
            _Action(Icons.share_outlined, 'Compartilhar', (_) => onShare()),
            _Action(Icons.lock_outline, 'Bloquear', (_) => onLock()),
            _Action(
              Icons.delete_outline,
              'Excluir',
              (_) => onDelete(),
              color: AppColors.danger,
            ),
            _Action(Icons.auto_fix_high, 'Editar', (_) => onEdit()),
            _Action(Icons.more_vert, 'Mais', onMore),
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  _Action(this.icon, this.label, this.onTap, {Color? color})
    : color = color ?? AppColors.text;

  final IconData icon;
  final String label;
  final void Function(BuildContext anchor) onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: () => onTap(context),
        child: InkWell(
          onTap: () => onTap(context),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 4,
            children: [
              Icon(icon, size: 24, color: color),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(fontSize: 11, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
