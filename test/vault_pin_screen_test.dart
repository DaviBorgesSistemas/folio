import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/features/trash/domain/repositories/trash_repository.dart';
import 'package:folio/features/vault/domain/repositories/vault_repository.dart';
import 'package:folio/features/vault/presentation/screens/vault_pin_screen.dart';

class _FakeVault implements VaultRepository {
  _FakeVault({this.wait = Duration.zero});

  final String correct = '1234';
  Duration wait;
  String? savedPin;

  @override
  Future<bool> hasPin() async => true;
  @override
  Future<void> setPin(String pin) async => savedPin = pin;
  @override
  Future<int> pinLength() async => 4;
  @override
  Future<PinCheck> verifyPin(String pin) async => pin == correct
      ? const PinCheck(PinStatus.ok)
      : PinCheck(PinStatus.wrong, wait);
  @override
  Future<Duration> lockRemaining() async => wait;
  @override
  Future<List<TrashEntry>> lock(List<String> paths) async => [];
  @override
  Future<List<TrashEntry>> list() async => [];
  @override
  Future<void> unlock(List<TrashEntry> entries) async {}
}

/// Abre a tela por cima de uma rota inicial e devolve o resultado do `pop`.
Future<bool?> _open(
  WidgetTester tester,
  VaultPinMode mode,
  _FakeVault vault,
) async {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  bool? result;
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async =>
              result = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => VaultPinScreen(mode: mode, vault: vault),
                ),
              ),
          child: const Text('abrir'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return result;
}

Future<void> _type(WidgetTester tester, String digits) async {
  for (final d in digits.split('')) {
    await tester.tap(find.text(d));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('criar: PIN repetido igual salva e libera', (tester) async {
    final vault = _FakeVault();
    await _open(tester, VaultPinMode.create, vault);

    expect(find.textContaining('não pode ser recuperado'), findsOneWidget);
    await _type(tester, '2580');
    expect(find.text('Confirme o PIN'), findsOneWidget);
    await _type(tester, '2580');

    expect(vault.savedPin, '2580');
    expect(find.byType(VaultPinScreen), findsNothing);
  });

  testWidgets('criar: confirmação diferente recomeça e avisa', (tester) async {
    final vault = _FakeVault();
    await _open(tester, VaultPinMode.create, vault);

    await _type(tester, '2580');
    await _type(tester, '1111');

    expect(find.text('Os PINs não coincidem. Tente de novo.'), findsOneWidget);
    expect(vault.savedPin, isNull);
    expect(find.byType(VaultPinScreen), findsOneWidget);
  });

  testWidgets('desbloquear: PIN certo fecha a tela', (tester) async {
    await _open(tester, VaultPinMode.unlock, _FakeVault());
    await _type(tester, '1234');
    expect(find.byType(VaultPinScreen), findsNothing);
  });

  testWidgets('desbloquear: PIN errado mostra erro e limpa os pontos', (
    tester,
  ) async {
    await _open(tester, VaultPinMode.unlock, _FakeVault());
    await _type(tester, '9999');

    expect(find.text('PIN incorreto'), findsOneWidget);
    expect(find.byType(VaultPinScreen), findsOneWidget);
    expect(find.bySemanticsLabel('PIN: 0 de 4 dígitos'), findsOneWidget);
  });

  testWidgets('desbloquear: com espera ativa mostra a contagem e trava', (
    tester,
  ) async {
    final vault = _FakeVault(wait: const Duration(seconds: 30));
    await _open(tester, VaultPinMode.unlock, vault);
    await tester.pump();

    expect(find.textContaining('Tente de novo em 30 s'), findsOneWidget);
    await _type(tester, '1234');
    // Teclado travado: nada foi digitado, a tela segue aberta.
    expect(find.byType(VaultPinScreen), findsOneWidget);

    // Descarta o timer da contagem antes de encerrar o teste.
    await tester.pumpWidget(const SizedBox());
  });
}
