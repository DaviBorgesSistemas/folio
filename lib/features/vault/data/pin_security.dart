import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// PBKDF2-HMAC-SHA256 (RFC 8018), uma única saída de 32 bytes.
///
/// Derivação lenta de propósito: cada tentativa de PIN custa [iterations]
/// rodadas de HMAC, o que encarece um ataque offline sobre o hash guardado.
Uint8List pbkdf2Sha256(List<int> password, List<int> salt, int iterations) {
  assert(iterations >= 1);
  final hmac = Hmac(sha256, password);
  var u = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
  final result = Uint8List.fromList(u);
  for (var i = 1; i < iterations; i++) {
    u = hmac.convert(u).bytes;
    for (var j = 0; j < result.length; j++) {
      result[j] ^= u[j];
    }
  }
  return result;
}

/// Compara sem parar no primeiro byte diferente, para o tempo de resposta não
/// revelar quantos bytes batem.
bool constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

/// Erros seguidos que ainda não geram espera.
const pinFreeAttempts = 4;

/// Maior espera entre tentativas.
const pinMaxLock = Duration(hours: 1);

/// Espera depois de [failures] erros seguidos: nenhuma até [pinFreeAttempts],
/// 30 s no erro seguinte e o dobro a cada novo erro, até [pinMaxLock].
Duration pinLockFor(int failures) {
  if (failures <= pinFreeAttempts) return Duration.zero;
  final doublings = failures - pinFreeAttempts - 1;
  if (doublings >= 7) return pinMaxLock; // 30 s * 2^7 já passa de 1 h
  final seconds = 30 * (1 << doublings);
  final lock = Duration(seconds: seconds);
  return lock > pinMaxLock ? pinMaxLock : lock;
}
