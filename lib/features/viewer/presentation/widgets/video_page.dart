import 'dart:io';

import 'package:flutter/material.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/features/settings/data/app_settings.dart';
import 'package:folio/features/viewer/presentation/screens/image_viewer_screen.dart';
import 'package:folio/shared/media/media_image.dart';
import 'package:video_player/video_player.dart';

/// Vídeo em tela cheia: miniatura até tocar em play; toque pausa/retoma.
class VideoPage extends StatefulWidget {
  const VideoPage({super.key, required this.path, this.isActive = true});

  final String path;
  final bool isActive;

  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<VideoPage> {
  VideoPlayerController? _controller;

  @override
  void initState() {
    super.initState();
    _autoplayIfActive();
  }

  @override
  void didUpdateWidget(VideoPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isActive) {
      _controller?.pause();
    } else if (!oldWidget.isActive) {
      _autoplayIfActive();
    }
  }

  /// "Reproduzir vídeos automaticamente": ao ficar visível, já começa.
  void _autoplayIfActive() {
    if (!widget.isActive || _controller != null) return;
    if (!getIt<AppSettings>().autoplayVideos.value) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _controller == null && widget.isActive) _start();
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final controller = VideoPlayerController.file(File(widget.path));
    setState(() => _controller = controller);
    await controller.initialize();
    await controller.setLooping(true);
    if (!mounted) return;
    if (widget.isActive) await controller.play();
    if (mounted) setState(() {});
  }

  void _toggle() {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    c.value.isPlaying ? c.pause() : c.play();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final ready = c != null && c.value.isInitialized;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: ready ? _toggle : null,
      child: SizedBox.expand(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Hero(
              tag: imageHeroTag(widget.path),
              child: ready
                  ? Center(
                      child: AspectRatio(
                        aspectRatio: c.value.aspectRatio,
                        child: VideoPlayer(c),
                      ),
                    )
                  : Image(
                      image: mediaImage(widget.path),
                      fit: BoxFit.contain,
                      width: double.infinity,
                      height: double.infinity,
                      errorBuilder: (_, _, _) => const Center(
                        child: Icon(Icons.videocam_off_outlined, size: 48),
                      ),
                    ),
            ),
            if (c == null)
              IconButton(
                iconSize: 64,
                color: Colors.white,
                icon: const Icon(Icons.play_circle_outline),
                onPressed: _start,
              )
            else if (!ready)
              const CircularProgressIndicator()
            else
              ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: c,
                builder: (_, v, _) => v.isPlaying
                    ? const SizedBox.shrink()
                    : const IgnorePointer(
                        child: Icon(
                          Icons.play_circle_outline,
                          size: 64,
                          color: Colors.white,
                        ),
                      ),
              ),
          ],
        ),
      ),
    );
  }
}
