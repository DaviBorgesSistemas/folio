import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/core/theme/app_colors.dart';
import 'package:folio/features/folder_images/presentation/widgets/selection_bar.dart';
import 'package:folio/features/viewer/presentation/widgets/viewer_action_bar.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(
    backgroundColor: Colors.black,
    body: Align(alignment: Alignment.bottomCenter, child: child),
  ),
);

void main() {
  for (final dark in [true, false]) {
    final mode = dark ? 'escuro' : 'claro';

    group('barras de ação ($mode)', () {
      setUp(() => AppColors.setDark(dark));
      tearDown(() => AppColors.setDark(true));

      testWidgets('viewer: alvos de toque e rótulos', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _host(
            ViewerActionBar(
              onShare: () {},
              onLock: () {},
              onDelete: () {},
              onEdit: () {},
              onMore: (_) {},
            ),
          ),
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        for (final label in [
          'Compartilhar',
          'Bloquear',
          'Excluir',
          'Editar',
          'Mais',
        ]) {
          expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
        }
        handle.dispose();
      });

      testWidgets('seleção: alvos, rótulos e estado desabilitado', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _host(
            SelectionBar(
              enabled: false,
              onShare: () {},
              onFavorite: () {},
              onDelete: () {},
              onMore: (_) {},
            ),
          ),
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        final share = tester.getSemantics(
          find.bySemanticsLabel('Compartilhar'),
        );
        expect(share.flagsCollection.isEnabled, isFalse);
        handle.dispose();
      });
    });
  }

  test('contraste do texto sobre o fundo atinge 4,5:1 nos dois temas', () {
    for (final dark in [true, false]) {
      AppColors.setDark(dark);
      for (final (name, fg, bg) in [
        ('texto', AppColors.text, AppColors.bg),
        ('texto apagado', AppColors.muted, AppColors.bg),
        ('perigo', AppColors.danger, AppColors.bg),
        ('texto no destaque', AppColors.onAccent, AppColors.accent),
      ]) {
        final ratio = _contrast(fg, bg);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason:
              '$name (${dark ? 'escuro' : 'claro'}): ${ratio.toStringAsFixed(2)}:1',
        );
      }
    }
    AppColors.setDark(true);
  });
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
