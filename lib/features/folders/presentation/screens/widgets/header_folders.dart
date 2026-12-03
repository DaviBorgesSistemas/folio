import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/core/utils/format.dart';
import 'package:folio/features/folders/presentation/screens/folders_controller.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';

class HeaderFolders extends StatelessWidget {
  const HeaderFolders(this.controller, {super.key});

  final FoldersController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 14),
      child: ValueListenableBuilder<ScanState>(
        valueListenable: controller.scan,
        builder: (context, scan, _) => _Summary(scan),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.scan);

  final ScanState scan;

  @override
  Widget build(BuildContext context) {
    final folders = pluralize(scan.folderCount, 'pasta', 'pastas');
    return Text(
      '${formatCount(scan.found)} imagens · ${scan.folderCount} $folders',
      style: const TextStyle(fontSize: 16, color: AppColors.muted),
    );
  }
}
