import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:folio/features/folders/presentation/screens/folders_screen.dart';
import 'package:folio/features/read_device/domain/entities/permission_denied_exception.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/read_device/domain/usecases/scan_device.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/app_harness.dart';
import 'support/fakes.dart';

void main() {
  setUpAll(loadAppFonts);

  late FakeDevice device;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    device = FakeDevice(
      rows: const [
        ScanRow(name: 'Camera', path: '/c', count: 1200, isDone: true),
        ScanRow(name: 'Downloads', path: '/d', count: 1, isDone: true),
      ],
    );
    getIt
      ..registerSingleton<FavoritesRepository>(FakeFavorites())
      ..registerSingleton<ScanDevice>(ScanDevice(device));
  });

  tearDown(getIt.reset);

  Future<void> open(WidgetTester tester) async {
    usePhone(tester);
    await tester.pumpWidget(themedApp(const FoldersScreen()));
    await advance(tester);
  }

  testWidgets('mostra Favoritas e os álbuns com a contagem', (tester) async {
    await open(tester);

    expect(find.text('Favoritas'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('1 imagem'), findsOneWidget);
  });

  testWidgets('busca filtra os álbuns e avisa quando nada combina', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byTooltip('Buscar pasta'));
    await advance(tester);

    await tester.enterText(find.byType(TextField), 'down');
    await advance(tester);
    expect(find.text('Downloads'), findsOneWidget);
    expect(find.text('Camera'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await advance(tester);
    expect(find.text('Nenhuma pasta encontrada'), findsOneWidget);
  });

  testWidgets('sem permissão oferece permitir o acesso', (tester) async {
    device.failure = const PermissionDeniedException();
    await open(tester);

    expect(find.text('Permissão necessária'), findsOneWidget);
    expect(find.text('Permitir acesso'), findsOneWidget);
  });

  testWidgets('puxar para baixo força nova leitura', (tester) async {
    await open(tester);

    await tester.fling(find.text('Camera'), const Offset(0, 400), 1000);
    await advance(tester, 20);

    expect(device.forceCalls, [false, true]);
  });

  testWidgets('voltar ao app relê o aparelho', (tester) async {
    await open(tester);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await advance(tester);

    expect(device.forceCalls, [false, true]);
  });
}
