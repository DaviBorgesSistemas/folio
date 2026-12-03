import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/core/utils/format.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';

class ScanHeader extends StatelessWidget {
  const ScanHeader({super.key, required this.state});

  final ScanState state;

  String get _subtitle {
    if (state.isPreparing) return 'imagens encontradas';
    final folders = pluralize(state.folderCount, 'pasta', 'pastas');
    return 'imagens encontradas em ${state.folderCount} $folders';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Lendo seu celular',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.accent,
            height: 1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          formatCount(state.found),
          style: const TextStyle(
            fontSize: 64,
            fontWeight: FontWeight.w800,
            color: AppColors.text,
            height: 1,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _subtitle,
          style: const TextStyle(fontSize: 16, color: AppColors.muted),
        ),
      ],
    );
  }
}
