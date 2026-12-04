import 'package:flutter/services.dart';

/// Liga/desliga `FLAG_SECURE` na janela: bloqueia captura de tela e esconde o
/// conteúdo na tela de apps recentes. Usado no Cofre.
class SecureScreen {
  SecureScreen._();

  static const _channel = MethodChannel('br.com.dcbsys.folio/secure');

  static Future<void> set(bool enabled) async {
    try {
      await _channel.invokeMethod<void>('setSecure', enabled);
    } on MissingPluginException {
      // Fora do Android (testes, desktop): sem efeito.
    }
  }
}
