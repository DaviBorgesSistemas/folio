import 'package:flutter/material.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/features/folder_images/data/folder_images_loader.dart';
import 'package:folio/features/viewer/presentation/screens/image_viewer_screen.dart';
import 'package:folio/shared/widgets/glass.dart';

Future<void> showImageInfoSheet(BuildContext context, FolderImage image) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _InfoSheet(image),
  );
}

class _InfoSheet extends StatelessWidget {
  const _InfoSheet(this.image);

  final FolderImage image;

  static String _fullDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return GlassBox(
      radius: 28,
      tint: AppColors.glassBarTint,
      padding: EdgeInsets.fromLTRB(
        24,
        28,
        24,
        24 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: FutureBuilder<Size?>(
        future: imageSize(image.path),
        builder: (context, snapshot) {
          final size = snapshot.data;
          final resolution = size == null
              ? '—'
              : '${size.width.round()} × ${size.height.round()} '
                    '(${(size.width * size.height / 1e6).toStringAsFixed(1).replaceAll('.', ',')} MP)';
          final rows = [
            ('Nome', image.name),
            ('Caminho', image.path.substring(0, image.path.lastIndexOf('/'))),
            ('Tamanho', formatBytes(image.size)),
            ('Resolução', resolution),
            ('Última modificação', _fullDate(image.modified)),
            ('Data de criação', _fullDate(image.created)),
          ];
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Informações',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 20),
              for (final (label, value) in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      SizedBox(
                        width: 104,
                        child: Text(
                          label,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          value,
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.onAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'OK',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
