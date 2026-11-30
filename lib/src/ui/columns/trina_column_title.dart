import 'dart:math';

import 'package:flutter/material.dart';
import 'package:trina_grid/trina_grid.dart';

import '../ui.dart';

class TrinaColumnTitle extends TrinaStatefulWidget {
  final TrinaGridStateManager stateManager;

  final TrinaColumn column;

  /// Height of the column title, defaulting to the state manager's column height
  late final double height;

  TrinaColumnTitle({
    required this.stateManager,
    required this.column,
    double? height,
  }) : height = height ?? stateManager.columnHeight,
       super(key: ValueKey('column_title_${column.key}'));

  @override
  TrinaColumnTitleState createState() => TrinaColumnTitleState();
}

class TrinaColumnTitleState extends TrinaStateWithChange<TrinaColumnTitle> {
  /// Tracks the right position of the column during resize
  late Offset _columnRightPosition;

  bool _isPointMoving = false;

  TrinaColumnSort _sort = TrinaColumnSort.none;

  int _sortPriority = 0;

  bool _hasMultipleSorts = false;

  bool _isDragged = false;

  bool get showContextIcon {
    return widget.column.enableContextMenu ||
        widget.column.enableDropToResize ||
        !_sort.isNone;
  }

  bool get enableGesture {
    return widget.column.enableContextMenu || widget.column.enableDropToResize;
  }

  MouseCursor get contextMenuCursor {
    if (enableGesture) {
      return widget.column.enableDropToResize
          ? SystemMouseCursors.resizeLeftRight
          : SystemMouseCursors.click;
    }

    return SystemMouseCursors.basic;
  }

  @override
  TrinaGridStateManager get stateManager => widget.stateManager;

  @override
  void initState() {
    super.initState();

    updateState(TrinaNotifierEventForceUpdate.instance);
  }

  @override
  void updateState(TrinaNotifierEvent event) {
    _sort = update<TrinaColumnSort>(_sort, widget.column.sort);
    _sortPriority = update<int>(_sortPriority, widget.column.sortPriority);
    _hasMultipleSorts = update<bool>(
      _hasMultipleSorts,
      stateManager.sortedColumns.length > 1,
    );
    _isDragged = update<bool>(
      _isDragged,
      stateManager.dragColumn?.key == widget.column.key,
    );
  }

  void _showContextMenu(BuildContext context, Offset position) async {
    final selected = await showColumnMenu(
      context: context,
      position: position,
      backgroundColor: stateManager.style.menuBackgroundColor,
      items: stateManager.columnMenuDelegate.buildMenuItems(
        stateManager: stateManager,
        column: widget.column,
      ),
    );

    if (context.mounted) {
      stateManager.columnMenuDelegate.onSelected(
        context: context,
        stateManager: stateManager,
        column: widget.column,
        mounted: mounted,
        selected: selected,
      );
    }
  }

  void _handleOnPointDown(PointerDownEvent event) {
    _isPointMoving = false;

    _columnRightPosition = event.position;
  }

  /// Handles pointer movement events for column resizing
  ///
  /// This method tracks pointer movement and enables column resizing when
  /// the pointer moves beyond a small threshold.
  void _handleOnPointMove(PointerMoveEvent event) {
    // Mark point as moving if distance moved is above a threshold
    _isPointMoving |=
        (_columnRightPosition - event.position).distanceSquared > 0.5;

    if (!_isPointMoving) return;

    // Calculate the horizontal movement offset
    final moveOffset = event.position.dx - _columnRightPosition.dx;

    final bool isLTR = stateManager.isLTR;

    // Resize the column, inverting offset for RTL layouts
    stateManager.resizeColumn(widget.column, isLTR ? moveOffset : -moveOffset);

    // Update the column's right position for next movement tracking
    _columnRightPosition = event.position;
  }

  void _handleOnPointUp(PointerUpEvent event) {
    if (_isPointMoving) {
      stateManager.updateCorrectScrollOffset();
    } else if (mounted && widget.column.enableContextMenu) {
      _showContextMenu(context, event.position);
    }

    _isPointMoving = false;
  }

