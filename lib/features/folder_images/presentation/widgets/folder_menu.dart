import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/shared/widgets/glass.dart';

enum SortBy {
  created('Data de criação'),
  name('Nome'),
  size('Tamanho'),
  modified('Última modificação');

  const SortBy(this.label);
  final String label;
}

class SortOption {
  const SortOption(this.by, {required this.ascending});

  final SortBy by;
  final bool ascending;
}

enum _MenuAction { select, sort, columns }

class FolderMenu extends StatelessWidget {
  const FolderMenu({
    super.key,
    required this.onSelect,
    required this.onSort,
    required this.onColumns,
  });

  final VoidCallback onSelect;
  final VoidCallback onSort;
  final VoidCallback onColumns;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_MenuAction>(
      tooltip: 'Mais opções',
      color: const Color(0xF022232C),
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      constraints: const BoxConstraints.tightFor(width: 236),
      padding: const EdgeInsets.all(8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.glassBorder),
      ),
      offset: const Offset(0, 48),
      onSelected: (action) => switch (action) {
        _MenuAction.select => onSelect(),
        _MenuAction.sort => onSort(),
        _MenuAction.columns => onColumns(),
      },
      itemBuilder: (_) => [
        _item(_MenuAction.select, Icons.check_circle_outline, 'Selecionar'),
        _item(_MenuAction.sort, Icons.swap_vert, 'Ordenar por'),
        _item(
          _MenuAction.columns,
          Icons.view_column_outlined,
          'Colunas exibidas',
        ),
      ],
    );
  }
}

PopupMenuEntry<_MenuAction> _item(
  _MenuAction value,
  IconData icon,
  String label,
) => PopupMenuItem<_MenuAction>(
  value: value,
  height: 52,
  child: Row(
    spacing: 16,
    children: [
      Icon(icon, size: 22, color: AppColors.text),
      Text(
        label,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ],
  ),
);

Future<SortOption?> showSortDialog(BuildContext context, SortOption current) {
  return showDialog<SortOption>(
    context: context,
    builder: (_) => _SortDialog(current),
  );
}

Future<int?> showColumnsSheet(BuildContext context, int current) {
  return showModalBottomSheet<int>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (context) => GlassBox(
      radius: 28,
      tint: AppColors.glassBarTint,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Colunas exibidas',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          for (final n in const [2, 3, 4, 5, 6])
            _RadioRow(
              label: '$n colunas',
              selected: n == current,
              onTap: () => Navigator.of(context).pop(n),
            ),
        ],
      ),
    ),
  );
}

class _SortDialog extends StatefulWidget {
  const _SortDialog(this.initial);

  final SortOption initial;

  @override
  State<_SortDialog> createState() => _SortDialogState();
}

class _SortDialogState extends State<_SortDialog> {
  late SortBy _by = widget.initial.by;
  late bool _ascending = widget.initial.ascending;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: GlassBox(
        radius: 28,
        tint: AppColors.glassBarTint,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ordenar por',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            for (final by in SortBy.values)
              _RadioRow(
                label: by.label,
                selected: by == _by,
                onTap: () => setState(() => _by = by),
              ),
            Container(
              height: 1,
              margin: const EdgeInsets.symmetric(vertical: 8),
              color: AppColors.line.withValues(alpha: 0.6),
            ),
            _RadioRow(
              label: 'Ascendente',
              selected: _ascending,
              onTap: () => setState(() => _ascending = true),
            ),
            _RadioRow(
              label: 'Decrescente',
              selected: !_ascending,
              onTap: () => setState(() => _ascending = false),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 8,
              children: [
                _PillButton(
                  label: 'Cancelar',
                  onTap: () => Navigator.of(context).pop(),
                ),
                _PillButton(
                  label: 'OK',
                  primary: true,
                  onTap: () => Navigator.of(
                    context,
                  ).pop(SortOption(_by, ascending: _ascending)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RadioRow extends StatelessWidget {
  const _RadioRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 52,
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: selected ? AppColors.accent : AppColors.text,
                ),
              ),
            ),
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AppColors.accent : null,
                border: selected
                    ? null
                    : Border.all(color: AppColors.muted, width: 2),
              ),
              child: selected
                  ? const Icon(Icons.check, size: 18, color: AppColors.onAccent)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: primary ? AppColors.accent : const Color(0x1AFFFFFF),
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          height: 48,
          padding: EdgeInsets.symmetric(horizontal: primary ? 24 : 20),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: primary ? AppColors.onAccent : AppColors.text,
            ),
          ),
        ),
      ),
    );
  }
}
