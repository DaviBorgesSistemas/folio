import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/features/folders/domain/entities/library_listener.dart';
import 'package:folio/features/trash/presentation/screens/trash_screen.dart';

import 'support/app_harness.dart';
import 'support/fakes.dart';

void main() {
  setUpAll(loadAppFonts);

  late FakeTrash trash;
  late List<String> restored;

  Future<void> open(WidgetTester tester, List<String> originals) async {
    usePhone(tester);
    trash = FakeTrash([for (final p in originals) FakeTrash.entry(p)]);
    restored = [];
    await tester.pumpWidget(
      themedApp(
        TrashScreen(
          trash: trash,
          listener: LibraryListener(onRestored: restored.addAll),
        ),
      ),
    );
    await advance(tester);
  }

  Future<void> tapAndWait(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await advance(tester);
  }

  testWidgets('vazia: mostra o aviso e não oferece menu', (tester) async {
    await open(tester, []);

    expect(find.text('A lixeira está vazia'), findsOneWidget);
    expect(find.byIcon(Icons.more_vert), findsNothing);
  });

  Future<void> pull(WidgetTester tester, Finder finder) async {
    await tester.fling(finder, const Offset(0, 400), 1000);
    await advance(tester, 20);
  }

  testWidgets('puxar relê a lista, mesmo vazia', (tester) async {
    await open(tester, []);
    trash.entries.add(FakeTrash.entry('/a/1.jpg'));

    await pull(tester, find.text('A lixeira está vazia'));

    expect(find.text('1 imagem · apagadas após 30 dias'), findsOneWidget);
  });

  testWidgets('durante a seleção, puxar não relê', (tester) async {
    await open(tester, ['/a/1.jpg']);
    await tapAndWait(tester, find.byType(Image));
    trash.entries.add(FakeTrash.entry('/a/2.jpg'));

    await pull(tester, find.byType(GridView));

    expect(find.byType(Image), findsOneWidget);
    expect(find.text('1 selecionada'), findsOneWidget);
  });

  testWidgets('mostra a contagem e o prazo de retenção', (tester) async {
    await open(tester, ['/a/1.jpg', '/a/2.jpg']);

    expect(find.text('2 imagens · apagadas após 30 dias'), findsOneWidget);
  });

  testWidgets('selecionar e restaurar avisa a tela anterior', (tester) async {
    await open(tester, ['/a/1.jpg', '/a/2.jpg']);

    await tapAndWait(tester, find.byType(Image).first);
    expect(find.text('1 selecionada'), findsOneWidget);
    await tapAndWait(tester, find.text('Restaurar'));

    expect(restored, ['/a/1.jpg']);
    expect(trash.entries.single.originalPath, '/a/2.jpg');
    expect(find.text('Imagem restaurada'), findsOneWidget);
  });

  testWidgets('excluir para sempre pede confirmação; cancelar mantém', (
    tester,
  ) async {
    await open(tester, ['/a/1.jpg']);

    await tapAndWait(tester, find.byType(Image));
    await tapAndWait(tester, find.text('Excluir'));
    expect(find.text('Excluir permanentemente?'), findsOneWidget);
    await tapAndWait(tester, find.text('Cancelar'));

    expect(trash.entries, hasLength(1));
  });

  testWidgets('selecionar tudo e excluir esvazia a lista', (tester) async {
    await open(tester, ['/a/1.jpg', '/a/2.jpg']);

    await tapAndWait(tester, find.byType(Image).first);
    await tapAndWait(tester, find.byIcon(Icons.select_all));
    await tapAndWait(tester, find.text('Excluir'));
    // O segundo "Excluir" é o do diálogo.
    await tapAndWait(tester, find.text('Excluir').last);

    expect(trash.entries, isEmpty);
    expect(find.text('A lixeira está vazia'), findsOneWidget);
  });

  testWidgets('falha ao restaurar avisa e mantém o item', (tester) async {
    await open(tester, ['/a/1.jpg']);
    trash.fails = true;

    await tapAndWait(tester, find.byType(Image));
    await tapAndWait(tester, find.text('Restaurar'));

    expect(find.text('Não foi possível restaurar'), findsOneWidget);
    expect(trash.entries, hasLength(1));
    expect(restored, isEmpty);
  });
}