  @override
  Widget build(BuildContext context) {
    final style = stateManager.configuration.style;
    final bool isCustom = widget.column.hasTitleRenderer;

    var contextMenuIcon = _buildContextMenuIcon(style);
    contextMenuIcon = _buildContextMenuWidget(
      contextMenuIcon,
      hasTitleRenderer: isCustom,
    );
    Widget title;

    if (isCustom) {
      final rendererContext = _createTitleRendererContext(contextMenuIcon);
      // use user-defined title renderer
      title = widget.column.titleRenderer!(rendererContext);
    } else {
      title = _DefaultColumnTitleContent(
        stateManager: stateManager,
        column: widget.column,
        height: widget.height,
      );
    }
    if (widget.column.enableSorting) {
      title = _SortableWidget(
        stateManager: stateManager,
        column: widget.column,
        child: title,
      );
    }

    if (widget.column.enableColumnDrag) {
      title = _DraggableWidget(
        stateManager: stateManager,
        column: widget.column,
        child: title,
      );
    }

    if (!isCustom) {
      title = Stack(
        children: [
          Positioned(left: 0, right: 0, child: title),
          if (showContextIcon)
            Positioned.directional(
              textDirection: stateManager.textDirection,
              end: -3,
              child: contextMenuIcon,
            ),
        ],
      );
    }

    if (widget.column.enableColumnDrag) {
      // The drop target covers the whole header, context icon included, so a
      // drag passing over the icon stays on this column.
      title = _ColumnDragTarget(
        column: widget.column,
        stateManager: stateManager,
        height: widget.height,
        isDragged: _isDragged,
        child: title,
      );
    }

    return title;
  }

  Widget _buildContextMenuIcon(TrinaGridStyleConfig style) {
    return SizedBox(
      height: widget.height,
      child: Align(
        alignment: Alignment.center,
        child: IconButton(
          icon: TrinaGridColumnIcon(
            sort: _sort,
            sortPriority: _hasMultipleSorts ? _sortPriority : null,
            color: style.iconColor,
            customResizeWidget: widget.column.enableContextMenu
                ? null
                : style.columnResizeWidget,
            icon: widget.column.enableContextMenu
                ? style.columnContextIcon
                : style.columnResizeIcon,
            ascendingIcon: style.columnAscendingIcon,
            descendingIcon: style.columnDescendingIcon,
          ),
          iconSize: style.iconSize,
          mouseCursor: contextMenuCursor,
          hoverColor: Colors.transparent,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          // Only act as a sort toggle when the icon is the sort/resize icon
          // (no context menu). When the context menu is enabled the tap is
          // handled by the Listener in `_buildContextMenuWidget`, so keep the
          // button disabled here instead of leaving an enabled no-op.
          onPressed:
              widget.column.enableSorting && !widget.column.enableContextMenu
              ? () {
                  if (mounted) {
                    stateManager.toggleSortColumn(widget.column);
                  }
                }
              : null,
        ),
      ),
    );
  }

  TrinaColumnTitleRendererContext _createTitleRendererContext(
    Widget contextMenuIcon,
  ) {
    final isFiltered = stateManager.isFilteredColumn(widget.column);

    return TrinaColumnTitleRendererContext(
      column: widget.column,
      stateManager: stateManager,
      height: widget.height,
      showContextIcon: showContextIcon,
      contextMenuIcon: contextMenuIcon,
      isFiltered: isFiltered,
      showContextMenu: mounted && widget.column.enableContextMenu
          ? _showContextMenu
          : null,
    );
  }

