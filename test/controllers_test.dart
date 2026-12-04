import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:folio/features/permission/domain/repositories/permission_repository.dart';
import 'package:folio/features/permission/presentation/controllers/permission_access_controller.dart';
import 'package:folio/features/read_device/domain/entities/permission_denied_exception.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/read_device/domain/repositories/device_repository.dart';
import 'package:folio/features/read_device/domain/usecases/scan_device.dart';
import 'package:folio/features/read_device/presentation/controllers/read_device_controller.dart';

class _FakeDevice implements DeviceRepository {
  _FakeDevice(this.stream);
  final Stream<ScanState> stream;
  bool? forced;

  @override
  Stream<ScanState> scanDevice({bool force = false}) {
    forced = force;
    return stream;
  }
}

class _FakePermission implements PermissionRepository {
  bool granted = false;
  int requests = 0;

  @override
  Future<bool> isGranted() async => granted;

  @override
  Future<void> request() async {
    requests++;
    granted = true;
  }
}

ScanRow _row(String name, int count) =>
    ScanRow(name: name, path: '/$name', count: count, isDone: true);

void main() {
  group('ScanState / ScanRow', () {
    test('percent arredonda o progresso e folderCount conta as linhas', () {
      final s = ScanState(found: 3, progress: 0.456, rows: [_row('a', 1)]);
      expect(s.percent, 46);
      expect(s.folderCount, 1);
      expect(ScanState.preparing.isPreparing, isTrue);
    });

    test('copyWith troca contagem e capas e mantém o resto', () {
      final r = _row('a', 1).copyWith(count: 5, covers: ['x.jpg']);
      expect(r.count, 5);
      expect(r.covers, ['x.jpg']);
      expect(r.name, 'a');
      expect(r.isDone, isTrue);
    });
  });

  group('ScanDevice', () {
    test('repassa force ao repositório', () async {
      final repo = _FakeDevice(const Stream.empty());
      await ScanDevice(repo)(force: true).toList();
      expect(repo.forced, isTrue);
    });
  });

  group('ReadDeviceController', () {
    test('começa preparando, acompanha o progresso e termina', () async {
      final ctrl = StreamController<ScanState>();
      final c = ReadDeviceController(ScanDevice(_FakeDevice(ctrl.stream)));
      addTearDown(c.dispose);
      var notified = 0;
      c.addListener(() => notified++);

      expect(c.state.isPreparing, isTrue);
      expect(c.isDone, isFalse);

      ctrl.add(ScanState(found: 2, progress: 0.5, rows: [_row('a', 2)]));
      await pumpEventQueue();
      expect(c.state.found, 2);
      expect(c.isDone, isFalse);

      await ctrl.close();
      await pumpEventQueue();
      expect(c.isDone, isTrue);
      expect(c.hasFailed, isFalse);
      expect(notified, 2);
    });

    test('permissão negada vira isPermissionDenied', () async {
      final c = ReadDeviceController(
        ScanDevice(
          _FakeDevice(Stream.error(const PermissionDeniedException())),
        ),
      );
      addTearDown(c.dispose);
      await pumpEventQueue();
      expect(c.hasFailed, isTrue);
      expect(c.isPermissionDenied, isTrue);
    });

    test('outro erro falha sem ser de permissão', () async {
      final c = ReadDeviceController(
        ScanDevice(_FakeDevice(Stream.error(StateError('x')))),
      );
      addTearDown(c.dispose);
      await pumpEventQueue();
      expect(c.hasFailed, isTrue);
      expect(c.isPermissionDenied, isFalse);
      expect(c.isDone, isFalse);
    });
  });

  group('PermissionAccessController', () {
    test('lê o estado ao nascer e atualiza depois de pedir', () async {
      final repo = _FakePermission();
      final c = PermissionAccessController(repo);
      addTearDown(c.dispose);
      await pumpEventQueue();
      expect(c.granted.value, isFalse);

      await c.requestPermission();
      expect(repo.requests, 1);
      expect(c.granted.value, isTrue);
    });

    test('refresh reflete mudanças feitas fora do app', () async {
      final repo = _FakePermission()..granted = true;
      final c = PermissionAccessController(repo);
      addTearDown(c.dispose);
      await pumpEventQueue();
      expect(c.granted.value, isTrue);

      repo.granted = false;
      await c.refresh();
      expect(c.granted.value, isFalse);
    });
  });
}
