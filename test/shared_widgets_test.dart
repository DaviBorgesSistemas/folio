import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/core/di/service_locator.dart';
import 'package:folio/features/read_device/domain/entities/scan_models.dart';
import 'package:folio/features/read_device/presentation/widgets/scan_error_view.dart';
import 'package:folio/features/read_device/presentation/widgets/scan_progress.dart';
import 'package:folio/features/settings/data/app_settings.dart';
import 'package:folio/features/settings/presentation/screens/settings_screen.dart';
import 'package:folio/shared/widgets/delete_sheet.dart';
import 'package:folio/shared/widgets/folio_dialog.dart';
import 'package:folio/shared/widgets/primary_button.dart';
import 'package:folio/shared/widgets/select_circle.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _phone(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<void> _pump(WidgetTester tester, Widget child) async {
  await _phone(tester);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
}

/// Botão que abre [open] e guarda o resultado.
Widget _launcher<T>(
  Future<T> Function(BuildContext) open,
  void Function(T) on,
) => Builder(
  builder: (context) => TextButton(
    onPressed: () async => on(await open(context)),
    child: const Text('abrir'),
  ),
);

void main() {
  group('PrimaryButton', () {
    testWidgets('mostra o rótulo e dispara o toque', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        PrimaryButton(label: 'Continuar', onPressed: () => taps++),
      );
      expect(find.text('Continuar'), findsOneWidget);
      await tester.tap(find.byType(PrimaryButton));
      expect(taps, 1);
    });

    testWidgets('sem onPressed fica desabilitado', (tester) async {
      await _pump(tester, const PrimaryButton(label: 'X', onPressed: null));
      final btn = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(btn.onPressed, isNull);
    });

    testWidgets('com ícone mostra ícone e texto; transparente também', (
      tester,
    ) async {
      await _pump(
        tester,
        PrimaryButton.transparent(
          label: 'Voltar',
          icon: Icons.arrow_back,
          onPressed: () {},
        ),
      );
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      expect(find.text('Voltar'), findsOneWidget);
    });
  });

  group('SelectCircle', () {
    testWidgets('marcado mostra o check; desmarcado não', (tester) async {
      await _pump(tester, const SelectCircle(true));
      expect(find.byIcon(Icons.check), findsOneWidget);
      await _pump(tester, const SelectCircle(false));
      expect(find.byIcon(Icons.check), findsNothing);
    });
  });

  group('showFolioConfirm', () {
    Future<bool?> run(WidgetTester tester, String tap) async {
      bool? result;
      // A fonte de teste (Ahem) é larga: tela maior evita overflow falso.
      tester.view
        ..physicalSize = const Size(1800, 2400)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: _launcher<bool>(
              (c) => showFolioConfirm(
                c,
                title: 'Apagar?',
                message: 'Isso não volta.',
                confirmLabel: 'Apagar',
                danger: true,
              ),
              (v) => result = v,
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(find.text('Apagar?'), findsOneWidget);
      expect(find.text('Isso não volta.'), findsOneWidget);
      await tester.tap(find.text(tap));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('confirmar devolve true', (tester) async {
      expect(await run(tester, 'Apagar'), isTrue);
    });

    testWidgets('cancelar devolve false', (tester) async {
      expect(await run(tester, 'Cancelar'), isFalse);
    });
  });

  group('showDeleteSheet', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await getIt.reset();
      getIt.registerSingleton<AppSettings>(await AppSettings.load());
    });
    tearDown(() => getIt.reset());

    Future<DeleteChoice?> open(WidgetTester tester, String? tap) async {
      DeleteChoice? result;
      var closed = false;
      await _pump(
        tester,
        _launcher<DeleteChoice?>(showDeleteSheet, (v) {
          result = v;
          closed = true;
        }),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      if (tap != null) {
        await tester.tap(find.text(tap));
        await tester.pumpAndSettle();
        expect(closed, isTrue);
      }
      return result;
    }

    testWidgets('oferece lixeira e exclusão permanente', (tester) async {
      await open(tester, null);
      expect(find.text('Mover para a Lixeira'), findsOneWidget);
      expect(find.text('Excluir permanentemente'), findsOneWidget);
    });

    testWidgets('escolher a lixeira devolve trash', (tester) async {
      expect(await open(tester, 'Mover para a Lixeira'), DeleteChoice.trash);
    });

    testWidgets('escolher excluir devolve permanent', (tester) async {
      expect(
        await open(tester, 'Excluir permanentemente'),
        DeleteChoice.permanent,
      );
    });

    testWidgets('com a lixeira desligada só oferece excluir', (tester) async {
      getIt<AppSettings>().setMoveToTrash(false);
      await open(tester, null);
      expect(find.text('Mover para a Lixeira'), findsNothing);
      expect(find.text('Excluir permanentemente'), findsOneWidget);
    });
  });

  group('ScanErrorView', () {
    testWidgets('permissão negada: botão "Permitir acesso"', (tester) async {
      var opened = 0, back = 0;
      await _pump(
        tester,
        ScanErrorView(
          isPermissionDenied: true,
          onBack: () => back++,
          onOpenPermission: () => opened++,
        ),
      );
      expect(find.text('Permissão necessária'), findsOneWidget);
      await tester.tap(find.text('Permitir acesso'));
      expect((opened, back), (1, 0));
    });

    testWidgets('erro genérico: botão "Voltar"', (tester) async {
      var opened = 0, back = 0;
      await _pump(
        tester,
        ScanErrorView(
          isPermissionDenied: false,
          onBack: () => back++,
          onOpenPermission: () => opened++,
        ),
      );
      expect(find.text('Não foi possível ler seu celular'), findsOneWidget);
      await tester.tap(find.text('Voltar'));
      expect((opened, back), (0, 1));
    });
  });

  group('ScanProgress', () {
    testWidgets('preparando e com porcentagem', (tester) async {
      await _pump(tester, const ScanProgress(state: ScanState.preparing));
      expect(find.text('Procurando pastas…'), findsOneWidget);
      await _pump(tester, const ScanProgress(state: ScanState(progress: 0.42)));
      await tester.pumpAndSettle();
      expect(find.text('42% concluído'), findsOneWidget);
    });
  });

  group('SettingsScreen', () {
    late AppSettings settings;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await getIt.reset();
      settings = await AppSettings.load();
      getIt.registerSingleton<AppSettings>(settings);
    });
    tearDown(() => getIt.reset());

    testWidgets('mostra as opções e o tema atual', (tester) async {
      await _phone(tester);
      await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
      expect(find.text('Tema'), findsOneWidget);
      expect(find.text('Seguir sistema'), findsOneWidget);
      expect(find.text('Reproduzir vídeos automaticamente'), findsOneWidget);
      expect(find.text('Mover para a Lixeira'), findsOneWidget);
      expect(find.text('Enviar registro de erros'), findsOneWidget);
    });

    testWidgets('trocar o interruptor grava a preferência', (tester) async {
      await _phone(tester);
      await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
      expect(settings.autoplayVideos.value, isFalse);
      await tester.tap(find.text('Reproduzir vídeos automaticamente'));
      await tester.pumpAndSettle();
      expect(settings.autoplayVideos.value, isTrue);
    });

    testWidgets('escolher o tema escuro atualiza o valor', (tester) async {
      await _phone(tester);
      await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
      await tester.tap(find.text('Tema'));
      await tester.pumpAndSettle();
      expect(find.text('Escolha o tema do app'), findsOneWidget);
      await tester.tap(find.text('Escura'));
      await tester.pumpAndSettle();
      expect(settings.themeMode.value, ThemeMode.dark);
      expect(find.text('Escura'), findsOneWidget);
    });
  });
}
