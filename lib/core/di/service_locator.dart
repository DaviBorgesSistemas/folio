import 'package:folio/features/favorites/data/repositories/favorites_repository_impl.dart';
import 'package:folio/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:folio/features/onboarding/data/repositories/onboarding_repository_impl.dart';
import 'package:folio/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:folio/features/permission/data/repositories/permission_repository_impl.dart';
import 'package:folio/features/permission/domain/repositories/permission_repository.dart';
import 'package:folio/features/read_device/data/repositories/device_repository_impl.dart';
import 'package:folio/features/read_device/domain/repositories/device_repository.dart';
import 'package:folio/features/read_device/domain/usecases/scan_device.dart';
import 'package:folio/features/trash/data/repositories/trash_repository_impl.dart';
import 'package:folio/features/trash/domain/repositories/trash_repository.dart';
import 'package:folio/features/settings/data/app_settings.dart';
import 'package:folio/features/vault/data/vault_repository_impl.dart';
import 'package:folio/features/vault/domain/repositories/vault_repository.dart';
import 'package:get_it/get_it.dart';

final getIt = GetIt.instance;

Future<void> setupLocator() async {
  getIt
    ..registerSingleton<AppSettings>(await AppSettings.load())
    ..registerLazySingleton<OnboardingRepository>(OnboardingRepositoryImpl.new)
    ..registerLazySingleton<FavoritesRepository>(FavoritesRepositoryImpl.new)
    ..registerLazySingleton<TrashRepository>(TrashRepositoryImpl.new)
    ..registerLazySingleton<VaultRepository>(VaultRepositoryImpl.new)
    ..registerLazySingleton<PermissionRepository>(PermissionRepositoryImpl.new)
    ..registerLazySingleton<DeviceRepository>(
      () => DeviceRepositoryImpl(
        getIt<PermissionRepository>(),
        getIt<AppSettings>(),
      ),
    )
    ..registerLazySingleton<ScanDevice>(
      () => ScanDevice(getIt<DeviceRepository>()),
    );
}
