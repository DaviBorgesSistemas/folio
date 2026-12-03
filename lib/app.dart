import 'package:flutter/material.dart';
import 'package:folio/core/theme/theme.dart';
import 'package:folio/features/splash/presentation/screens/splash_screen.dart';
import 'package:folio/shared/widgets/app_background.dart';

class FolioApp extends StatelessWidget {
  const FolioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Folio',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (context, child) =>
          AppBackground(child: child!), // fundo do vidro
      home: const SplashScreen(),
    );
  }
}
