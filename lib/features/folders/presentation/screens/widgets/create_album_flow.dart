import 'dart:io';
import 'package:folio/core/logging/app_log.dart';

import 'package:flutter/material.dart';
import 'package:folio/core/navigation/fade_route.dart';
import 'package:folio/features/folder_images/presentation/screens/import_images_screen.dart';
import 'package:folio/features/folder_images/presentation/widgets/folder_action_dialogs.dart';
import 'package:folio/features/folders/presentation/screens/folders_controller.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/shared/widgets/app_snack_bar.dart';

/// "Crie um novo álbum": pede o nome, cria a pasta e abre a importação.
Future<void> createAlbumFlow(
  BuildContext context,
  FoldersController controller,
) async {
  final name = await showNameDialog(
    context,
    title: 'Novo álbum',
    hint: 'Insira um nome',
  );
  if (name == null || !context.mounted) return;
  final dir = Directory('/storage/emulated/0/Pictures/$name');
  if (dir.existsSync()) {
    AppSnackBar.show(
      context,
      'Já existe um álbum com esse nome',
      type: AppSnackBarType.error,
    );
    return;
  }
  try {
    await dir.create(recursive: true);
  } catch (e, s) {
    AppLog.error('create_album_flow', e, s);
    if (context.mounted) {
      AppSnackBar.show(
        context,
        'Não foi possível criar o álbum',
        type: AppSnackBarType.error,
      );
    }
    return;
  }
  await controller.addCreatedAlbum(dir.path);
  if (!context.mounted) return;
  final target = ScanRow(name: name, path: dir.path, count: 0, isDone: true);
  final sources = [
    for (final row in controller.destinations)
      if (row.path != dir.path && row.count > 0) row,
  ];
  if (sources.isEmpty) {
    AppSnackBar.show(context, 'Álbum "$name" criado');
    return;
  }
  final imported = await Navigator.of(
    context,
  ).push<int>(FadeRoute(ImportImagesScreen(target: target, sources: sources)));
  controller.reload();
  if (imported != null && context.mounted) {
    AppSnackBar.show(context, '$imported imagens importadas para "$name"');
  }
}
