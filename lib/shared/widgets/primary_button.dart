import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  }) : filled = true;

  const PrimaryButton.transparent({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  }) : filled = false;

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool filled;

  static const _disabledOpacity = 0.55;

  @override
  Widget build(BuildContext context) {
    final foreground = filled ? AppColors.onAccentStrong : AppColors.accent;

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: filled ? AppColors.accent : Colors.transparent,
          foregroundColor: foreground,
          disabledBackgroundColor: filled
              ? AppColors.accent.withValues(alpha: _disabledOpacity)
              : Colors.transparent,
          disabledForegroundColor: foreground.withValues(
            alpha: _disabledOpacity,
          ),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        child: icon != null
            ? Row(
                spacing: 8,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [Icon(icon), Text(label)],
              )
            : Text(label),
      ),
    );
  }
}
