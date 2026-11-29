import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trina_grid/trina_grid.dart';

void main() {
  late TrinaGridStateManager stateManager;

  Future<void> buildGrid(
    WidgetTester tester, {
    TextDirection? textDirection,
    TextDirection? titleTextDirection,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Material(
            child: TrinaGrid(
              columns: [
                TrinaColumn(
                  title: 'phone',
                  field: 'phone',
                  type: TrinaColumnType.text(),
                  textDirection: textDirection,
                  titleTextDirection: titleTextDirection,
                ),
              ],
              rows: [
                TrinaRow(cells: {'phone': TrinaCell(value: '+964 750')}),
              ],
              onLoaded: (event) => stateManager = event.stateManager,
            ),
          ),
        ),
      ),
    );
  }

  Text textOf(WidgetTester tester, String text) {
    return tester
        .widgetList<Text>(find.byType(Text))
        .firstWhere((e) => (e.data ?? e.textSpan?.toPlainText()) == text);
  }

  testWidgets(
    'Without a direction, the cell and the title should use the grid direction.',
    (tester) async {
      await buildGrid(tester);

      for (final text in [
        textOf(tester, '+964 750'),
        textOf(tester, 'phone'),
      ]) {
        expect(text.textDirection, isNull);
        expect(text.textAlign, TextAlign.right);
      }
    },
  );

  testWidgets(
    'With textDirection, the cell should be read that way and keep its side.',
    (tester) async {
      await buildGrid(tester, textDirection: TextDirection.ltr);

      final cell = textOf(tester, '+964 750');
      expect(cell.textDirection, TextDirection.ltr);
      expect(cell.textAlign, TextAlign.right);
      expect(textOf(tester, 'phone').textDirection, isNull);

      stateManager.setCurrentCell(stateManager.firstCell, 0);
      stateManager.setEditing(true);
      await tester.pump();

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.textDirection, TextDirection.ltr);
      expect(field.textAlign, TextAlign.right);
    },
  );

  testWidgets(
    'With titleTextDirection, the title should be read that way and keep its side.',
    (tester) async {
      await buildGrid(tester, titleTextDirection: TextDirection.ltr);

      final title = textOf(tester, 'phone');
      expect(title.textDirection, TextDirection.ltr);
      expect(title.textAlign, TextAlign.right);
      expect(textOf(tester, '+964 750').textDirection, isNull);
    },
  );
}
