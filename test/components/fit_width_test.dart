import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:romeu_lanches_admin/components/layout/fit_width.dart';

void main() {
  Widget page(double width) => MaterialApp(
    home: Center(
      child: SizedBox(
        width: width,
        height: 600,
        child: FitWidth(
          minWidth: 900,
          child: SingleChildScrollView(
            child: Row(
              children: [
                const Expanded(
                  child: SizedBox(key: Key('conteudo'), height: 2000),
                ),
                Container(width: 264, height: 100, color: Colors.red),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets('janela larga: ocupa a largura toda, sem rolagem horizontal', (
    t,
  ) async {
    t.view.physicalSize = const Size(1600, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(page(1400));
    expect(t.getSize(find.byKey(const Key('conteudo'))).width, 1400 - 264);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      ),
      findsNothing,
    );
    expect(t.takeException(), isNull);
  });

  testWidgets('janela estreita: mantém a largura mínima e rola na horizontal', (
    t,
  ) async {
    await t.pumpWidget(page(600));
    expect(t.getSize(find.byKey(const Key('conteudo'))).width, 900 - 264);
    final horizontal = find.byWidgetPredicate(
      (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
    );
    expect(horizontal, findsOneWidget);
    expect(t.takeException(), isNull);

    await t.drag(horizontal, const Offset(-300, 0));
    await t.pump();
    expect(t.getTopLeft(find.byKey(const Key('conteudo'))).dx, lessThan(100));
  });
}
