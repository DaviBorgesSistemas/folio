import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';

class PhotosLoading extends StatelessWidget {
  const PhotosLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: AppColors.accent),
          SizedBox(height: 20),
          Text(
            'Carregando suas fotos…',
            style: TextStyle(fontSize: 16, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
