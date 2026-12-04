import 'dart:async';

import 'package:folio/features/permission/domain/repositories/permission_repository.dart';
import 'package:folio/features/read_device/data/datasources/device_scanner.dart';
import 'package:folio/features/read_device/domain/entities/permission_denied_exception.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/read_device/domain/repositories/device_repository.dart';
import 'package:folio/features/settings/data/app_settings.dart';

class DeviceRepositoryImpl implements DeviceRepository {
  DeviceRepositoryImpl(this._permissions, this._settings);

  final PermissionRepository _permissions;
  final AppSettings _settings;

  StreamController<ScanState> _updates = StreamController.broadcast();
  ScanState? _latest;
  Object? _failure;
  bool _isStarted = false;
  bool _isDone = false;

  @override
  Stream<ScanState> scanDevice({bool force = false}) {
    if (_failure is PermissionDeniedException || (force && _isDone)) _reset();
    if (!_isStarted) _run();
    return _replay();
  }

  void _reset() {
    _updates = StreamController.broadcast();
    _latest = null;
    _failure = null;
    _isStarted = false;
    _isDone = false;
  }

  Future<void> _run() async {
    _isStarted = true;
    final updates = _updates;
    try {
      if (!await _permissions.isGranted()) {
        throw const PermissionDeniedException();
      }
      await for (final state in scanStorage(
        includeWhatsApp: _settings.showWhatsApp.value,
      )) {
        _latest = state;
        updates.add(state);
      }
    } catch (error) {
      _failure = error;
      updates.addError(error);
    }
    _isDone = true;
    await updates.close();
  }

  Stream<ScanState> _replay() {
    final updates = _updates;
    StreamSubscription<ScanState>? live;
    late final StreamController<ScanState> out;
    out = StreamController<ScanState>(
      onListen: () {
        final latest = _latest;
        final failure = _failure;
        if (latest != null) out.add(latest);
        if (failure != null) {
          out.addError(failure);
          out.close();
        } else if (_isDone) {
          out.close();
        } else {
          live = updates.stream.listen(
            out.add,
            onError: out.addError,
            onDone: out.close,
          );
        }
      },
      onCancel: () => live?.cancel(),
    );
    return out.stream;
  }
}
