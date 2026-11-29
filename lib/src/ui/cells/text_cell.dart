import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:trina_grid/src/helper/platform_helper.dart';
import 'package:trina_grid/src/ui/cells/cell_text_style_resolver.dart';
import 'package:trina_grid/trina_grid.dart';

abstract class TextCell extends StatefulWidget {
  final TrinaGridStateManager stateManager;

  final TrinaCell cell;

  final TrinaColumn column;

  final TrinaRow row;

  const TextCell({
    required this.stateManager,
    required this.cell,
    required this.column,
    required this.row,
    super.key,
  });
}

abstract class TextFieldProps {
  TextInputType get keyboardType;

  List<TextInputFormatter>? get inputFormatters;
}

mixin TextCellState<T extends TextCell> on State<T> implements TextFieldProps {
  dynamic _initialCellValue;

  final _textController = TextEditingController();

  final TrinaDebounceByHashCode _debounce = TrinaDebounceByHashCode();

  late final FocusNode cellFocus;

  late _CellEditingStatus _cellEditingStatus;

  // Cache for checkReadOnly callback result
  bool? _cachedReadOnly;
  dynamic _cachedCellValueForReadOnly;
  int? _cachedRowVersionForReadOnly;
  int? _cachedReadOnlyGeneration;

  @override
  TextInputType get keyboardType => TextInputType.text;

  @override
  List<TextInputFormatter>? get inputFormatters => [];

  String get formattedValue =>
      widget.column.formattedValueForDisplayInEditing(widget.cell.value);

  bool get _readOnly {
    // Cache the checkReadOnly result to avoid excessive callback executions.
    // Invalidated when the cell value changes, when the row version changes
    // (cross-cell dependency), or when TrinaGridStateManager.refreshReadOnly
    // is called (dependency on state outside the row).
    final generation = widget.stateManager.readOnlyGeneration;

    if (_cachedCellValueForReadOnly != widget.cell.value ||
        _cachedRowVersionForReadOnly != widget.row.version ||
        _cachedReadOnlyGeneration != generation ||
        _cachedReadOnly == null) {
      _cachedCellValueForReadOnly = widget.cell.value;
      _cachedRowVersionForReadOnly = widget.row.version;
      _cachedReadOnlyGeneration = generation;
      _cachedReadOnly = widget.cell.resolveReadOnly(
        row: widget.row,
        column: widget.column,
      );
    }
    return _cachedReadOnly!;
  }

  @override
  void initState() {
    super.initState();

    cellFocus = FocusNode(onKeyEvent: _handleOnKey);

    cellFocus.addListener(() {
      if (!cellFocus.hasFocus) {
        _handleOnComplete();
      }
    });

    widget.stateManager.setTextEditingController(_textController);

    _textController.text = formattedValue;

    _initialCellValue = _textController.text;

    _cellEditingStatus = _CellEditingStatus.init;

    _textController.addListener(() {
      _handleOnChanged(_textController.text.toString());
    });
  }

  @override
  void dispose() {
    /**
     * Saves the changed value when moving a cell while text is being input.
     * if user do not press enter key, onEditingComplete is not called and the value is not saved.
     */
    if (_cellEditingStatus.isChanged) {
      _changeValue();
    }

    if (!widget.stateManager.isEditing ||
        widget.stateManager.currentColumn?.enableEditingMode != true) {
      widget.stateManager.setTextEditingController(null);
    }

    _debounce.dispose();

    _textController.dispose();

    cellFocus.dispose();

    super.dispose();
  }

  void _restoreText() {
    if (_cellEditingStatus.isNotChanged) {
      return;
    }

    _textController.text = _initialCellValue.toString();

    widget.stateManager.changeCellValue(
      widget.stateManager.currentCell!,
      _initialCellValue,
      notify: false,
    );
  }

  bool _moveHorizontal(TrinaKeyManagerEvent keyManager) {
    if (!keyManager.isHorizontal) {
      return false;
    }

    if (widget.cell.resolveReadOnly(row: widget.row, column: widget.column)) {
      return true;
    }

    final selection = _textController.selection;

    if (selection.baseOffset != selection.extentOffset) {
      return false;
    }

    if (selection.baseOffset == 0 && keyManager.isLeft) {
      return true;
    }

    final textLength = _textController.text.length;

    if (selection.baseOffset == textLength && keyManager.isRight) {
      return true;
    }

    return false;
  }

  void _changeValue() {
    if (formattedValue == _textController.text) {
      return;
    }

    widget.stateManager.changeCellValue(widget.cell, _textController.text);

    _textController.text = formattedValue;

    _initialCellValue = _textController.text;

    _textController.selection = TextSelection.fromPosition(
      TextPosition(offset: _textController.text.length),
    );

    _cellEditingStatus = _CellEditingStatus.updated;
  }

  void _handleOnChanged(String value) {
    _cellEditingStatus = formattedValue != value.toString()
        ? _CellEditingStatus.changed
        : _initialCellValue.toString() == value.toString()
        ? _CellEditingStatus.init
        : _CellEditingStatus.updated;
  }

  void _handleOnComplete() {
    final old = _textController.text;

    _changeValue();

    _handleOnChanged(old);

    PlatformHelper.onMobile(() {
      widget.stateManager.setKeepFocus(false);
      FocusScope.of(context).requestFocus(FocusNode());
    });
  }

  KeyEventResult _handleOnKey(FocusNode node, KeyEvent event) {
    var keyManager = TrinaKeyManagerEvent(focusNode: node, event: event);

    if (keyManager.isKeyUpEvent) {
      return KeyEventResult.handled;
    }

    // Trigger onKeyPressed callback if it exists
    if (widget.cell.onKeyPressed != null) {
      final keyEvent = TrinaGridOnKeyEvent(
        column: widget.column,
        row: widget.row,
        rowIdx: widget.stateManager.refRows.indexOf(widget.row),
        cell: widget.cell,
        event: event,
        isEnter: keyManager.isEnter,
        isEscape: keyManager.isEsc,
        isTab: keyManager.isTab,
        isShiftPressed: keyManager.isShiftPressed,
        isCtrlPressed: keyManager.isCtrlPressed,
        isAltPressed: keyManager.isAltPressed,
        logicalKey: event.logicalKey,
        currentValue: _textController.text,
      );

      widget.cell.onKeyPressed!(keyEvent);
    }

    final skip =
        !(keyManager.isVertical ||
            _moveHorizontal(keyManager) ||
            keyManager.isEsc ||
            keyManager.isTab ||
            keyManager.isF3 ||
            keyManager.isEnter);

    // Movement and enter key, non-editable cell left and right movement, etc. key input is propagated to text field.
    if (skip) {
      return KeyEventResult.ignored;
    }

    if (_debounce.isDebounced(
      hashCode: _textController.text.hashCode,
      ignore: !kIsWeb,
    )) {
      return KeyEventResult.handled;
    }

    // Enter key is propagated to grid focus handler.
    if (keyManager.isEnter) {
      _handleOnComplete();
    }

    // ESC is propagated to grid focus handler.
    if (keyManager.isEsc) {
      _restoreText();
    }

    // KeyManager is delegated to handle the event.
    widget.stateManager.keyManager!.subject.add(keyManager);

    // All events are handled and event propagation is stopped.
    return KeyEventResult.handled;
  }

  void _handleOnTap() {
    widget.stateManager.setKeepFocus(true);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.stateManager.keepFocus) {
      cellFocus.requestFocus();
    }

    Widget w = Container(
      alignment: Alignment.center,
      child: TextField(
        focusNode: cellFocus,
        controller: _textController,
        readOnly: _readOnly,
        onChanged: _handleOnChanged,
        onEditingComplete: _handleOnComplete,
        onSubmitted: (_) => _handleOnComplete(),
        onTap: _handleOnTap,
        style: resolveCellTextStyle(
          stateManager: widget.stateManager,
          row: widget.row,
          cell: widget.cell,
          column: widget.column,
        ),
        decoration: const InputDecoration(
          border: InputBorder.none,
          contentPadding: EdgeInsets.zero,
          isDense: true,
        ),
        maxLines: 1,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        textAlign: widget.column.textAlign.resolve(
          widget.stateManager.textDirection,
        ),
        textDirection: widget.column.textDirection,
      ),
    );

    // Use column-level editCellRenderer if available, otherwise fall back to grid-level
    if (widget.column.editCellRenderer != null) {
      return widget.column.editCellRenderer!(
        w,
        widget.cell,
        _textController,
        cellFocus,
        null,
      );
    } else if (widget.stateManager.editCellRenderer != null) {
      return widget.stateManager.editCellRenderer!(
        w,
        widget.cell,
        _textController,
        cellFocus,
        null,
      );
    }

    return w;
  }
}

enum _CellEditingStatus {
  init,
  changed,
  updated;

  bool get isNotChanged {
    return _CellEditingStatus.changed != this;
  }

  bool get isChanged {
    return _CellEditingStatus.changed == this;
  }

  bool get isUpdated {
    return _CellEditingStatus.updated == this;
  }
}
