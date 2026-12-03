import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/core/utils/format.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';

class ScanRowTile extends StatelessWidget {
  const ScanRowTile({super.key, required this.row});

  final ScanRow row;

  String get _countLabel =>
      row.isDone ? formatCount(row.count) : '${formatCount(row.count)}…';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        spacing: 12,
        children: [
          _StatusIcon(isDone: row.isDone),
          Expanded(
            child: Text(
              row.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
          ),
          Text(
            _countLabel,
            style: TextStyle(
              fontSize: 15,
              color: row.isDone ? AppColors.muted : AppColors.accent,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.isDone});

  final bool isDone;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: isDone
          ? const Icon(Icons.check, size: 22, color: AppColors.accent)
          : const Padding(
              padding: EdgeInsets.all(2),
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.accent,
              ),
            ),
    );
  }
}