  /// Builds the context menu widget, wrapping it with gesture detectors.
  ///
  /// If [hasTitleRenderer] is true, the widget is also wrapped in a
  /// [GestureDetector] that absorbs tap and horizontal-drag gestures. The tap
  /// absorption prevents the parent `_SortableWidget` from triggering a sort
  /// when the icon is clicked. The horizontal-drag absorption claims the pan
  /// gesture in the arena so the parent `_DraggableWidget` cannot start a
  /// column-reorder drag from the icon — matching the default header layout,
  /// where the icon sits outside the draggable subtree (see #318).
  Widget _buildContextMenuWidget(
    Widget contextMenuIcon, {
    bool hasTitleRenderer = false,
  }) {
    if (!enableGesture) {
      return contextMenuIcon;
    }

    final listener = Listener(
      onPointerDown: _handleOnPointDown,
      onPointerMove: _handleOnPointMove,
      onPointerUp: _handleOnPointUp,
      child: contextMenuIcon,
    );

    if (hasTitleRenderer) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {}, // Absorb the tap to prevent sorting.
        onHorizontalDragStart: (_) {},
        onHorizontalDragUpdate: (_) {},
        onHorizontalDragEnd: (_) {},
        child: listener,
      );
    }

    return listener;
  }
}

class TrinaGridColumnIcon extends StatelessWidget {
  final TrinaColumnSort? sort;

  final int? sortPriority;

  final Color color;

  final IconData icon;

  final Widget? customResizeWidget;

  final Widget? ascendingIcon;

  final Widget? descendingIcon;

  const TrinaGridColumnIcon({
    this.sort,
    this.sortPriority,
    this.color = Colors.black26,
    this.icon = Icons.dehaze,
    this.customResizeWidget,
    this.ascendingIcon,
    this.descendingIcon,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    Widget iconWidget;
    Color sortColor = color;

    switch (sort) {
      case TrinaColumnSort.ascending:
        iconWidget = ascendingIcon ??
            Transform.rotate(
              angle: 90 * pi / 90,
              child: const Icon(Icons.sort, color: Colors.green),
            );
        sortColor = Colors.green;
        break;
      case TrinaColumnSort.descending:
        iconWidget = descendingIcon ??
            const Icon(Icons.sort, color: Colors.red);
        sortColor = Colors.red;
        break;
      default:
        return customResizeWidget ?? Icon(icon, color: color);
    }

    if (sortPriority != null && sortPriority! > 0) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          iconWidget,
          const SizedBox(width: 1),
          Text(
            '$sortPriority',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: sortColor,
            ),
          ),
        ],
      );
    }

    return iconWidget;
  }
}

class _DraggableWidget extends StatelessWidget {
  final TrinaGridStateManager stateManager;

  final TrinaColumn column;

  final Widget child;

  const _DraggableWidget({
    required this.stateManager,
    required this.column,
    required this.child,
  });

  void _handleOnPointerMove(PointerMoveEvent event) {
    stateManager.eventManager!.addEvent(
      TrinaGridScrollUpdateEvent(
        offset: event.position,
        scrollDirection: TrinaGridScrollUpdateDirection.horizontal,
      ),
    );
  }

  void _handleOnPointerUp(PointerUpEvent event) {
    TrinaGridScrollUpdateEvent.stopScroll(
      stateManager,
      TrinaGridScrollUpdateDirection.horizontal,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerMove: _handleOnPointerMove,
      onPointerUp: _handleOnPointerUp,
      child: Draggable<TrinaColumn>(
        data: column,
        // Nothing is lifted above the grid: the column stays in its row and
        // glides to its new place. The empty feedback only carries the drag,
        // at the pointer and locked to the header row, so the reorder goes on
        // when the pointer leaves the row.
        axis: Axis.horizontal,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: const SizedBox.shrink(
          key: ValueKey('ColumnTitleDragFeedback'),
        ),
        onDragStarted: () => stateManager.setDragColumn(column),
        // One of these two is always called, also when the title was scrolled
        // out of view during the drag.
        onDragCompleted: () => stateManager.setDragColumn(null),
        onDraggableCanceled: (_, _) => stateManager.setDragColumn(null),
        child: child,
      ),
    );
  }
}

class _SortableWidget extends StatelessWidget {
  final TrinaGridStateManager stateManager;

  final TrinaColumn column;

  final Widget child;

  const _SortableWidget({
    required this.stateManager,
    required this.column,
    required this.child,
  });

  void _onTap() {
    stateManager.toggleSortColumn(column);
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        key: const ValueKey('ColumnTitleSortableGesture'),
        onTap: _onTap,
        child: child,
      ),
    );
  }
}

class _DefaultColumnTitleContent extends StatelessWidget {
  final TrinaGridStateManager stateManager;

