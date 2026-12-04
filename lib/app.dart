import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/core/theme/theme.dart';
import 'package:folio/features/settings/data/app_settings.dart';
import 'package:folio/features/splash/presentation/screens/splash_screen.dart';
import 'package:folio/shared/widgets/app_background.dart';

class FolioApp extends StatefulWidget {
  const FolioApp({super.key});

  @override
  State<FolioApp> createState() => _FolioAppState();
}

class _FolioAppState extends State<FolioApp> with WidgetsBindingObserver {
  final _settings = getIt<AppSettings>();
  late Brightness _brightness = _effectiveBrightness();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppColors.setDark(_brightness == Brightness.dark);
    _settings.themeMode.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    _settings.themeMode.removeListener(_onThemeChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => _onThemeChanged();

  Brightness _effectiveBrightness() => switch (_settings.themeMode.value) {
    ThemeMode.light => Brightness.light,
    ThemeMode.dark => Brightness.dark,
    ThemeMode.system =>
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
  };

  void _onThemeChanged() {
    final next = _effectiveBrightness();
    if (next == _brightness) return;
    // As cores vêm de [AppColors] (não do contexto): troca a paleta e força
    // todos os elementos a reconstruir, mantendo a pilha de telas.
    _brightness = next;
    AppColors.setDark(next == Brightness.dark);
    setState(() {});
    (context as Element).visitChildren(_markDirty);
  }

  void _markDirty(Element element) {
    element.markNeedsBuild();
    element.visitChildren(_markDirty);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = _brightness == Brightness.dark;
    final iconBrightness = isDark ? Brightness.light : Brightness.dark;
    return MaterialApp(
      title: 'Folio',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(_brightness),
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarContrastEnforced: true,
          statusBarIconBrightness: iconBrightness,
          systemNavigationBarIconBrightness: iconBrightness,
        ),
        child: AppBackground(child: child!),
      ),
      home: const SplashScreen(),
    );
  }
}
