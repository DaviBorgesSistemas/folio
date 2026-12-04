import 'package:flutter/services.dart';

/// Avisa o MediaStore do Android que arquivos mudaram (foram movidos,
/// renomeados, copiados ou apagados), para a galeria do sistema e outros apps
/// não listarem caminhos que já não existem nem deixarem de ver os novos.
class MediaSync {
  MediaSync._();

  static const _channel = MethodChannel('br.com.dcbsys.folio/media');

  /// Reescaneia [paths]. Caminho que não existe mais sai do MediaStore; caminho
  /// novo entra. Nunca lança: é só sincronização, não pode quebrar a operação.
  static Future<void> scan(Iterable<String> paths) async {
    final list = paths.toSet().toList();
    if (list.isEmpty) return;
    try {
      await _channel.invokeMethod<void>('scan', list);
    } catch (_) {
      // Fora do Android (testes, desktop) ou falha do scanner: sem efeito.
    }
  }
}