  final TrinaColumn column;

  final double height;

  const _DefaultColumnTitleContent({
    required this.stateManager,
    required this.column,
    required this.height,
  });

  EdgeInsets get padding =>
      column.titlePadding ??
      stateManager.configuration.style.defaultColumnTitlePadding;

  bool get showSizedBoxForIcon =>
      column.isShowRightIcon &&
      (column.titleTextAlign.isRight || stateManager.isRTL);

  TrinaGridStyleConfig get style => stateManager.style;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      height: height,
      width: column.width,
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: column.backgroundColor,
        border: BorderDirectional(
          end: style.enableColumnBorderVertical
              ? BorderSide(color: style.borderColor, width: 1.0)
              : BorderSide.none,
        ),
      ),
      child: Row(
        children: [
          if (column.enableRowChecked &&
              column.rowCheckBoxGroupDepth == 0 &&
              column.enableTitleChecked)
            Flexible(
              child: CheckboxAllSelectionWidget(stateManager: stateManager),
            ),
          Expanded(
            child: _ColumnTextWidget(
              column: column,
              stateManager: stateManager,
              height: height,
            ),
          ),
          if (showSizedBoxForIcon) SizedBox(width: style.iconSize),
        ],
      ),
    );
  }
}

class CheckboxAllSelectionWidget extends TrinaStatefulWidget {
  final TrinaGridStateManager stateManager;

  const CheckboxAllSelectionWidget({required this.stateManager, super.key});

  @override
  CheckboxAllSelectionWidgetState createState() =>
      CheckboxAllSelectionWidgetState();
}

class CheckboxAllSelectionWidgetState
    extends TrinaStateWithChange<CheckboxAllSelectionWidget> {
  bool? _checked;

  @override
  TrinaGridStateManager get stateManager => widget.stateManager;

  @override
  void initState() {
    super.initState();

    updateState(TrinaNotifierEventForceUpdate.instance);
  }

  @override
  void updateState(TrinaNotifierEvent event) {
    _checked = update<bool?>(_checked, stateManager.tristateCheckedRow);
  }

  void _handleOnChanged(bool? changed) {
    if (changed == _checked) {
      return;
    }

    changed ??= false;

    if (_checked == null) changed = true;

    stateManager.toggleAllRowChecked(changed);

    if (stateManager.onRowChecked != null) {
      stateManager.onRowChecked!(
        TrinaGridOnRowCheckedAllEvent(isChecked: changed),
      );
    }

    setState(() {
      _checked = changed;
    });
  }

  @override
  Widget build(BuildContext context) {
    return TrinaScaledCheckbox(
      value: _checked,
      handleOnChanged: _handleOnChanged,
      tristate: true,
      scale: 0.86,
      unselectedColor: stateManager.configuration.style.columnUnselectedColor,
      activeColor: stateManager.configuration.style.columnActiveColor,
      checkColor: stateManager.configuration.style.columnCheckedColor,
      side: stateManager.configuration.style.columnCheckedSide,
    );
  }
}

class _ColumnTextWidget extends TrinaStatefulWidget {
  final TrinaGridStateManager stateManager;

  final TrinaColumn column;

  final double height;

  const _ColumnTextWidget({
    required this.stateManager,
    required this.column,
    required this.height,
  });

  @override
  _ColumnTextWidgetState createState() => _ColumnTextWidgetState();
}

class _ColumnTextWidgetState extends TrinaStateWithChange<_ColumnTextWidget> {
  bool _isFilteredList = false;

  @override
  TrinaGridStateManager get stateManager => widget.stateManager;

  @override
  void initState() {
    super.initState();

    updateState(TrinaNotifierEventForceUpdate.instance);
  }

  @override
  void updateState(TrinaNotifierEvent event) {
    _isFilteredList = update<bool>(
      _isFilteredList,
      stateManager.isFilteredColumn(widget.column),
    );
  }

  void _handleOnPressedFilter() {
    stateManager.showFilterPopup(context, calledColumn: widget.column);
  }

  String? get _title =>
      widget.column.titleSpan == null ? widget.column.title : null;

