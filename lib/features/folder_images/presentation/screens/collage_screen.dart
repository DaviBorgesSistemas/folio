import 'dart:io';
import 'package:folio/core/logging/app_log.dart';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:folio/shared/media/media_image.dart';
import 'package:flutter/rendering.dart';
import 'package:folio/core/theme/app_colors.dart';

/// Monta uma grade com as imagens escolhidas e salva como PNG.
/// Ao salvar, devolve o caminho do arquivo criado.
class CollageScreen extends StatefulWidget {
  const CollageScreen({super.key, required this.paths, required this.saveDir});

  final List<String> paths;
  final String saveDir;

  @override
  State<CollageScreen> createState() => _CollageScreenState();
}

class _CollageScreenState extends State<CollageScreen> {
  static const _maxImages = 9;

  final _boundary = GlobalKey();
  var _isSaving = false;

  List<String> get _paths => widget.paths.take(_maxImages).toList();

  int get _columns => _paths.length <= 4 ? 2 : 3;

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      final render =
          _boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await render.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final file = File('${widget.saveDir}/Colagem_$stamp.png');
      await file.writeAsBytes(data!.buffer.asUint8List());
      if (mounted) Navigator.of(context).pop(file.path);
    } catch (e, s) {
      AppLog.error('collage_screen', e, s);
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível salvar a colagem')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final extra = widget.paths.length - _paths.length;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Colagem',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          if (extra > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Usando as $_maxImages primeiras imagens.',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: RepaintBoundary(
                  key: _boundary,
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: ColoredBox(
                      color: Colors.white,
                      child: GridView.count(
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: _columns,
                        mainAxisSpacing: 4,
                        crossAxisSpacing: 4,
                        padding: const EdgeInsets.all(4),
                        children: [
                          for (final path in _paths)
                            Image(
                              image: mediaImage(path, cacheWidth: 800),
                              fit: BoxFit.cover,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              8,
              24,
              16 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.onAccent,
                  shape: const StadiumBorder(),
                ),
                onPressed: _isSaving ? null : _save,
                child: Text(
                  _isSaving ? 'Salvando…' : 'Salvar colagem',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
