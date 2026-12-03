import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:folio/features/read_device/domain/entities/permission_denied_exception.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/read_device/domain/usecases/scan_device.dart';

class ReadDeviceController extends ChangeNotifier {
  ReadDeviceController(ScanDevice scanDevice) {
    _subscription = scanDevice().listen(
      _onProgress,
      onDone: _onDone,
      onError: _onError,
      cancelOnError: true,
    );
  }

  late final StreamSubscription<ScanState> _subscription;

  ScanState _state = ScanState.preparing;
  bool _isDone = false;
  Object? _failure;

  ScanState get state => _state;
  bool get isDone => _isDone;
  bool get hasFailed => _failure != null;
  bool get isPermissionDenied => _failure is PermissionDeniedException;

  void _onProgress(ScanState state) {
    _state = state;
    notifyListeners();
  }

  void _onDone() {
    _isDone = true;
    notifyListeners();
  }

  void _onError(Object error) {
    _failure = error;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
