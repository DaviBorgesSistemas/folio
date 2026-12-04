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

enum _MenuAction { select, sort, rename, lock, slideshow, columns }

class FolderMenu extends StatelessWidget {
  const FolderMenu({
    super.key,
    required this.onSelect,
    required this.onSort,
    required this.onSlideshow,
    required this.onColumns,
    required this.onLock,
    this.onRename,
  });

  /// Null esconde o item (já está no modo de seleção).
  final VoidCallback? onSelect;
  final VoidCallback onSort;
  final VoidCallback onSlideshow;
  final VoidCallback onColumns;
  final VoidCallback onLock;

  /// Só informado quando exatamente uma imagem está selecionada.
  final VoidCallback? onRename;

  @override
  Widget build(BuildContext context) {
    return FolioMenuButton<_MenuAction>(
      items: [
        if (onSelect != null)
          (
            value: _MenuAction.select,
            icon: Icons.check_circle_outline,
            label: 'Selecionar',
          ),
        (value: _MenuAction.sort, icon: Icons.swap_vert, label: 'Ordenar por'),
        if (onRename != null)
          (
            value: _MenuAction.rename,
            icon: Icons.edit_outlined,
            label: 'Renomear',
          ),
        (value: _MenuAction.lock, icon: Icons.lock_outline, label: 'Bloquear'),
        (
          value: _MenuAction.slideshow,
          icon: Icons.play_arrow_outlined,
          label: 'Slideshow',
        ),
        (
          value: _MenuAction.columns,
          icon: Icons.view_column_outlined,
          label: 'Colunas exibidas',
        ),
      ],
      onSelected: (action) => switch (action) {
        _MenuAction.select => onSelect?.call(),
        _MenuAction.sort => onSort(),
        _MenuAction.rename => onRename?.call(),
        _MenuAction.lock => onLock(),
        _MenuAction.slideshow => onSlideshow(),
        _MenuAction.columns => onColumns(),
      },
    );
  }
}

typedef FolioMenuEntry<T> = ({T value, IconData icon, String label});

const _menuWidth = 236.0;
const _menuItemHeight = 52.0;
const _menuMargin = 8.0;

/// Menu que cresce a partir do botão tocado ([anchor]): abre para baixo se
/// couber, senão para cima, alinhado à borda direita do botão.
Future<T?> showFolioMenu<T>(
  BuildContext context,
  BuildContext anchor, {
  required List<FolioMenuEntry<T>> items,
}) {
  final box = anchor.findRenderObject()! as RenderBox;
  final button = box.localToGlobal(Offset.zero) & box.size;
  final screen = MediaQuery.sizeOf(context);
  final safe = MediaQuery.paddingOf(context);
  final height = items.length * _menuItemHeight + 16;

  final fitsBelow =
      button.bottom + _menuMargin + height <=
      screen.height - safe.bottom - _menuMargin;
  final top = fitsBelow
      ? button.bottom + _menuMargin
      : button.top - _menuMargin - height;
  final left = (button.right - _menuWidth).clamp(
    _menuMargin,
    screen.width - _menuWidth - _menuMargin,
  );
  // O menu "nasce" do centro do botão.
  final origin = Alignment(
    ((button.center.dx - left) / _menuWidth) * 2 - 1,
    ((button.center.dy - top) / height) * 2 - 1,
  );

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fechar menu',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 180),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeIn,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          alignment: origin,
          scale: Tween(begin: 0.6, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
    pageBuilder: (dialogContext, _, _) => Stack(
      children: [
        Positioned(
          left: left,
          top: top,
          width: _menuWidth,
          child: Material(
            color: const Color(0xF022232C),
            elevation: 8,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(color: AppColors.glassBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final item in items)
                    InkWell(
                      onTap: () => Navigator.of(dialogContext).pop(item.value),
                      child: SizedBox(
                        height: _menuItemHeight,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Row(
                            spacing: 16,
                            children: [
                              Icon(item.icon, size: 22, color: AppColors.text),
                              Text(
                                item.label,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Botão "⋮" que abre um [showFolioMenu] a partir dele mesmo.
class FolioMenuButton<T> extends StatelessWidget {
  const FolioMenuButton({
    super.key,
    required this.items,
    required this.onSelected,
  });

  final List<FolioMenuEntry<T>> items;
  final void Function(T value) onSelected;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Mais opções',
      icon: const Icon(Icons.more_vert),
      onPressed: () async {
        final value = await showFolioMenu<T>(context, context, items: items);
        if (value != null) onSelected(value);
      },
    );
  }
}

Future<SortOption?> showSortDialog(BuildContext context, SortOption current) {
  return showModalBottomSheet<SortOption>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _SortDialog(current),
  );
}

Future<int?> showColumnsSheet(
  BuildContext context,
  int current, {
  List<int> options = const [2, 3, 4, 5, 6],
}) {
  return showModalBottomSheet<int>(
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
        children: [
          const Text(
            'Colunas exibidas',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          for (final n in options)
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
    return SingleChildScrollView(
      child: GlassBox(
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
                  ? Icon(Icons.check, size: 18, color: AppColors.onAccent)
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
