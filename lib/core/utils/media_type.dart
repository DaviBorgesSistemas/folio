// Tipo de mídia pelo nome do arquivo (extensão).

const _imageExtensions = {
  'jpg',
  'jpeg',
  'png',
  'gif',
  'webp',
  'bmp',
  'heic',
  'heif',
};
const _videoExtensions = {
  'mp4',
  'mkv',
  'mov',
  'avi',
  'webm',
  '3gp',
  'm4v',
  'mpeg',
  'mpg',
};

String _extensionOf(String path) {
  final dotIndex = path.lastIndexOf('.');
  if (dotIndex < 0) return '';
  return path.substring(dotIndex + 1).toLowerCase();
}

bool isImagePath(String path) => _imageExtensions.contains(_extensionOf(path));

bool isVideoPath(String path) => _videoExtensions.contains(_extensionOf(path));

/// Foto ou vídeo: tudo que o app lista.
bool isMediaPath(String path) => isImagePath(path) || isVideoPath(path);
