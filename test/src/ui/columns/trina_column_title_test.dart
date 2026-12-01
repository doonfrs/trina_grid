import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trina_grid/trina_grid.dart';
import 'package:trina_grid/src/ui/ui.dart';

import '../../../helper/test_helper_util.dart';

void main() {
  late List<TrinaColumn> defaultColumns;
  late List<TrinaRow> defaultRows;
  late TrinaGridStateManager stateManager;
  const ValueKey<String> sortableGestureKey = ValueKey(
    'ColumnTitleSortableGesture',
  );

  final columnDragFeedbackFinder = find.byKey(
    const ValueKey<String>('ColumnTitleDragFeedback'),
  );

  Finder heldColumnMarkFinder() => find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).color ==
            stateManager.style.dragTargetColumnColor,
  );

  final columnTitleDraggableFinder = find.byType(
    TestHelperUtil.typeOf<Draggable<TrinaColumn>>(),
  );
  TrinaColumn buildColumn({
    double width = TrinaGridSettings.columnWidth,
    TrinaColumnSort sort = TrinaColumnSort.none,
    TrinaColumnFrozen frozen = TrinaColumnFrozen.none,
    bool enableSorting = true,
    bool enableColumnDrag = true,
    bool enableContextMenu = true,
    bool enableRowChecked = false,
    bool enableDropToResize = true,
    Widget Function(TrinaColumnTitleRendererContext)? titleRenderer,
    String? title,
  }) {
    return TrinaColumn(
      title: title ?? 'column title',
      field: 'column_field_name',
      titleRenderer: titleRenderer,
      type: TrinaColumnType.text(),
      width: width,
      frozen: frozen,
      sort: sort,
      enableSorting: enableSorting,
      enableColumnDrag: enableColumnDrag,
      enableContextMenu: enableContextMenu,
      enableDropToResize: enableDropToResize,
      enableRowChecked: enableRowChecked,
    );
  }

  TrinaRow buildRow(String columnTitle, {String? initialCellValue}) {
    return TrinaRow(
      cells: {columnTitle: TrinaCell(value: initialCellValue ?? 'value')},
    );
  }

  Future<void> buildGrid(
    WidgetTester tester, {
    List<TrinaColumn>? columns,
    List<TrinaRow>? rows,
    TrinaGridConfiguration? configuration,
  }) async {
    defaultColumns = columns ?? [buildColumn()];
    defaultRows = rows ?? [buildRow(defaultColumns.first.field)];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TrinaGrid(
            configuration: configuration ?? TrinaGridConfiguration(),
            columns: defaultColumns,
            rows: defaultRows,
            onLoaded: (event) {
              stateManager = event.stateManager;
            },
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  testWidgets('Column title should be displayed', (WidgetTester tester) async {
    await buildGrid(tester);
    expect(find.text('column title'), findsOneWidget);
  });

  testWidgets('ColumnIcon should be displayed', (WidgetTester tester) async {
    await buildGrid(tester);
    expect(find.byType(TrinaGridColumnIcon), findsOneWidget);
  });

  testWidgets('When enableSorting is true (default), '
      'tapping title should change sort state', (WidgetTester tester) async {
    await buildGrid(tester);

    expect(stateManager.columns.first.sort, TrinaColumnSort.none);

    await tester.tap(find.byKey(sortableGestureKey));
    await tester.pumpAndSettle();

    expect(stateManager.columns.first.sort, TrinaColumnSort.ascending);

    await tester.tap(find.byKey(sortableGestureKey));
    await tester.pumpAndSettle();

    expect(stateManager.columns.first.sort, TrinaColumnSort.descending);
  });

  testWidgets('When enableSorting is false, '
      'GestureDetector widget should not exist', (WidgetTester tester) async {
    final column = buildColumn(enableSorting: false);
    await buildGrid(tester, columns: [column]);
    expect(find.byKey(sortableGestureKey), findsNothing);
  });

  testWidgets(
    'When enableContextMenu is false and enableDropToResize is false, '
    'ColumnIcon should not be displayed',
    (WidgetTester tester) async {
      final column = buildColumn(
        enableContextMenu: false,
        enableDropToResize: false,
      );
      await buildGrid(tester, columns: [column]);
      expect(find.byType(TrinaGridColumnIcon), findsNothing);
    },
  );

  testWidgets('When enableContextMenu is true and enableDropToResize is true, '
      'ColumnIcon should be displayed', (WidgetTester tester) async {
    await buildGrid(tester);
    final found = find.byType(TrinaGridColumnIcon);
    final foundWidget = found.evaluate().first.widget as TrinaGridColumnIcon;
    expect(found, findsOneWidget);
    expect(foundWidget.icon, stateManager.style.columnContextIcon);
  });

  testWidgets('When enableContextMenu is true and enableDropToResize is false, '
      'ColumnIcon should be displayed', (WidgetTester tester) async {
    await buildGrid(tester);
    final found = find.byType(TrinaGridColumnIcon);
    final foundWidget = found.evaluate().first.widget as TrinaGridColumnIcon;
    expect(found, findsOneWidget);
    expect(foundWidget.icon, stateManager.style.columnContextIcon);
  });

  testWidgets('When enableContextMenu is false and enableDropToResize is true, '
      'ColumnIcon should be displayed', (WidgetTester tester) async {
    final column = buildColumn(enableContextMenu: false);
    await buildGrid(tester, columns: [column]);
    final found = find.byType(TrinaGridColumnIcon);
    final foundWidget = found.evaluate().first.widget as TrinaGridColumnIcon;
    expect(found, findsOneWidget);
    expect(foundWidget.icon, stateManager.style.columnResizeIcon);
  });
  group('Title size', () {
    testWidgets('column title height should equal stateManager.columnHeight', (
      tester,
    ) async {
      await buildGrid(tester);

      final title = find.byType(TrinaColumnTitle);
      expect(title, findsOneWidget);
      final size = tester.getSize(title);
      expect(size.height, stateManager.style.columnHeight);
    });
    testWidgets('column title width should equal column.width', (tester) async {
      final column = buildColumn(width: 100);
      await buildGrid(tester, columns: [column]);

      final title = find.byType(TrinaColumnTitle);
      expect(title, findsOneWidget);
      final size = tester.getSize(title);
      expect(size.width, column.width);
    });
    testWidgets('WHEN enableColumnDrag is false, '
        'column title height should equal to stateManager.columnHeight', (
      tester,
    ) async {
      final column = buildColumn(enableColumnDrag: false);
      await buildGrid(tester, columns: [column]);

      final title = find.ancestor(
        of: find.text(column.title),
        matching: find.byType(Container),
      );
      expect(title, findsOneWidget);
      final size = tester.getSize(title);
      expect(size.height, stateManager.style.columnHeight);
    });
  });

  group('enableColumnDrag', () {
    testWidgets('WHEN Column has enableColumnDrag false '
        'THEN Draggable should not be visible', (tester) async {
      final column = buildColumn(enableColumnDrag: false);
      await buildGrid(tester, columns: [column]);
      expect(columnTitleDraggableFinder, findsNothing);
    });

    testWidgets('WHEN Column has enableColumnDrag true '
        'THEN Draggable should be visible', (tester) async {
      await buildGrid(tester);
      expect(columnTitleDraggableFinder, findsOneWidget);
    });
  });
  group('enableRowChecked', () {
    final columnTitleCheckBox = find.descendant(
      of: find.byType(TrinaColumnTitle),
      matching: find.byType(Checkbox),
    );
    testWidgets(
      'When enableRowChecked is false, Checkbox widget should not be displayed',
      (tester) async {
        await buildGrid(tester);
        expect(columnTitleCheckBox, findsNothing);
      },
    );

    testWidgets(
      'When enableRowChecked is true, Checkbox widget should be displayed',
      (tester) async {
        final column = buildColumn(enableRowChecked: true);
        await buildGrid(tester, columns: [column]);
        expect(columnTitleCheckBox, findsOneWidget);
      },
    );

    testWidgets(
      'When enableRowChecked is true, tapping checkbox should toggle all rows',
      (tester) async {
        final column = buildColumn(enableRowChecked: true);
        await buildGrid(tester, columns: [column]);

        expect(stateManager.tristateCheckedRow, false);

        await tester.tap(columnTitleCheckBox);
        await tester.pumpAndSettle();

        expect(stateManager.tristateCheckedRow, true);

        await tester.tap(columnTitleCheckBox);
        await tester.pumpAndSettle();

        expect(stateManager.tristateCheckedRow, false);
      },
    );
  });

  group('Non-frozen column', () {
    Future<void> tapColumnMenu(WidgetTester tester) async {
      await buildGrid(tester);
      final columnIcon = find.byType(TrinaGridColumnIcon);
      final gesture = await tester.startGesture(tester.getCenter(columnIcon));
      await gesture.up();
      await tester.pumpAndSettle();
    }

    testWidgets('Default menu should be displayed', (tester) async {
      await tapColumnMenu(tester);
      expect(find.text('Freeze to start'), findsOneWidget);
      expect(find.text('Freeze to end'), findsOneWidget);
      expect(find.text('Auto fit'), findsOneWidget);
    });

    testWidgets('Tapping Freeze to start should freeze column', (tester) async {
      await buildGrid(tester);
      final columnIcon = find.byType(TrinaGridColumnIcon);
      await tester.tap(columnIcon);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Freeze to start'));
      await tester.pumpAndSettle();

      expect(stateManager.columns.first.frozen, TrinaColumnFrozen.start);
    });

    testWidgets('Tapping Freeze to end should freeze column', (tester) async {
      await buildGrid(tester);
      final columnIcon = find.byType(TrinaGridColumnIcon);
      await tester.tap(columnIcon);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Freeze to end'));
      await tester.pumpAndSettle();

      expect(stateManager.columns.first.frozen, TrinaColumnFrozen.end);
    });

    testWidgets('Tapping Auto fit should resize column', (tester) async {
      final column = buildColumn(width: 50);
      final row = buildRow(column.field, initialCellValue: 'long cell value');
      await buildGrid(tester, columns: [column], rows: [row]);

      expect(stateManager.columns.first.width, 50);

      final columnIcon = find.byType(TrinaGridColumnIcon);
      await tester.tap(columnIcon);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Auto fit'));
      await tester.pumpAndSettle();

      expect(stateManager.columns.first.width, greaterThan(50.0));
    });
  });

  group('Frozen column at the start', () {
    Future<void> tapColumnMenu(WidgetTester tester) async {
      final column = buildColumn(frozen: TrinaColumnFrozen.start);
      await buildGrid(tester, columns: [column]);
      final columnIcon = find.byType(TrinaGridColumnIcon);
      final gesture = await tester.startGesture(tester.getCenter(columnIcon));
      await gesture.up();
      await tester.pumpAndSettle();
    }

    testWidgets('Frozen column menu should be displayed', (tester) async {
      await tapColumnMenu(tester);
      expect(find.text('Unfreeze'), findsOneWidget);
      expect(find.text('Freeze to start'), findsNothing);
      expect(find.text('Freeze to end'), findsNothing);
      expect(find.text('Auto fit'), findsOneWidget);
    });

    testWidgets('Tapping Unfreeze should unfreeze column', (tester) async {
      final column = buildColumn(frozen: TrinaColumnFrozen.start);
      await buildGrid(tester, columns: [column]);

      expect(stateManager.columns.first.frozen, TrinaColumnFrozen.start);

      final columnIcon = find.byType(TrinaGridColumnIcon);
      await tester.tap(columnIcon);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Unfreeze'));
      await tester.pumpAndSettle();

      expect(stateManager.columns.first.frozen, TrinaColumnFrozen.none);
    });
  });
  group('Frozen column at the end', () {
    Future<void> tapColumnMenu(WidgetTester tester) async {
      final column = buildColumn(frozen: TrinaColumnFrozen.end);
      await buildGrid(tester, columns: [column]);
      final columnIcon = find.byType(TrinaGridColumnIcon);
      final gesture = await tester.startGesture(tester.getCenter(columnIcon));
      await gesture.up();
      await tester.pumpAndSettle();
    }

    testWidgets('Frozen column menu should be displayed', (tester) async {
      await tapColumnMenu(tester);
      expect(find.text('Unfreeze'), findsOneWidget);
      expect(find.text('Freeze to start'), findsNothing);
      expect(find.text('Freeze to end'), findsNothing);
      expect(find.text('Auto fit'), findsOneWidget);
    });

    testWidgets('Tapping Unfreeze should unfreeze column', (tester) async {
      final column = buildColumn(frozen: TrinaColumnFrozen.end);
      await buildGrid(tester, columns: [column]);

      expect(stateManager.columns.first.frozen, TrinaColumnFrozen.end);

      final columnIcon = find.byType(TrinaGridColumnIcon);
      await tester.tap(columnIcon);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Unfreeze'));
      await tester.pumpAndSettle();

      expect(stateManager.columns.first.frozen, TrinaColumnFrozen.none);
    });
  });

  group('Drag a column', () {
    late List<TrinaColumn> columns;
    late List<TrinaRow> rows;
    setUp(() {
      columns = [
        TrinaColumn(title: 'col1', field: 'col1', type: TrinaColumnType.text()),
        TrinaColumn(title: 'col2', field: 'col2', type: TrinaColumnType.text()),
      ];
      rows = [
        TrinaRow(
          cells: {
            'col1': TrinaCell(value: 'v1'),
            'col2': TrinaCell(value: 'v2'),
          },
        ),
      ];
    });
    testWidgets(
      'When dragging and dropping to another column, columns should be moved.',
      (tester) async {
        await buildGrid(tester, columns: columns, rows: rows);

        expect(stateManager.columns.map((e) => e.field).toList(), [
          'col1',
          'col2',
        ]);

        await tester.drag(find.text('col1'), const Offset(250, 0));

        await tester.pumpAndSettle();

        expect(stateManager.columns.map((e) => e.field).toList(), [
          'col2',
          'col1',
        ]);
      },
    );
    testWidgets(
      'When dragging over another column, columns should be moved before the drop.',
      (tester) async {
        await buildGrid(tester, columns: columns, rows: rows);

        final gesture = await tester.startGesture(
          tester.getCenter(find.text('col1')),
        );
        await gesture.moveBy(const Offset(125, 0));
        await gesture.moveBy(const Offset(125, 0));
        await tester.pump();

        expect(stateManager.columns.map((e) => e.field).toList(), [
          'col2',
          'col1',
        ]);

        await gesture.up();
        await tester.pumpAndSettle();
      },
    );
    testWidgets(
      'When a narrow column is dragged over a wider one, '
      'columns should be moved only once the pointer passes the middle of the wider one.',
      (tester) async {
        columns[0].width = 100;
        columns[1].width = 300;
        await buildGrid(tester, columns: columns, rows: rows);

        List<String> fields() =>
            stateManager.columns.map((e) => e.field).toList();

        final gesture = await tester.startGesture(const Offset(50, 20));
        await gesture.moveTo(const Offset(150, 20));
        await gesture.moveTo(const Offset(240, 20));
        await tester.pump();

        expect(fields(), ['col1', 'col2']);

        await gesture.moveTo(const Offset(260, 20));
        await tester.pump();

        expect(fields(), ['col2', 'col1']);

        await gesture.moveTo(const Offset(250, 20));
        await gesture.moveTo(const Offset(240, 20));
        await tester.pump();

        expect(fields(), ['col2', 'col1']);

        await gesture.up();
        await tester.pumpAndSettle();
      },
    );
    testWidgets(
      'When columns are moved, they should glide to their new place and then rest.',
      (tester) async {
        await buildGrid(tester, columns: columns, rows: rows);

        stateManager.moveColumn(column: columns[0], targetColumn: columns[1]);
        await tester.pump();

        expect(tester.hasRunningAnimations, isTrue);

        // The glide is timed from its first frame.
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(milliseconds: 300));

        expect(tester.hasRunningAnimations, isFalse);
      },
    );
    testWidgets('When a column is resized, columns should not glide.', (
      tester,
    ) async {
      await buildGrid(tester, columns: columns, rows: rows);

      stateManager.resizeColumn(stateManager.columns.first, 40);
      await tester.pump();

      expect(tester.hasRunningAnimations, isFalse);
    });
    testWidgets(
      'When dragging a column, nothing should be lifted above the grid.',
      (tester) async {
        await buildGrid(tester, columns: columns, rows: rows);

        final gesture = await tester.startGesture(
          tester.getCenter(find.text('col1')),
        );
        await gesture.moveBy(const Offset(30, 0));
        await gesture.moveBy(const Offset(30, 0));
        await tester.pump();

        expect(tester.getSize(columnDragFeedbackFinder), Size.zero);
        expect(find.text('col1'), findsOneWidget);
        expect(heldColumnMarkFinder(), findsOneWidget);

        await gesture.up();
        await tester.pumpAndSettle();
      },
    );
    testWidgets(
      'When the pointer is over another column or its context menu icon '
      'during a drag, the dragged column should stay marked.',
      (tester) async {
        await buildGrid(tester, columns: columns, rows: rows);

        final gesture = await tester.startGesture(
          tester.getCenter(find.text('col1')),
        );
        await gesture.moveBy(const Offset(30, 0));
        await gesture.moveTo(
          tester.getCenter(find.byType(TrinaGridColumnIcon).first),
        );
        await tester.pump();

        expect(heldColumnMarkFinder(), findsOneWidget);
        expect(stateManager.dragColumn?.field, 'col1');

        await gesture.moveTo(tester.getTopLeft(find.text('col2')));
        await tester.pump();

        expect(heldColumnMarkFinder(), findsOneWidget);

        await gesture.up();
        await tester.pumpAndSettle();

        expect(heldColumnMarkFinder(), findsNothing);
        expect(stateManager.dragColumn, isNull);
      },
    );
    testWidgets(
      'When a column is dragged across columns of different widths and back, '
      'it should never step against the pointer.',
      (tester) async {
        final columns = [
          for (final MapEntry(key: field, value: width) in {
            'a': 100.0,
            'b': 300.0,
            'c': 80.0,
            'd': 200.0,
          }.entries)
            TrinaColumn(
              title: field,
              field: field,
              width: width,
              type: TrinaColumnType.text(),
            ),
        ];
        await buildGrid(tester, columns: columns, rows: []);
        // The grid reorders the list it was given, so keep the column itself.
        final dragged = columns[0];
        int index() => stateManager.columns.indexOf(dragged);

        final gesture = await tester.startGesture(
          tester.getCenter(find.text('a')),
        );

        for (final direction in [1, -1]) {
          for (var step = 0; step < 100; step += 1) {
            final before = index();

            await gesture.moveBy(Offset(7.0 * direction, 0));
            await tester.pump(const Duration(milliseconds: 16));

            expect((index() - before) * direction, greaterThanOrEqualTo(0));
          }

          expect(index(), direction == 1 ? columns.length - 1 : 0);
        }

        await gesture.up();
        await tester.pumpAndSettle();
      },
    );
    testWidgets(
      'When the pointer leaves the header row during a drag, columns should still be moved.',
      (tester) async {
        await buildGrid(tester, columns: columns, rows: rows);

        final gesture = await tester.startGesture(
          tester.getCenter(find.text('col1')),
        );
        await gesture.moveBy(const Offset(125, 100));
        await gesture.moveBy(const Offset(125, 100));
        await tester.pump();

        expect(stateManager.columns.map((e) => e.field).toList(), [
          'col2',
          'col1',
        ]);

        await gesture.up();
        await tester.pumpAndSettle();
      },
    );
    testWidgets(
      'When a column is dragged onto a frozen column and back off it, '
      'it should be frozen and unfrozen during the drag.',
      (tester) async {
        final columns = [
          for (final field in ['a', 'b', 'c', 'd'])
            TrinaColumn(
              title: field,
              field: field,
              width: 150,
              type: TrinaColumnType.text(),
              frozen: field == 'a'
                  ? TrinaColumnFrozen.start
                  : TrinaColumnFrozen.none,
            ),
        ];
        await buildGrid(tester, columns: columns, rows: []);

        List<String> fields() =>
            stateManager.columns.map((e) => e.field).toList();
        TrinaColumnFrozen frozenOf(String field) =>
            stateManager.refColumns.firstWhere((c) => c.field == field).frozen;

        Future<void> moveInSteps(TestGesture gesture, double dx) async {
          for (var moved = 0.0; moved < dx.abs(); moved += 7) {
            await gesture.moveBy(Offset(7.0 * dx.sign, 0));
            await tester.pump(const Duration(milliseconds: 16));
          }
        }

        final gesture = await tester.startGesture(
          tester.getCenter(find.text('b')),
        );

        await moveInSteps(gesture, -120);

        expect(fields(), ['b', 'a', 'c', 'd']);
        expect(frozenOf('b'), TrinaColumnFrozen.start);
        expect(stateManager.dragColumn?.field, 'b');

        await moveInSteps(gesture, 330);

        expect(fields(), ['a', 'c', 'b', 'd']);
        expect(frozenOf('b'), TrinaColumnFrozen.none);
        expect(frozenOf('a'), TrinaColumnFrozen.start);

        await gesture.up();
        await tester.pumpAndSettle();

        expect(fields(), ['a', 'c', 'b', 'd']);
        expect(stateManager.dragColumn, isNull);
      },
    );
    testWidgets(
      'When dragging and dropping to the same column, moveColumn should not be called.',
      (tester) async {
        await buildGrid(tester, columns: columns, rows: rows);

        await tester.drag(find.text('col1'), const Offset(50, 0));

        await tester.pumpAndSettle();
        // assert columns order didn't change
        expect(stateManager.columns.map((e) => e.field).toList(), [
          'col1',
          'col2',
        ]);
      },
    );
  });

  group('Drag a button to resize', () {
    testWidgets('dragging right should increase column width', (tester) async {
      final column = buildColumn(width: 100);

      await buildGrid(tester, columns: [column]);

      expect(stateManager.columns.first.width, 100);

      final columnIcon = find.byType(TrinaGridColumnIcon);
      await tester.drag(columnIcon, const Offset(50.0, 0.0));
      await tester.pumpAndSettle();

      expect(stateManager.columns.first.width, greaterThan(100.0));
    });

    testWidgets('dragging left should decrease column width', (tester) async {
      final column = buildColumn(width: 100);
      await buildGrid(tester, columns: [column]);

      expect(stateManager.columns.first.width, 100);

      final columnIcon = find.byType(TrinaGridColumnIcon);
      await tester.drag(columnIcon, const Offset(-50.0, 0.0));
      await tester.pumpAndSettle();

      expect(stateManager.columns.first.width, lessThan(100.0));
    });
  });

  group('configuration', () {
    testWidgets('If enableColumnBorder is true, border should be set', (
      tester,
    ) async {
      await buildGrid(
        tester,
        configuration: const TrinaGridConfiguration(
          style: TrinaGridStyleConfig(
            enableColumnBorderVertical: true,
            borderColor: Colors.deepOrange,
          ),
        ),
      );

      final target = find.descendant(
        of: find.byKey(sortableGestureKey),
        matching: find.byType(DecoratedBox),
      );

      final container = target.evaluate().single.widget as DecoratedBox;
      final BoxDecoration decoration = container.decoration as BoxDecoration;
      final BorderDirectional border = decoration.border as BorderDirectional;

      expect(border.end.width, 1.0);
      expect(border.end.color, Colors.deepOrange);
    });
    testWidgets('If enableColumnBorder is false, border should not be set', (
      tester,
    ) async {
      await buildGrid(
        tester,
        configuration: const TrinaGridConfiguration(
          style: TrinaGridStyleConfig(
            enableColumnBorderVertical: false,
            borderColor: Colors.deepOrange,
          ),
        ),
      );

      expect(
        stateManager.configuration.style.enableColumnBorderVertical,
        false,
      );

      final target = find.descendant(
        of: find.byKey(sortableGestureKey),
        matching: find.byType(DecoratedBox),
      );

      final container = target.evaluate().single.widget as DecoratedBox;

      final BoxDecoration decoration = container.decoration as BoxDecoration;

      final BorderDirectional border = decoration.border as BorderDirectional;

      expect(border.end, BorderSide.none);
    });

    testWidgets('If columnAscendingIcon is set, the set icon should appear', (
      tester,
    ) async {
      final column = buildColumn(sort: TrinaColumnSort.ascending);

      await buildGrid(
        tester,
        columns: [column],
        configuration: const TrinaGridConfiguration(
          style: TrinaGridStyleConfig(
            columnAscendingIcon: Icon(Icons.arrow_upward, color: Colors.cyan),
          ),
        ),
      );

      final target = find.descendant(
        of: find.byType(TrinaColumnTitle),
        matching: find.byType(Icon),
      );

      final icon = target.evaluate().first.widget as Icon;

      expect(icon.icon, Icons.arrow_upward);
      expect(icon.color, Colors.cyan);
    });

    testWidgets('columnAscendingIcon should accept any Widget, not just Icon', (
      tester,
    ) async {
      final column = buildColumn(sort: TrinaColumnSort.ascending);

      await buildGrid(
        tester,
        columns: [column],
        configuration: const TrinaGridConfiguration(
          style: TrinaGridStyleConfig(
            columnAscendingIcon: Text(
              '↑',
              style: TextStyle(color: Colors.blue),
            ),
          ),
        ),
      );

      final target = find.descendant(
        of: find.byType(TrinaColumnTitle),
        matching: find.text('↑'),
      );

      expect(target, findsOneWidget);
    });

    testWidgets(
      'columnDescendingIcon should accept any Widget, not just Icon',
      (tester) async {
        final column = buildColumn(sort: TrinaColumnSort.descending);

        await buildGrid(
          tester,
          columns: [column],
          configuration: const TrinaGridConfiguration(
            style: TrinaGridStyleConfig(
              columnDescendingIcon: Text(
                '↓',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ),
        );

        final target = find.descendant(
          of: find.byType(TrinaColumnTitle),
          matching: find.text('↓'),
        );

        expect(target, findsOneWidget);
      },
    );
  });

  group('with titleRenderer', () {
    final customTitleWidget = Text('Custom Title');
    final originalTitleText = 'original title';

    testWidgets('Custom title renderer should be used when provided', (
      WidgetTester tester,
    ) async {
      final column = buildColumn(
        title: originalTitleText,
        titleRenderer: (context) => customTitleWidget,
      );
      await buildGrid(tester, columns: [column]);

      expect(find.byWidget(customTitleWidget), findsOneWidget);
      expect(find.text(originalTitleText), findsNothing);
    });

    testWidgets('When enableSorting is true and titleRenderer is provided, '
        'tapping title should change sort state', (WidgetTester tester) async {
      final column = buildColumn(
        title: originalTitleText,
        titleRenderer: (context) => customTitleWidget,
      );
      await buildGrid(tester, columns: [column]);

      expect(stateManager.columns.first.sort, TrinaColumnSort.none);

      await tester.tap(find.byKey(sortableGestureKey));
      await tester.pumpAndSettle();

      expect(stateManager.columns.first.sort, TrinaColumnSort.ascending);
    });
    testWidgets('WHEN enableColumnDrag is false '
        'THEN Draggable should not be visible', (tester) async {
      final column = buildColumn(
        enableColumnDrag: false,
        title: originalTitleText,
        titleRenderer: (context) => customTitleWidget,
      );
      await buildGrid(tester, columns: [column]);
      // then

      expect(columnTitleDraggableFinder, findsNothing);
    });
    testWidgets('WHEN enableColumnDrag is true '
        'THEN Draggable should be visible', (tester) async {
      final column = buildColumn(
        enableColumnDrag: true,
        title: originalTitleText,
        titleRenderer: (context) => customTitleWidget,
      );
      await buildGrid(tester, columns: [column]);
      // then

      expect(columnTitleDraggableFinder, findsOneWidget);
    });
    testWidgets(
      'WHEN titleRenderer embeds contextMenuIcon AND a horizontal drag '
      'starts on that icon, THEN no column-reorder Draggable feedback '
      'should appear (#318)',
      (tester) async {
        final column = buildColumn(
          enableColumnDrag: true,
          title: originalTitleText,
          titleRenderer: (ctx) => Row(
            children: [
              Expanded(child: Text(ctx.column.title)),
              if (ctx.showContextIcon) ctx.contextMenuIcon,
            ],
          ),
        );
        await buildGrid(tester, columns: [column]);

        final iconFinder = find.descendant(
          of: find.byType(TrinaColumnTitle),
          matching: find.byType(IconButton),
        );
        expect(iconFinder, findsOneWidget);

        // Manually drive the gesture so we can inspect the widget tree
        // mid-drag. Releasing the pointer would tear down any Draggable
        // feedback before we could observe it.
        final gesture = await tester.startGesture(tester.getCenter(iconFinder));
        // kTouchSlop is 18 px; move well past it so any pan recognizer
        // (including the parent Draggable) would have claimed by now.
        for (var i = 0; i < 20; i++) {
          await gesture.moveBy(const Offset(8, 0));
          await tester.pump();
        }

        // If column-reorder erroneously kicked in, the Draggable would
        // mount its feedback into the overlay.
        expect(columnDragFeedbackFinder, findsNothing);

        await gesture.up();
        await tester.pumpAndSettle();
      },
    );
    testWidgets('When enableSorting is false and titleRender is provided, '
        'GestureDetector widget should not exist', (tester) async {
      final column = buildColumn(
        enableSorting: false,
        title: originalTitleText,
        titleRenderer: (context) => customTitleWidget,
      );
      await buildGrid(tester, columns: [column]);
      // given
      Finder gestureDetector = find.byKey(sortableGestureKey);

      // then
      expect(gestureDetector, findsNothing);
    });
    testWidgets('column title height should equal stateManager.columnHeight', (
      tester,
    ) async {
      final column = buildColumn(
        enableColumnDrag: false,
        title: originalTitleText,
        titleRenderer: (context) => customTitleWidget,
      );
      await buildGrid(tester, columns: [column]);

      final title = find.byType(TrinaColumnTitle);
      expect(title, findsOneWidget);
      final size = tester.getSize(title);
      expect(size.height, stateManager.style.columnHeight);
    });
    testWidgets('WHEN enableColumnDrag is false, '
        'column title height should equal stateManager.columnHeight', (
      tester,
    ) async {
      final column = buildColumn(
        enableColumnDrag: false,
        title: originalTitleText,
        titleRenderer: (context) => customTitleWidget,
      );
      final height = 100.0;
      await buildGrid(
        tester,
        columns: [column],
        configuration: TrinaGridConfiguration(
          style: TrinaGridStyleConfig(columnHeight: height),
        ),
      );

      final title = find.byType(TrinaColumnTitle);
      expect(title, findsOneWidget);
      final size = tester.getSize(title);
      expect(size.height, height);
    });
    testWidgets('WHEN enableSorting is false, '
        'column title height should equal stateManager.columnHeight', (
      tester,
    ) async {
      final column = buildColumn(
        enableSorting: false,
        title: originalTitleText,
        titleRenderer: (context) => customTitleWidget,
      );
      final height = 100.0;
      await buildGrid(
        tester,
        columns: [column],
        configuration: TrinaGridConfiguration(
          style: TrinaGridStyleConfig(columnHeight: height),
        ),
      );

      final title = find.byType(TrinaColumnTitle);
      expect(title, findsOneWidget);
      final size = tester.getSize(title);
      expect(size.height, height);
    });
  });
}
