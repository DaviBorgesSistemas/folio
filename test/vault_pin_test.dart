import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/features/vault/data/pin_security.dart';
import 'package:folio/features/vault/data/vault_repository_impl.dart';
import 'package:folio/features/vault/domain/repositories/vault_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

String hex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  group('pbkdf2Sha256', () {
    // Vetores de teste de PBKDF2-HMAC-SHA256 (publicados junto da RFC 7914).
    test('1 iteração', () {
      final out = pbkdf2Sha256(utf8.encode('password'), utf8.encode('salt'), 1);
      expect(
        hex(out),
        '120fb6cffcf8b32c43e7225256c4f837a86548c9'
        '2ccc35480805987cb70be17b',
      );
    });

    test('2 iterações', () {
      final out = pbkdf2Sha256(utf8.encode('password'), utf8.encode('salt'), 2);
      expect(
        hex(out),
        'ae4d0c95af6b46d32d0adff928f06dd02a303f8e'
        'f3c251dfd6e2d85a95474c43',
      );
    });

    test('4096 iterações', () {
      final out = pbkdf2Sha256(
        utf8.encode('password'),
        utf8.encode('salt'),
        4096,
      );
      expect(
        hex(out),
        'c5e478d59288c841aa530db6845c4c8d962893a0'
        '01ce4e11a4963873aa98134a',
      );
    });
  });

  test('constantTimeEquals compara conteúdo e tamanho', () {
    expect(constantTimeEquals([1, 2, 3], [1, 2, 3]), isTrue);
    expect(constantTimeEquals([1, 2, 3], [1, 2, 4]), isFalse);
    expect(constantTimeEquals([1, 2], [1, 2, 3]), isFalse);
  });

  test('pinLockFor: livre até 4 erros, 30 s no 5º e dobra até 1 h', () {
    expect(pinLockFor(1), Duration.zero);
    expect(pinLockFor(4), Duration.zero);
    expect(pinLockFor(5), const Duration(seconds: 30));
    expect(pinLockFor(6), const Duration(seconds: 60));
    expect(pinLockFor(7), const Duration(seconds: 120));
    expect(pinLockFor(11), const Duration(minutes: 32));
    expect(pinLockFor(12), pinMaxLock);
    expect(pinLockFor(500), pinMaxLock);
  });

  group('VaultRepositoryImpl PIN', () {
    late DateTime clock;

    VaultRepositoryImpl newRepo() =>
        VaultRepositoryImpl(pinIterations: 5, now: () => clock);

    setUp(() {
      clock = DateTime(2026, 12, 4, 12);
      SharedPreferences.setMockInitialValues({});
    });

    test('PIN certo abre, errado não', () async {
      final repo = newRepo();
      await repo.setPin('1234');

      expect((await repo.verifyPin('1234')).isOk, isTrue);
      expect((await repo.verifyPin('0000')).status, PinStatus.wrong);
    });

    test('sem PIN definido, nada abre', () async {
      expect((await newRepo().verifyPin('1234')).status, PinStatus.wrong);
    });

    test('o hash guardado não é o SHA-256 simples', () async {
      final repo = newRepo();
      await repo.setPin('1234');
      final prefs = await SharedPreferences.getInstance();
      final salt = prefs.getString('vault_pin_salt')!;
      final simple = sha256.convert(utf8.encode('$salt:1234')).toString();

      expect(prefs.getString('vault_pin_hash'), isNot(simple));
      expect(prefs.getInt('vault_pin_iterations'), 5);
    });

    test('4 erros seguem livres; o 5º gera espera de 30 s', () async {
      final repo = newRepo();
      await repo.setPin('1234');

      for (var i = 0; i < 4; i++) {
        final check = await repo.verifyPin('0000');
        expect(check.status, PinStatus.wrong);
        expect(check.lockRemaining, Duration.zero);
      }
      final fifth = await repo.verifyPin('0000');

      expect(fifth.status, PinStatus.wrong);
      expect(fifth.lockRemaining, const Duration(seconds: 30));
    });

    test('durante a espera nem o PIN certo abre', () async {
      final repo = newRepo();
      await repo.setPin('1234');
      for (var i = 0; i < 5; i++) {
        await repo.verifyPin('0000');
      }

      final check = await repo.verifyPin('1234');

      expect(check.status, PinStatus.locked);
      expect(check.lockRemaining, greaterThan(Duration.zero));
    });

    test('a espera sobrevive a reiniciar o app', () async {
      final first = newRepo();
      await first.setPin('1234');
      for (var i = 0; i < 5; i++) {
        await first.verifyPin('0000');
      }

      final afterRestart = newRepo(); // nova instância, mesmos dados salvos

      expect(await afterRestart.lockRemaining(), const Duration(seconds: 30));
      expect((await afterRestart.verifyPin('1234')).status, PinStatus.locked);
    });

    test('passada a espera, o PIN certo abre e zera os erros', () async {
      final repo = newRepo();
      await repo.setPin('1234');
      for (var i = 0; i < 5; i++) {
        await repo.verifyPin('0000');
      }

      clock = clock.add(const Duration(seconds: 31));
      expect((await repo.verifyPin('1234')).isOk, isTrue);

      // Contador zerado: voltam a valer 4 erros livres.
      for (var i = 0; i < 4; i++) {
        expect((await repo.verifyPin('0000')).lockRemaining, Duration.zero);
      }
    });

    test('erro depois da espera dobra o tempo', () async {
      final repo = newRepo();
      await repo.setPin('1234');
      for (var i = 0; i < 5; i++) {
        await repo.verifyPin('0000');
      }
      clock = clock.add(const Duration(seconds: 31));

      final sixth = await repo.verifyPin('0000');

      expect(sixth.lockRemaining, const Duration(seconds: 60));
    });

    test('relógio atrasado não passa do teto de 1 hora', () async {
      final repo = newRepo();
      await repo.setPin('1234');
      for (var i = 0; i < 12; i++) {
        clock = clock.add(const Duration(hours: 2));
        await repo.verifyPin('0000');
      }

      clock = clock.subtract(const Duration(days: 30));

      expect(await repo.lockRemaining(), pinMaxLock);
    });

    test('PIN no formato antigo ainda abre e é migrado', () async {
      const salt = 'sal-antigo';
      final legacy = sha256.convert(utf8.encode('$salt:4321')).toString();
      SharedPreferences.setMockInitialValues({
        'vault_pin_salt': salt,
        'vault_pin_hash': legacy,
      });
      final repo = newRepo();

      expect((await repo.verifyPin('0000')).status, PinStatus.wrong);
      expect((await repo.verifyPin('4321')).isOk, isTrue);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('vault_pin_iterations'), 5);
      expect(prefs.getString('vault_pin_hash'), isNot(legacy));
      // Depois de migrado, o mesmo PIN continua abrindo e o errado não.
      expect((await repo.verifyPin('4321')).isOk, isTrue);
      expect((await repo.verifyPin('0000')).status, PinStatus.wrong);
    });

    test('trocar o PIN zera a espera', () async {
      final repo = newRepo();
      await repo.setPin('1234');
      for (var i = 0; i < 5; i++) {
        await repo.verifyPin('0000');
      }

      await repo.setPin('5678');

      expect(await repo.lockRemaining(), Duration.zero);
      expect((await repo.verifyPin('5678')).isOk, isTrue);
    });

    test('PIN maior (6 e 8 dígitos) funciona e o tamanho é lembrado', () async {
      final repo = newRepo();
      await repo.setPin('123456');
      expect(await repo.pinLength(), 6);
      expect((await repo.verifyPin('123456')).isOk, isTrue);
      expect((await repo.verifyPin('1234')).isOk, isFalse);

      await repo.setPin('12345678');
      expect(await repo.pinLength(), 8);
      expect((await repo.verifyPin('12345678')).isOk, isTrue);
    });

    test('sem tamanho guardado (PIN antigo), o padrão é 4', () async {
      expect(await newRepo().pinLength(), 4);
    });

    test('PIN curto, longo ou com letras é recusado', () async {
      final repo = newRepo();
      for (final bad in ['123', '123456789', '12a4', '', '12 34']) {
        await expectLater(repo.setPin(bad), throwsArgumentError, reason: bad);
      }
      expect(await repo.hasPin(), isFalse);
    });
  });
}
