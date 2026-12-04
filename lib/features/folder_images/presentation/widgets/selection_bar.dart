import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/features/folder_images/presentation/widgets/folder_menu.dart';
import 'package:folio/shared/widgets/glass.dart';

class SelectionBar extends StatelessWidget {
  const SelectionBar({
    super.key,
    required this.enabled,
    required this.onShare,
    required this.onFavorite,
    required this.onDelete,
    this.single = false,
    this.onMore,
  });

  final bool enabled;
  final VoidCallback onShare;
  final VoidCallback onFavorite;
  final VoidCallback onDelete;

  /// Há exatamente uma imagem selecionada (libera Renomear, Editar etc.).
  final bool single;
  final void Function(MoreAction action)? onMore;

  /// Uma imagem: Renomear, Editar e Definir como. Duas ou mais: Colagem.
  List<(MoreAction, IconData, String)> get _moreActions => [
    (MoreAction.copyTo, Icons.copy_outlined, 'Copiar para'),
    (MoreAction.moveTo, Icons.drive_file_move_outlined, 'Mover para'),
    if (single) (MoreAction.rename, Icons.edit_outlined, 'Renomear'),
    (MoreAction.favorite, Icons.favorite_border, 'Favorito'),
    if (single) (MoreAction.edit, Icons.auto_fix_high, 'Editar'),
    if (single) (MoreAction.setAs, Icons.smartphone, 'Definir como'),
    if (!single) (MoreAction.collage, Icons.dashboard_outlined, 'Colagem'),
    (MoreAction.info, Icons.info_outline, 'Informações'),
  ];

  Future<void> _openMore(BuildContext anchor) async {
    final action = await showFolioMenu<MoreAction>(
      anchor,
      anchor,
      items: [
        for (final a in _moreActions) (value: a.$1, icon: a.$2, label: a.$3),
      ],
    );
    if (action != null) onMore?.call(action);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 68,
      child: GlassBox(
        tint: AppColors.glassBarTint,
        child: Row(
          children: [
            Expanded(
              child: _BarButton(
                icon: Icons.share_outlined,
                label: 'Compartilhar',
                color: AppColors.text,
                onTap: enabled ? onShare : null,
              ),
            ),
            Expanded(
              child: _BarButton(
                icon: Icons.favorite_border,
                label: 'Favoritar',
                color: AppColors.text,
                onTap: enabled ? onFavorite : null,
              ),
            ),
            Expanded(
              child: _BarButton(
                icon: Icons.delete_outline,
                label: 'Excluir',
                color: AppColors.danger,
                onTap: enabled ? onDelete : null,
              ),
            ),
            if (onMore != null)
              Expanded(
                child: Builder(
                  builder: (context) => _BarButton(
                    icon: Icons.more_horiz,
                    label: 'Mais',
                    color: AppColors.text,
                    onTap: enabled ? () => _openMore(context) : null,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

enum MoreAction { copyTo, moveTo, rename, favorite, edit, setAs, collage, info }

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? 0.45 : 1,
          child: _BarContent(icon: icon, label: label, color: color),
        ),
      ),
    );
  }
}

class _BarContent extends StatelessWidget {
  const _BarContent({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 4,
      children: [
        Icon(icon, size: 24, color: color),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}
