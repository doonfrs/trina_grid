// End to end tests for #447: the smooth scroll timer must stop when the grid
// is removed.
//
// A mouse wheel scroll starts a periodic timer that moves the body toward the
// target offset. When the grid was removed from the tree while that timer was
// still running, the timer kept calling `jumpTo` on the disposed scroll
// position and threw on every tick, about 60 times per second, until the page
// was reloaded.
//
// Run with:
//   cd example
//   flutter test integration_test/issue_447_smooth_scroll_dispose_test.dart -d windows

// ignore_for_file: implementation_imports

import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trina_grid/src/ui/ui.dart';
import 'package:trina_grid/trina_grid.dart';

import 'e2e_harness.dart';

void main() {
  ensureE2EBinding();

  late TrinaGridStateManager stateManager;

  final show = ValueNotifier<bool>(true);

  Widget buildApp() {
    final columns = [
      TrinaColumn(title: 'A', field: 'a', type: TrinaColumnType.text()),
      TrinaColumn(title: 'B', field: 'b', type: TrinaColumnType.text()),
    ];

    final rows = List.generate(500, (i) {
      return TrinaRow(
        cells: {
          'a': TrinaCell(value: 'row $i'),
          'b': TrinaCell(value: 'b $i'),
        },
      );
    });

    return ValueListenableBuilder<bool>(
      valueListenable: show,
      builder: (context, visible, _) {
        if (!visible) {
          return const Center(child: Text('Grid removed'));
        }

        return TrinaGrid(
          columns: columns,
          rows: rows,
          onLoaded: (event) => stateManager = event.stateManager,
        );
      },
    );
  }

  testWidgets(
    'removing the grid while a wheel scroll is running throws no errors',
    (tester) async {
      show.value = true;
      await pumpGridApp(tester, buildApp());

      final pointer = TestPointer(1, PointerDeviceKind.mouse);

      // Over the first column: the vertical list is only as wide as the
      // columns, so the center of a wide body can miss it.
      final bodyRect = tester.getRect(find.byType(TrinaBodyRows));
      final overRows = Offset(bodyRect.left + 100, bodyRect.center.dy);

      await tester.sendEventToBinding(pointer.hover(overRows));
      await tester.pump();

      // The smooth scroll timer is created while this event is handled, so it
      // runs in this zone and its errors are collected here. Without the zone
      // they would fail the test on every tick, forever, and the run would
      // never finish.
      final timerErrors = <Object>[];
      runZonedGuarded(() {
        // A large delta keeps the timer running for a while.
        tester.binding.handlePointerEventForSource(
          pointer.scroll(const Offset(0, 3000)),
          source: TestBindingEventSource.test,
        );
      }, (error, stack) => timerErrors.add(error));

      // Let a few timer ticks run on real time, so the body is moving.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();

      // No screenshot before the removal: taking one lets real time pass, and
      // the timer would reach its target before the grid is removed.
      final offsetAtRemoval = stateManager.scroll.verticalOffset;

      // Remove the grid while the timer is still moving the body.
      show.value = false;
      await tester.pump();

      // Let the timer tick on real time, as it would in the app.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await tester.pump();

      await takeScreenshot(tester, '447_grid_removed');

      expect(
        offsetAtRemoval,
        allOf(greaterThan(0), lessThan(2900)),
        reason:
            'The wheel scroll should still be running when the grid is '
            'removed, otherwise the test does not cover the bug',
      );
      expect(find.byType(TrinaGrid), findsNothing);
      expect(
        timerErrors,
        isEmpty,
        reason:
            'The smooth scroll timer kept running after the grid was '
            'removed and threw ${timerErrors.length} times in 500ms. First '
            'error: ${timerErrors.isEmpty ? '' : timerErrors.first}',
      );
    },
  );
}
