import 'package:flutter/material.dart';
import 'package:folio/core/extensions/context_ext.dart';
import 'package:folio/core/navigation/fade_route.dart';
import 'package:folio/features/folders/presentation/screens/folders_screen.dart';
import 'package:folio/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:folio/features/splash/presentation/widgets/loading_dots.dart';
import 'package:provider/provider.dart';
import 'package:folio/features/welcome/presentation/screens/welcome_screen.dart';
import 'package:folio/features/splash/presentation/widgets/splash_logo.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _dotsExitOpacity;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _dotsExitOpacity = Tween<double>(
      begin: 1,
      end: 0,
    ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    final onboarding = context.read<OnboardingRepository>();
    final completed = await onboarding.isCompleted();
    await _c.forward();
    if (!mounted) return;
    // Quem já passou pela apresentação vai direto para as pastas.
    final Widget next = completed
        ? const FoldersScreen()
        : const WelcomeScreen();
    Navigator.of(context).pushReplacement(FadeRoute(next));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Align(
            alignment: Alignment.center,
            child: SplashLogo(onDone: _leave),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 56 + context.safeBottom,
            child: Center(
              child: FadeTransition(
                opacity: _dotsExitOpacity,
                child: const LoadingDots(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
