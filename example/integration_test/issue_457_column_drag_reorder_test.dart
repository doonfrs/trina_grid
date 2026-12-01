// End to end tests for dragging a column header to reorder columns in place
// and for TrinaColumn.textDirection, both added in #457.
//
// The columns trade places while the pointer moves, before the drop, so these
// tests check the order and the rendered geometry in the middle of the drag,
// not only after it.
//
// Run with:
//   cd example
//   flutter test integration_test/issue_457_column_drag_reorder_test.dart -d windows
//
// ignore_for_file: implementation_imports

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trina_grid/src/ui/ui.dart';
import 'package:trina_grid/trina_grid.dart';

import 'e2e_harness.dart';

void main() {
  ensureE2EBinding();

  late TrinaGridStateManager stateManager;
  late List<TrinaGridOnColumnsMovedEvent> movedEvents;

  Widget buildGrid({
    TextDirection textDirection = TextDirection.ltr,
    TrinaColumnFrozen firstFrozen = TrinaColumnFrozen.none,
    TrinaColumnFrozen lastFrozen = TrinaColumnFrozen.none,
  }) {
    movedEvents = [];

    final fields = ['a', 'b', 'c', 'd', 'e'];

    final columns = [
      for (final (i, field) in fields.indexed)
        TrinaColumn(
          title: field.toUpperCase(),
          field: field,
          width: 160,
          type: TrinaColumnType.text(),
          frozen: i == 0
              ? firstFrozen
              : i == fields.length - 1
              ? lastFrozen
              : TrinaColumnFrozen.none,
        ),
    ];

    final rows = List.generate(30, (r) {
      return TrinaRow(
        cells: {
          for (final field in fields)
            field: TrinaCell(value: '${field.toUpperCase()}$r'),
        },
      );
    });

    return Directionality(
      textDirection: textDirection,
      child: TrinaGrid(
        columns: columns,
        rows: rows,
        onLoaded: (event) => stateManager = event.stateManager,
        onColumnsMoved: movedEvents.add,
      ),
    );
  }

  List<String> order() => stateManager.columns.map((c) => c.field).toList();

  TrinaColumnFrozen frozenOf(String field) {
    return stateManager.refColumns.firstWhere((c) => c.field == field).frozen;
  }

  Finder findTitle(String field) {
    return find.byWidgetPredicate(
      (w) => w is TrinaColumnTitle && w.column.field == field,
      description: 'title of "$field"',
    );
  }

  /// The fields of the rendered headers, from left to right on screen.
  List<String> renderedHeaderOrder(WidgetTester tester) {
    final lefts = <String, double>{
      for (final element in find.byType(TrinaBaseColumn).evaluate())
        (element.widget as TrinaBaseColumn).column.field:
            (element.renderObject! as RenderBox).localToGlobal(Offset.zero).dx,
    };

    return lefts.keys.toList()..sort((a, b) => lefts[a]!.compareTo(lefts[b]!));
  }

  /// The visual order of the columns, from left to right on screen.
  List<String> expectedScreenOrder() {
    final visual = stateManager.columnIndexesByShowFrozen
        .map((i) => stateManager.refColumns[i].field)
        .toList();

    return stateManager.isLTR ? visual : visual.reversed.toList();
  }

  /// Starts a mouse drag on the title of [field].
  Future<TestGesture> startDrag(WidgetTester tester, String field) async {
    final gesture = await tester.startGesture(
      tester.getCenter(findTitle(field)),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump(const Duration(milliseconds: 16));

    return gesture;
  }

  /// Moves the pointer by [delta] in small steps, one frame each, the way a
  /// mouse moves.
  Future<void> moveInSteps(
    WidgetTester tester,
    TestGesture gesture,
    Offset delta, {
    double step = 8,
  }) async {
    final steps = (delta.distance / step).ceil();

    for (var i = 0; i < steps; i++) {
      await gesture.moveBy(delta / steps.toDouble());
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  /// Lets the glide finish while the pointer is still down.
  Future<void> waitForGlide(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> expectScreenMatchesOrder(
    WidgetTester tester,
    String step,
  ) async {
    final rendered = renderedHeaderOrder(tester);
    final expected = expectedScreenOrder();

    if (rendered.join() != expected.join()) {
      final screenshot = await takeScreenshot(tester, 'FAILED_$step');
      fail(
        'Headers are drawn as $rendered but the grid order is $expected '
        'after "$step".\nScreenshot: $screenshot',
      );
    }

    await expectColumnsAligned(tester, step);
  }

  testWidgets('columns trade places before the drop and stay aligned', (
    tester,
  ) async {
    await pumpGridApp(tester, buildGrid());
    await takeScreenshot(tester, '457_ltr_before');

    final gesture = await startDrag(tester, 'a');

    // Past the middle of B, then past the middle of C.
    await moveInSteps(tester, gesture, const Offset(330, 0));
    await waitForGlide(tester);

    expect(order(), ['b', 'c', 'a', 'd', 'e']);
    expect(stateManager.dragColumn?.field, 'a');
    await expectScreenMatchesOrder(tester, '457_ltr_mid_drag');
    await takeScreenshot(tester, '457_ltr_mid_drag');

    // Back to where it started, still without releasing.
    await moveInSteps(tester, gesture, const Offset(-330, 0));
    await waitForGlide(tester);

    expect(order(), ['a', 'b', 'c', 'd', 'e']);
    await expectScreenMatchesOrder(tester, '457_ltr_back');

    await moveInSteps(tester, gesture, const Offset(170, 0));
    await gesture.up();
    await settle(tester);
    await takeScreenshot(tester, '457_ltr_dropped');

    expect(order(), ['b', 'a', 'c', 'd', 'e']);
    expect(stateManager.dragColumn, isNull);
    expect(movedEvents, isNotEmpty);
    await expectScreenMatchesOrder(tester, '457_ltr_dropped');
  });

  testWidgets('the reorder goes on when the pointer leaves the header row', (
    tester,
  ) async {
    await pumpGridApp(tester, buildGrid());

    final gesture = await startDrag(tester, 'a');

    await moveInSteps(tester, gesture, const Offset(0, 200));
    await moveInSteps(tester, gesture, const Offset(330, 0));
    await waitForGlide(tester);
    await takeScreenshot(tester, '457_below_header_mid_drag');

    expect(order(), ['b', 'c', 'a', 'd', 'e']);
    await expectScreenMatchesOrder(tester, '457_below_header_mid_drag');

    await gesture.up();
    await settle(tester);

    expect(order(), ['b', 'c', 'a', 'd', 'e']);
    expect(stateManager.dragColumn, isNull);
  });

  testWidgets('columns trade places the right way in a right to left grid', (
    tester,
  ) async {
    await pumpGridApp(tester, buildGrid(textDirection: TextDirection.rtl));
    await takeScreenshot(tester, '457_rtl_before');

    final gesture = await startDrag(tester, 'a');

    // In RTL, A is the rightmost column; moving left passes B and C.
    await moveInSteps(tester, gesture, const Offset(-330, 0));
    await waitForGlide(tester);
    await takeScreenshot(tester, '457_rtl_mid_drag');

    expect(order(), ['b', 'c', 'a', 'd', 'e']);
    await expectScreenMatchesOrder(tester, '457_rtl_mid_drag');

    await gesture.up();
    await settle(tester);

    expect(order(), ['b', 'c', 'a', 'd', 'e']);
    expect(stateManager.dragColumn, isNull);
    await expectScreenMatchesOrder(tester, '457_rtl_dropped');
  });

  testWidgets('a column dragged onto a frozen column and back off it', (
    tester,
  ) async {
    await pumpGridApp(tester, buildGrid(firstFrozen: TrinaColumnFrozen.start));
    await takeScreenshot(tester, '457_frozen_before');

    final gesture = await startDrag(tester, 'b');

    // Over the frozen column A, past its middle.
    await moveInSteps(tester, gesture, const Offset(-120, 0));
    await waitForGlide(tester);
    await takeScreenshot(tester, '457_frozen_over_frozen');

    // Like a drop on a frozen column, B is frozen and placed before A. The
    // drag goes on although B's header moved to the frozen section.
    expect(order(), ['b', 'a', 'c', 'd', 'e']);
    expect(frozenOf('b'), TrinaColumnFrozen.start);
    expect(stateManager.dragColumn?.field, 'b');
    await expectScreenMatchesOrder(tester, '457_frozen_over_frozen');

    // Back into the body, past the middle of C.
    await moveInSteps(tester, gesture, const Offset(330, 0));
    await waitForGlide(tester);
    await takeScreenshot(tester, '457_frozen_back_in_body');

    // B leaves the frozen section again, past C.
    expect(order(), ['a', 'c', 'b', 'd', 'e']);
    expect(frozenOf('b'), TrinaColumnFrozen.none);
    expect(frozenOf('a'), TrinaColumnFrozen.start);
    await expectScreenMatchesOrder(tester, '457_frozen_back_in_body');

    await gesture.up();
    await settle(tester);
    await takeScreenshot(tester, '457_frozen_dropped');

    expect(order(), ['a', 'c', 'b', 'd', 'e']);
    expect(frozenOf('b'), TrinaColumnFrozen.none);
    expect(stateManager.dragColumn, isNull);
    await expectScreenMatchesOrder(tester, '457_frozen_dropped');
  });

  testWidgets('a column with textDirection keeps its side in an RTL grid', (
    tester,
  ) async {
    await pumpGridApp(
      tester,
      Directionality(
        textDirection: TextDirection.rtl,
        child: TrinaGrid(
          columns: [
            TrinaColumn(
              title: 'الاسم',
              field: 'name',
              width: 200,
              type: TrinaColumnType.text(),
            ),
            TrinaColumn(
              title: 'Phone (+)',
              field: 'phone',
              width: 200,
              type: TrinaColumnType.text(),
              textDirection: TextDirection.ltr,
              titleTextDirection: TextDirection.ltr,
            ),
          ],
          rows: [
            for (final (name, phone) in [
              ('أحمد', '+964 770 123 4567'),
              ('سارة', '+1 (555) 010-9999'),
            ])
              TrinaRow(
                cells: {
                  'name': TrinaCell(value: name),
                  'phone': TrinaCell(value: phone),
                },
              ),
          ],
          onLoaded: (event) => stateManager = event.stateManager,
        ),
      ),
    );
    await takeScreenshot(tester, '457_text_direction');

    final phone = find.text('+964 770 123 4567');
    final paragraph = tester.renderObject<RenderParagraph>(phone);

    expect(paragraph.textDirection, TextDirection.ltr);

    // Start alignment in an RTL grid: the text hugs the right edge of the
    // cell, even though it reads left to right.
    final cellRect = tester.getRect(
      find.ancestor(of: phone, matching: find.byType(TrinaBaseCell)),
    );
    final textRight = paragraph
        .localToGlobal(Offset(paragraph.size.width, 0))
        .dx;
    final lineWidth = paragraph.getMaxIntrinsicWidth(double.infinity);
    final textLeft = paragraph
        .localToGlobal(Offset(paragraph.size.width - lineWidth, 0))
        .dx;

    expect(cellRect.right - textRight, lessThan(cellRect.width / 4));
    expect(textLeft - cellRect.left, greaterThan(cellRect.width / 4));
  });
}
