import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/core/theme/app_fonts.dart';
import 'package:folio/core/theme/theme.dart';

/// Carrega as fontes reais. Sem isso o teste usa uma fonte de blocos, bem mais
/// larga, que estoura layouts que cabem no aparelho.
Future<void> loadAppFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final text = FontLoader(AppFonts.family);
  for (final name in const [
    'Regular',
    'Medium',
    'SemiBold',
    'Bold',
    'ExtraBold',
  ]) {
    text.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$name.ttf'));
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await Future.wait([text.load(), icons.load()]);
}

/// Janela de celular em pé (360×800 lógicos).
void usePhone(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// App com o tema real. [home] ganha o fundo do tema, como no aparelho.
Widget themedApp(Widget home) => MaterialApp(
  theme: buildTheme(Brightness.dark),
  builder: (context, child) => ColoredBox(color: AppColors.bg, child: child),
  home: home,
);

/// Avança animações sem `pumpAndSettle`: o brilho das miniaturas e os pontos de
/// carregamento nunca param.
Future<void> advance(WidgetTester tester, [int frames = 10]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
