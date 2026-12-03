import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/shared/widgets/glass.dart';

enum AppSnackBarType { info, error }

class AppSnackBar {
  static void show(
    BuildContext context,
    String message, {
    AppSnackBarType type = AppSnackBarType.info,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.transparent,
          elevation: 0,
          margin: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          padding: EdgeInsets.zero,
          content: _SnackBarContent(message: message, type: type),
        ),
      );
  }
}

class _SnackBarContent extends StatelessWidget {
  const _SnackBarContent({required this.message, required this.type});

  final String message;
  final AppSnackBarType type;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (type) {
      AppSnackBarType.info => (Icons.info_outline_rounded, AppColors.accent),
      AppSnackBarType.error => (Icons.priority_high_rounded, AppColors.danger),
    };

    return GlassBox(
      tint: AppColors.glassBarTint,
      padding: const EdgeInsets.fromLTRB(10, 10, 20, 10),
      child: Row(
        spacing: 12,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
