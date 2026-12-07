import 'package:flutter/services.dart';
import 'package:folio/core/logging/app_log.dart';

/// "Abrir com": mostra o seletor de apps do Android para um arquivo.
class OpenWith {
  OpenWith._();

  static const _channel = MethodChannel('br.com.dcbsys.folio/open');

  /// Devolve `false` se o seletor não pôde ser aberto.
  static Future<bool> open(String path) async {
    try {
      await _channel.invokeMethod<void>('open', path);
      return true;
    } catch (e, s) {
      AppLog.error('open_with', e, s);
      return false;
    }
  }
}
