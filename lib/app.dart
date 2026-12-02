import 'package:flutter/material.dart';
import 'package:folio/core/theme/theme.dart';
import 'package:folio/features/read_device/data/repositories/device_repository_impl.dart';
import 'package:folio/features/read_device/domain/repositories/device_repository.dart';
import 'package:folio/features/read_device/domain/usecases/scan_device.dart';
import 'package:folio/features/onboarding/data/repositories/onboarding_repository_impl.dart';
import 'package:folio/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:folio/features/permission/data/repositories/permission_repository_impl.dart';
import 'package:folio/features/permission/domain/repositories/permission_repository.dart';
import 'package:folio/features/splash/presentation/screens/splash_screen.dart';
import 'package:folio/shared/widgets/app_background.dart';
import 'package:provider/provider.dart';

class FolioApp extends StatelessWidget {
  const FolioApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Injeção de dependência: é aqui, e só aqui, que a camada data é ligada
    // às interfaces do domain.
    return MultiProvider(
      providers: [
        Provider<OnboardingRepository>(
          create: (_) => OnboardingRepositoryImpl(),
        ),
        Provider<PermissionRepository>(
          create: (_) => PermissionRepositoryImpl(),
        ),
        ProxyProvider<PermissionRepository, DeviceRepository>(
          update: (_, permissions, _) => DeviceRepositoryImpl(permissions),
        ),
        ProxyProvider<DeviceRepository, ScanDevice>(
          update: (_, repository, _) => ScanDevice(repository),
        ),
      ],
      child: MaterialApp(
        title: 'Folio',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        builder: (context, child) =>
            AppBackground(child: child!), // fundo do vidro
        home: const SplashScreen(),
      ),
    );
  }
}
