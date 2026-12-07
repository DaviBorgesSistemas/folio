import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/logging/app_log.dart';
import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:folio/features/folders/presentation/screens/folders_screen.dart';
import 'package:folio/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:folio/features/read_device/domain/entities/permission_denied_exception.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/read_device/domain/repositories/device_repository.dart';
import 'package:folio/features/read_device/domain/usecases/scan_device.dart';
import 'package:folio/features/splash/presentation/screens/splash_screen.dart';
import 'package:folio/features/welcome/presentation/screens/welcome_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeOnboarding implements OnboardingRepository {
  _FakeOnboarding(this.completed);

  final bool completed;

  @override
  Future<bool> isCompleted() async => completed;

  @override
  Future<void> complete() async {}
}

class _FakeDevice implements DeviceRepository {
  final scan = StreamController<ScanState>.broadcast();
  var calls = 0;

  @override
  Stream<ScanState> scanDevice({bool force = false}) {
    calls++;
    // A segunda chamada (tela de Pastas) recebe o resultado já pronto.
    return calls == 1 ? scan.stream : Stream.value(ScanState.preparing);
  }
}

class _FakeFavorites implements FavoritesRepository {
  @override
  Future<List<String>> list() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeDevice device;

  Future<void> open(WidgetTester tester, {required bool completed}) async {
    SharedPreferences.setMockInitialValues({});
    // A fonte de teste é bem larga: janela folgada para as boas-vindas.
    tester.view
      ..physicalSize = const Size(900, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    device = _FakeDevice();
    getIt
      ..registerSingleton<OnboardingRepository>(_FakeOnboarding(completed))
      ..registerSingleton<FavoritesRepository>(_FakeFavorites())
      ..registerSingleton<ScanDevice>(ScanDevice(device));
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
  }

  // Os pontos de carregamento animam sem fim: nada de pumpAndSettle.
  Future<void> advance(WidgetTester tester) async {
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  tearDown(getIt.reset);

  testWidgets('depois do primeiro uso, espera a leitura terminar', (
    tester,
  ) async {
    await open(tester, completed: true);
    await advance(tester);

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(FoldersScreen), findsNothing);

    unawaited(device.scan.close());
    await advance(tester);

    expect(find.byType(FoldersScreen), findsOneWidget);
  });

  testWidgets('falha na leitura não prende o usuário no splash', (
    tester,
  ) async {
    await open(tester, completed: true);
    device.scan.addError(StateError('x'));
    await advance(tester);

    expect(find.byType(FoldersScreen), findsOneWidget);
  });

  testWidgets('permissão revogada segue para Pastas sem registrar erro', (
    tester,
  ) async {
    await open(tester, completed: true);
    final logged = AppLog.recent.length;
    device.scan.addError(const PermissionDeniedException());
    await advance(tester);

    expect(find.byType(FoldersScreen), findsOneWidget);
    expect(AppLog.recent, hasLength(logged));
  });

  testWidgets('no primeiro uso, não lê nada e abre as boas-vindas', (
    tester,
  ) async {
    await open(tester, completed: false);
    await advance(tester);

    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(device.calls, 0);
  });
}
