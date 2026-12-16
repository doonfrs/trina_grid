import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trina_grid/trina_grid.dart';

void main() {
  late TrinaColumn column;
  late TrinaGridStateManager stateManager;

  Future<void> pumpGrid(WidgetTester tester) async {
    column = TrinaColumn(
      title: 'Score',
      field: 'score',
      type: TrinaColumnType.number(),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TrinaGrid(
            columns: [column],
            rows: [
              for (final score in [1, 2, 3])
                TrinaRow(cells: {'score': TrinaCell(value: score)}),
            ],
            onLoaded: (event) => stateManager = event.stateManager,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<dynamic> scores() => [
    for (final row in stateManager.refRows) row.cells['score']!.value,
  ];

  testWidgets('Sorting after editing a cell uses the new value', (
    tester,
  ) async {
    await pumpGrid(tester);

    await tester.tap(find.text('1'));
    await tester.pump();
    await tester.tap(find.text('1'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '10');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(scores(), [10, 2, 3]);

    await tester.tap(find.text('Score'));
    await tester.pumpAndSettle();
    expect(column.sort, TrinaColumnSort.ascending);
    expect(scores(), [2, 3, 10]);

    await tester.tap(find.text('Score'));
    await tester.pumpAndSettle();
    expect(column.sort, TrinaColumnSort.descending);
    expect(scores(), [10, 3, 2]);
  });

  testWidgets('Sorting after reverting a change uses the original value', (
    tester,
  ) async {
    await pumpGrid(tester);
    stateManager.setChangeTracking(true);

    stateManager.changeCellValue(stateManager.refRows[0].cells['score']!, 10);
    stateManager.sortAscending(column);
    expect(scores(), [2, 3, 10]);

    stateManager.revertChanges();
    stateManager.sortAscending(column);
    expect(scores(), [1, 2, 3]);
  });
}
