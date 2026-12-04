import 'dart:io';

String _dirOf(String path) => path.substring(0, path.lastIndexOf('/'));

String _nameOf(String path) => path.substring(path.lastIndexOf('/') + 1);

/// Caminho livre em [dir]: acrescenta " (1)", " (2)"… se o nome já existe.
String _freePath(String dir, String name) {
  var candidate = '$dir/$name';
  if (!File(candidate).existsSync()) return candidate;
  final dot = name.lastIndexOf('.');
  final base = dot < 0 ? name : name.substring(0, dot);
  final ext = dot < 0 ? '' : name.substring(dot);
  for (var i = 1; ; i++) {
    candidate = '$dir/$base ($i)$ext';
    if (!File(candidate).existsSync()) return candidate;
  }
}

/// Copia a imagem para a pasta [destDir] e devolve o novo caminho.
Future<String> copyImage(String path, String destDir) async {
  await Directory(destDir).create(recursive: true);
  final target = _freePath(destDir, _nameOf(path));
  await File(path).copy(target);
  return target;
}

/// Move a imagem para [destDir] (copia e apaga se for outro volume).
Future<String> moveImage(String path, String destDir) async {
  await Directory(destDir).create(recursive: true);
  final target = _freePath(destDir, _nameOf(path));
  try {
    await File(path).rename(target);
  } on FileSystemException {
    await File(path).copy(target);
    await File(path).delete();
  }
  return target;
}

/// Renomeia a imagem na própria pasta. Devolve null se o nome já existe.
Future<String?> renameImage(String path, String newName) async {
  final target = '${_dirOf(path)}/$newName';
  if (target == path) return path;
  if (File(target).existsSync()) return null;
  await File(path).rename(target);
  return target;
}
