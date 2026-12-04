import 'dart:async';

import 'package:flutter/material.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/extensions/context_ext.dart';
import 'package:folio/core/navigation/fade_route.dart';
import 'package:folio/features/folders/presentation/screens/folders_screen.dart';
import 'package:folio/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:folio/features/splash/presentation/widgets/loading_dots.dart';
import 'package:folio/features/splash/presentation/widgets/splash_logo.dart';
import 'package:folio/features/welcome/presentation/screens/welcome_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _exitController;
  late final Animation<double> _dotsOpacity;

  @override
  void initState() {
    super.initState();
    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _dotsOpacity = Tween<double>(
      begin: 1,
      end: 0,
    ).animate(CurvedAnimation(parent: _exitController, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _exitController.dispose();
    super.dispose();
  }

  Future<void> _openNextScreen() async {
    final onboardingCompleted = await getIt<OnboardingRepository>()
        .isCompleted();
    await _exitController.forward();
    if (!mounted) return;
    final Widget next = onboardingCompleted
        ? const FoldersScreen()
        : const WelcomeScreen();
    unawaited(Navigator.of(context).pushReplacement(FadeRoute(next)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Align(
            alignment: Alignment.center,
            child: SplashLogo(onDone: _openNextScreen),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 56 + context.safeBottom,
            child: Center(
              child: FadeTransition(
                opacity: _dotsOpacity,
                child: const LoadingDots(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
