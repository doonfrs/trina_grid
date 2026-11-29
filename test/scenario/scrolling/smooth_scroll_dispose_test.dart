import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trina_grid/trina_grid.dart';

import '../../helper/column_helper.dart';
import '../../helper/row_helper.dart';
import '../../helper/test_helper_util.dart';

/// Tests for https://github.com/doonfrs/trina_grid/issues/447
///
/// A mouse wheel scroll starts a periodic timer that moves the body toward
/// the target offset. The timer was not cancelled when the grid was disposed,
/// so it kept calling jumpTo on the disposed scroll position and threw on
/// every tick.
void main() {
  late TrinaGridStateManager stateManager;

  Future<void> buildGrid(WidgetTester tester) async {
    await TestHelperUtil.changeWidth(tester: tester, width: 500, height: 400);

    final columns = ColumnHelper.textColumn('column', count: 2, width: 200);
    final rows = RowHelper.count(500, columns);

    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: TrinaGrid(
            columns: columns,
            rows: rows,
            onLoaded: (event) => stateManager = event.stateManager,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  Future<void> wheelScroll(WidgetTester tester, double dy) async {
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    final firstCell = tester.getCenter(find.text('column0 value 0'));

    await tester.sendEventToBinding(pointer.hover(firstCell));
    await tester.sendEventToBinding(pointer.scroll(Offset(0, dy)));
  }

  testWidgets(
    'Disposing the grid while a wheel scroll is running stops the timer',
    (tester) async {
      await buildGrid(tester);

      await wheelScroll(tester, 3000);

      // A few ticks: the body is moving but has not reached the target.
      await tester.pump(const Duration(milliseconds: 50));

      final offset = stateManager.scroll.vertical!.offset;
      expect(offset, greaterThan(0));
      expect(offset, lessThan(2900));

      await tester.pumpWidget(const MaterialApp(home: SizedBox()));

      // Before the fix every tick threw, and the periodic timer was still
      // pending when the test ended.
      await tester.pump(const Duration(milliseconds: 500));

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('A wheel scroll still reaches its target', (tester) async {
    await buildGrid(tester);

    await wheelScroll(tester, 400);

    await tester.pump(const Duration(milliseconds: 500));

    expect(stateManager.scroll.vertical!.offset, 400);
  });
}
