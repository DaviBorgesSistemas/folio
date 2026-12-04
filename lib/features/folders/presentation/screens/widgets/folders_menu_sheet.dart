import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/shared/widgets/glass.dart';

enum FoldersMenuAction {
  allFiles,
  sort,
  columns,
  listView,
  monthly,
  trash,
  vault,
  newAlbum,
  select,
  settings,
}

typedef _Entry = ({FoldersMenuAction action, IconData icon, String label});

/// Itens do menu "⋮". Muda conforme a tela: pastas (grade ou lista) ou
/// todos os arquivos (diário ou mensal).
List<List<_Entry>> _groups({
  required bool inAllFiles,
  required bool isList,
  required bool monthly,
}) {
  const settings = (
    action: FoldersMenuAction.settings,
    icon: Icons.settings_outlined,
    label: 'Definições',
  );
  const sort = (
    action: FoldersMenuAction.sort,
    icon: Icons.sort,
    label: 'Ordenar por',
  );
  const columns = (
    action: FoldersMenuAction.columns,
    icon: Icons.view_column_outlined,
    label: 'Colunas exibidas',
  );
  const trash = (
    action: FoldersMenuAction.trash,
    icon: Icons.delete_outline,
    label: 'Lixeira',
  );
  const vault = (
    action: FoldersMenuAction.vault,
    icon: Icons.lock_outline,
    label: 'Cofre',
  );

  if (inAllFiles) {
    return [
      [
        (
          action: FoldersMenuAction.allFiles,
          icon: Icons.layers_outlined,
          label: 'Alternar para a exibição de álbuns',
        ),
        sort,
        columns,
        (
          action: FoldersMenuAction.monthly,
          icon: monthly
              ? Icons.calendar_view_day_outlined
              : Icons.calendar_today_outlined,
          label: monthly ? 'Visualização diária' : 'Visualização mensal',
        ),
      ],
      [
        trash,
        vault,
        (
          action: FoldersMenuAction.select,
          icon: Icons.check_box_outlined,
          label: 'Selecione',
        ),
      ],
      [settings],
    ];
  }

  return [
    [
      (
        action: FoldersMenuAction.allFiles,
        icon: Icons.image_outlined,
        label: 'Alternar para a exibição de todos os arquivos',
      ),
      sort,
      // Em lista não há colunas para escolher.
      if (!isList) columns,
      (
        action: FoldersMenuAction.listView,
        icon: isList ? Icons.grid_view : Icons.format_list_bulleted,
        label: isList ? 'Ver como grade' : 'Ver como lista',
      ),
    ],
    [
      trash,
      vault,
      (
        action: FoldersMenuAction.newAlbum,
        icon: Icons.create_new_folder_outlined,
        label: 'Crie um novo álbum',
      ),
    ],
    [settings],
  ];
}

/// Bottom sheet do "⋮" das telas de pastas e de todos os arquivos.
Future<FoldersMenuAction?> showFoldersMenuSheet(
  BuildContext context, {
  bool inAllFiles = false,
  bool isList = false,
  bool monthly = false,
}) {
  final groups = _groups(
    inAllFiles: inAllFiles,
    isList: isList,
    monthly: monthly,
  );
  return showModalBottomSheet<FoldersMenuAction>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => GlassBox(
      radius: 28,
      tint: AppColors.glassBarTint,
      padding: EdgeInsets.fromLTRB(
        8,
        16,
        8,
        16 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < groups.length; i++) ...[
              if (i > 0)
                Container(
                  height: 1,
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  color: AppColors.line.withValues(alpha: 0.6),
                ),
              for (final e in groups[i])
                InkWell(
                  onTap: () => Navigator.of(context).pop(e.action),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Row(
                        spacing: 20,
                        children: [
                          Icon(e.icon, size: 26, color: AppColors.text),
                          Expanded(
                            child: Text(
                              e.label,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    ),
  );
}