  List<InlineSpan> get _children => [
    if (widget.column.titleSpan != null) widget.column.titleSpan!,
    if (_isFilteredList &&
        (stateManager.configuration.style.filterIconWidget != null ||
            stateManager.configuration.style.filterIcon != null))
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: stateManager.configuration.style.filterIconWidget != null
            ? GestureDetector(
                onTap: _handleOnPressedFilter,
                child: stateManager.configuration.style.filterIconWidget,
              )
            : IconButton(
                icon: Icon(
                  stateManager.configuration.style.filterIcon!.icon,
                  color:
                      stateManager.configuration.style.filterHeaderIconColor ??
                      stateManager.configuration.style.iconColor,
                  size: stateManager.configuration.style.iconSize,
                ),
                onPressed: _handleOnPressedFilter,
                constraints: BoxConstraints(
                  maxHeight:
                      widget.height +
                      (widget.stateManager.style.cellHorizontalBorderWidth * 2),
                ),
              ),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(text: _title, children: _children),
      style: stateManager.configuration.style.columnTextStyle,
      overflow: TextOverflow.ellipsis,
      softWrap: false,
      maxLines: 1,
      textAlign: widget.column.titleTextAlign.resolve(
        stateManager.textDirection,
      ),
      textDirection: widget.column.titleTextDirection,
    );
  }
}

class _ColumnDragTarget extends StatelessWidget {
  final TrinaGridStateManager stateManager;

  final TrinaColumn column;

  final Widget child;

  final double height;

  /// Whether this is the column being dragged, which is marked for the whole
  /// drag wherever the pointer is.
  final bool isDragged;

  const _ColumnDragTarget({
    required this.stateManager,
    required this.column,
    required this.child,
    required this.height,
    required this.isDragged,
  });

  /// Moves the dragged column here as soon as the pointer is past the middle
  /// of this column, or already inside the space the dragged column takes
  /// after the move. Either way this column then sits on the other side of
  /// that point, so the two do not swap back and forth.
  ///
  /// [laidOutIndex] is the position this column was built at. Several pointer
  /// events can arrive before the next frame, so after a move the header on
  /// screen is still in the old order and must not be measured again.
  void _moveWhenReached(
    BuildContext context,
    DragTargetDetails<TrinaColumn> details,
    int? laidOutIndex,
  ) {
    final dragged = details.data;
    final draggedIndex = stateManager.columnIndex(dragged);
    final index = stateManager.columnIndex(column);
    final box = context.findRenderObject();

    if (dragged.key == column.key ||
        draggedIndex == null ||
        index == null ||
        index != laidOutIndex ||
        box is! RenderBox) {
      return;
    }

    final width = box.size.width;
    final pointerX = box.globalToLocal(details.offset).dx;
    final landsAtRight = (draggedIndex < index) == stateManager.isLTR;
    final reached = landsAtRight
        ? pointerX >= min(width - dragged.width, width / 2)
        : pointerX <= max(dragged.width, width / 2);

    if (reached) {
      stateManager.moveColumn(column: dragged, targetColumn: column);
    }
  }

  @override
  Widget build(BuildContext context) {
    final laidOutIndex = stateManager.columnIndex(column);

    return DragTarget<TrinaColumn>(
      onWillAcceptWithDetails: (details) {
        if (details.data.key == column.key ||
            stateManager.limitMoveColumn(
              column: details.data,
              targetColumn: column,
            )) {
          return false;
        }
        _moveWhenReached(context, details, laidOutIndex);
        return true;
      },
      onMove: (details) => _moveWhenReached(context, details, laidOutIndex),
      builder: (context, candidate, rejectedData) {
        // The color goes behind the title and the border in front of it, so
        // the title stays readable with an opaque color. The tree keeps its
        // shape whether dragged or not, which keeps the title's state.
        return SizedBox(
          width: column.width,
          height: height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isDragged
                  ? stateManager.style.dragTargetColumnColor
                  : null,
            ),
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: isDragged
                    ? Border.all(color: Colors.blue, width: 1.5)
                    : null,
              ),
              child: child,
            ),
          ),
        );
      },
    );
  }
}
