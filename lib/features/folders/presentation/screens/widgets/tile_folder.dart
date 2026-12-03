import 'package:flutter/material.dart';
import 'package:folio/core/assets/app_images.dart';
import 'package:folio/core/theme/app_colors.dart';

import '../../../../../shared/widgets/glass.dart';

class TileFolder extends StatelessWidget {
  const TileFolder({super.key});

  static const _radius = Radius.circular(20);

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Mosaico 2x2 com imagens estáticas (por enquanto). Quadrado, para
          // os cantos de cada imagem não serem esticados.
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: Column(
                  spacing: 2,
                  children: [
                    Expanded(
                      child: Row(
                        spacing: 2,
                        children: [
                          _thumb(
                            AppImages.folderCover1,
                            const BorderRadius.only(topLeft: _radius),
                          ),
                          _thumb(
                            AppImages.folderCover2,
                            const BorderRadius.only(topRight: _radius),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Row(
                        spacing: 2,
                        children: [
                          _thumb(
                            AppImages.folderCover3,
                            const BorderRadius.only(bottomLeft: _radius),
                          ),
                          _thumb(
                            AppImages.folderCover4,
                            const BorderRadius.only(bottomRight: _radius),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Favoritas',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),
                Text(
                  '3 imagens',
                  style: TextStyle(fontSize: 14, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _thumb(String asset, BorderRadius radius) {
    return Expanded(
      child: ClipRRect(
        borderRadius: radius,
        child: Image.asset(
          asset,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
        ),
      ),
    );
  }
}
