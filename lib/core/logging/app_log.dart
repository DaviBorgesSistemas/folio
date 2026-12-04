import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Log local de erros: fica só no aparelho (`folio.log` no armazenamento
/// privado do app), nunca é enviado a lugar nenhum. Serve para entender por
/// que uma operação falhou, em vez de engolir o erro em silêncio.
///
/// Privacidade: registra a etiqueta, o tipo e a mensagem do erro, sem caminhos
/// de arquivo (podem revelar nomes de fotos, inclusive do Cofre).
class AppLog {
  AppLog._();

  static const _maxBytes = 256 * 1024;
  static const _fileName = 'folio.log';

  static final List<String> _recent = [];
  static File? _file;
  static Future<void> _queue = Future.value();

  /// Últimas linhas, para testes e telas de diagnóstico.
  static List<String> get recent => List.unmodifiable(_recent);

  /// O arquivo do log, já com tudo gravado; `null` se ainda não há nada.
  static Future<File?> exportFile() async {
    try {
      await _queue;
      final file = _file ??= File(
        '${(await getApplicationSupportDirectory()).path}/$_fileName',
      );
      return await file.exists() && await file.length() > 0 ? file : null;
    } catch (_) {
      return null;
    }
  }

  /// Liga o registro de erros não tratados do Flutter e da plataforma.
  static void install() {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      error('flutter', details.exception, details.stack);
      previous?.call(details);
    };
    PlatformDispatcher.instance.onError = (e, s) {
      error('plataforma', e, s);
      return false;
    };
  }

  /// Registra um erro. Nunca lança.
  static void error(String tag, Object error, [StackTrace? stack]) {
    final first = stack
        ?.toString()
        .split('\n')
        .firstWhere((l) => l.contains('package:folio'), orElse: () => '')
        .trim();
    final line =
        '${DateTime.now().toIso8601String()} [$tag] '
        '${error.runtimeType}: ${_clean(error.toString())}'
        '${first == null || first.isEmpty ? '' : ' @ $first'}';
    _recent.add(line);
    if (_recent.length > 200) _recent.removeAt(0);
    if (kDebugMode) debugPrint(line);
    _queue = _queue.then((_) => _write(line)).catchError((_) {});
  }

  /// Tira caminhos de arquivo da mensagem.
  static String _clean(String text) => text
      .replaceAll(RegExp(r'(/[^\s/:,)]+){2,}'), '<caminho>')
      .replaceAll('\n', ' ');

  static Future<void> _write(String line) async {
    try {
      final file = _file ??= File(
        '${(await getApplicationSupportDirectory()).path}/$_fileName',
      );
      if (await file.exists() && await file.length() > _maxBytes) {
        final old = File('${file.path}.1');
        if (await old.exists()) await old.delete();
        await file.rename(old.path);
      }
      await file.writeAsString('$line\n', mode: FileMode.append);
    } catch (_) {
      // Sem disco ou fora do Android (testes): fica só na memória.
    }
  }
}
