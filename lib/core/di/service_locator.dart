import 'package:folio/features/onboarding/data/repositories/onboarding_repository_impl.dart';
import 'package:folio/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:folio/features/permission/data/repositories/permission_repository_impl.dart';
import 'package:folio/features/permission/domain/repositories/permission_repository.dart';
import 'package:folio/features/read_device/data/repositories/device_repository_impl.dart';
import 'package:folio/features/read_device/domain/repositories/device_repository.dart';
import 'package:folio/features/read_device/domain/usecases/scan_device.dart';
import 'package:get_it/get_it.dart';

final getIt = GetIt.instance;

/// Injeção de dependência: é aqui, e só aqui, que a camada data é ligada
/// às interfaces do domain.
void setupLocator() {
  getIt
    ..registerLazySingleton<OnboardingRepository>(OnboardingRepositoryImpl.new)
    ..registerLazySingleton<PermissionRepository>(PermissionRepositoryImpl.new)
    ..registerLazySingleton<DeviceRepository>(
      () => DeviceRepositoryImpl(getIt<PermissionRepository>()),
    )
    ..registerLazySingleton<ScanDevice>(
      () => ScanDevice(getIt<DeviceRepository>()),
    );
}
