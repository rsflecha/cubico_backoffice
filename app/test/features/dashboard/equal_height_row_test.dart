import 'package:cubico_backoffice/features/dashboard/presentation/widgets/equal_height_row.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Os cartões lado a lado no Dashboard ficam com a altura do mais alto.

Future<void> _show(WidgetTester tester, Widget row) async {
  tester.view.physicalSize = const Size(900, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: ListView(children: [row]))));
}

void main() {
  testWidgets("o mais baixo estica até à altura do mais alto", (tester) async {
    await _show(
      tester,
      const EqualHeightRow(
        flexes: [1, 1],
        gap: 20,
        children: [
          Card(key: Key("a"), child: SizedBox(height: 50)),
          Card(key: Key("b"), child: SizedBox(height: 120)),
        ],
      ),
    );
    final a = tester.getSize(find.byKey(const Key("a")));
    final b = tester.getSize(find.byKey(const Key("b")));
    expect(a.height, b.height);
    expect(b.height, greaterThanOrEqualTo(120));
  });

  testWidgets("reparte a largura pelos flex, com o espaço entre eles", (tester) async {
    await _show(
      tester,
      const EqualHeightRow(
        flexes: [2, 1],
        gap: 30,
        children: [SizedBox(key: Key("a"), height: 10), SizedBox(key: Key("b"), height: 10)],
      ),
    );
    expect(tester.getSize(find.byKey(const Key("a"))).width, 580); // (900 − 30) × 2/3
    expect(tester.getSize(find.byKey(const Key("b"))).width, 290);
    expect(tester.getTopLeft(find.byKey(const Key("b"))).dx, 610);
  });

  testWidgets("aceita filhos com LayoutBuilder (o gráfico e o donut), sem medir por intrínsecos", (tester) async {
    await _show(
      tester,
      EqualHeightRow(
        flexes: const [1, 1],
        children: [
          LayoutBuilder(builder: (context, c) => SizedBox(height: c.maxWidth / 4)),
          const SizedBox(height: 40),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets("os toques chegam aos filhos", (tester) async {
    var tapped = false;
    await _show(
      tester,
      EqualHeightRow(
        flexes: const [1, 1],
        children: [
          const SizedBox(height: 40),
          TextButton(onPressed: () => tapped = true, child: const Text("Ver todas")),
        ],
      ),
    );
    await tester.tap(find.text("Ver todas"));
    expect(tapped, isTrue);
  });
}
