import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';
import 'package:trina_grid/src/widgets/trina_popup.dart';
import 'package:trina_grid/trina_grid.dart';

import '../../helper/column_helper.dart';
import '../../helper/row_helper.dart';

/// Tests for https://github.com/doonfrs/trina_grid/issues/453
///
/// leak_tracker reported objects the grid created but never disposed: the
/// state manager's resizingChangeNotifier and the fade animations of the
/// scrollbars. The popup used by date and time cells also created a new
/// CurvedAnimation on every frame of its open and close animation.
void main() {
  // Leak tracking is off unless enabled before the tests are declared. Each
  // test file runs in its own isolate, so this only affects this file.
  LeakTesting.enable();

  final leakSettings = LeakTesting.settings.withTrackedAll().withIgnored(
    allNotGCed: true,
    // A static placeholder singleton in Flutter's framework.dart, created on
    // first use and never disposed by design. Not owned by the grid.
    notDisposed: {'_NullElement': null},
  );

  testWidgets(
    'Removing the grid leaves no undisposed objects behind',
    experimentalLeakTesting: leakSettings,
    (tester) async {
      final columns = ColumnHelper.textColumn('column', count: 3);
      final rows = RowHelper.count(20, columns);

      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: TrinaGrid(columns: columns, rows: rows),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'Opening and closing a popup leaves no undisposed objects behind',
    experimentalLeakTesting: leakSettings,
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Material(
            child: Center(
              child: TrinaPopup(
                content: Text('popup content'),
                child: Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('popup content'), findsOneWidget);

      // Close it with the barrier.
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.text('popup content'), findsNothing);
    },
  );
}
