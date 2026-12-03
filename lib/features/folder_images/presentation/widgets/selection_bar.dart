import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/shared/widgets/glass.dart';

class SelectionBar extends StatelessWidget {
  const SelectionBar({
    super.key,
    required this.enabled,
    required this.onFavorite,
    required this.onDelete,
  });

  final bool enabled;
  final VoidCallback onFavorite;
  final VoidCallback onDelete;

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
          ],
        ),
      ),
    );
  }
}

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
    return InkWell(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.45 : 1,
        child: Column(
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
        ),
      ),
    );
  }
}
