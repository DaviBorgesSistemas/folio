import 'package:flutter_test/flutter_test.dart';
import 'package:folio/features/permission/domain/repositories/permission_repository.dart';
import 'package:folio/features/read_device/data/repositories/device_repository_impl.dart';
import 'package:folio/features/read_device/domain/entities/permission_denied_exception.dart';
import 'package:folio/features/settings/data/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakePermissions implements PermissionRepository {
  var granted = true;
  var checks = 0;

  @override
  Future<bool> isGranted() async {
    checks++;
    return granted;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// Fora do Android a pasta raiz não existe: a varredura termina vazia, o que
// basta para conferir quando o repositório lê de novo e quando reaproveita.
// É disso que o splash depende.
void main() {
  late _FakePermissions permissions;
  late DeviceRepositoryImpl repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    permissions = _FakePermissions();
    repository = DeviceRepositoryImpl(permissions, await AppSettings.load());
  });

  test('depois de lido, devolve o resultado sem varrer de novo', () async {
    final first = await repository.scanDevice().toList();
    final second = await repository.scanDevice().toList();

    expect(permissions.checks, 1);
    expect(second.single.progress, first.last.progress);
  });

  test('chamadas simultâneas dividem a mesma varredura', () async {
    await Future.wait([
      repository.scanDevice().toList(),
      repository.scanDevice().toList(),
    ]);

    expect(permissions.checks, 1);
  });

  test('force varre de novo depois de terminada', () async {
    await repository.scanDevice().toList();
    await repository.scanDevice(force: true).toList();

    expect(permissions.checks, 2);
  });

  test('sem permissão falha, e a chamada seguinte tenta de novo', () async {
    permissions.granted = false;
    await expectLater(
      repository.scanDevice(),
      emitsError(isA<PermissionDeniedException>()),
    );

    permissions.granted = true;
    final states = await repository.scanDevice().toList();

    expect(states, isNotEmpty);
    expect(permissions.checks, 2);
  });
}
