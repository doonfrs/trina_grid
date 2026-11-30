# Configuration

TrinaGrid offers extensive configuration options to customize its appearance and behavior. This guide covers the main configuration options available.

## TrinaGridConfiguration

The `TrinaGridConfiguration` class is the main way to configure TrinaGrid. You can pass it to the `configuration` parameter of the `TrinaGrid` widget:

```dart
TrinaGrid(
  columns: columns,
  rows: rows,
  configuration: TrinaGridConfiguration(
    // Configuration options here
  ),
)
```

## Basic Configuration

### Style Configuration

The `style` property allows you to customize the visual appearance of the grid:

```dart
TrinaGridConfiguration(
  style: TrinaGridStyleConfig(
    // Colors
    gridBackgroundColor: Colors.white,
    borderColor: Colors.grey[300]!,
    activatedBorderColor: Colors.blue,
    activatedColor: Colors.blue.withValues(alpha: 0.2),
    inactivatedBorderColor: Colors.grey[300]!,
    
    // Cell styles
    cellColorInEditState: Colors.white,
    cellColorInReadOnlyState: Colors.grey[200]!,
    cellHorizontalBorderWidth: 1.0,
    cellVerticalBorderWidth: 1.0,
    
    // Column header background, across the full grid width
    columnBackgroundColor: Colors.blue[50],

    // Text styles
    columnTextStyle: TextStyle(
      color: Colors.black,
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
    cellTextStyle: TextStyle(
      color: Colors.black,
      fontSize: 14,
    ),
    
    // Sizes
    rowHeight: 45,
    columnHeight: 45,
    columnFilterHeight: 45,
    
    // Icons
    iconSize: 18,
    iconColor: Colors.black54,
    
    // Filter colors
    filterHeaderColor: Colors.blue[50],      // Filter row background & input fields
    filterPopupHeaderColor: Colors.grey[100], // Filter popup headers
    filterHeaderIconColor: Colors.blue,      // Filter icons (indicators, controls)
    
    // Even/odd row colors
    oddRowColor: Colors.grey[100],
    evenRowColor: Colors.white,
  ),
)
```

### Column Header Background

`columnBackgroundColor` fills the whole column header area: behind the column titles, the column groups and the filter row, across the full width of the grid. Use it for a solid header bar instead of giving every column a `backgroundColor`. It also fills the parts no column paints:

- the band at the end of the header reserved for the vertical scrollbar, so the header and the rows scroll to the same end (see [Scrollbars](../features/scrollbars.md));
- the space after the last column when the columns are narrower than the grid.

A column's own `backgroundColor`, a column group's `backgroundColor` and `filterHeaderColor` are drawn on top of it. It defaults to `null`, which leaves the header unfilled.

```dart
TrinaGridConfiguration(
  style: TrinaGridStyleConfig(
    columnBackgroundColor: Colors.blue[100],
  ),
)
```

### Filter Color Configuration

The filter color properties allow you to customize the appearance of filter-related elements:

- **`filterHeaderColor`**: Background color for the main grid filter row and filter input fields (text fields, multiline inputs)
- **`filterPopupHeaderColor`**: Background color for filter popup headers (used in separate popup dialogs)
- **`filterHeaderIconColor`**: Color for filter-related icons (filter indicators in column titles, clear/edit buttons in multiline filters)

```dart
TrinaGridConfiguration(
  style: TrinaGridStyleConfig(
    // Main grid filter row styling
    filterHeaderColor: Colors.lightBlue[50],
    
    // Popup filter header styling  
    filterPopupHeaderColor: Colors.grey[200],
    
    // Filter icon coloring
    filterHeaderIconColor: Colors.blue,
    
    // Regular icons (fallback)
    iconColor: Colors.grey[600],
  ),
)
```

**Priority System:**
- Filter inputs use `filterHeaderColor` first, then fall back to `cellColorInEditState`/`cellColorInReadOnlyState`
- Filter icons use `filterHeaderIconColor` first, then fall back to `iconColor`
- All properties are optional and maintain backward compatibility

### Scrollbar Configuration

Configure the scrollbars with the `scrollbar` property:

```dart
TrinaGridConfiguration(
  scrollbar: TrinaGridScrollbarConfig(
    // Visibility settings
    isAlwaysShown: true,      // Prevents scrollbars from fading out after scrolling stops
    thumbVisible: true,       // Whether the scrollbar thumb is visible at all
    showTrack: true,          // Whether to show the scrollbar track background
    showHorizontal: true,     // Whether to show the horizontal scrollbar
    showVertical: true,       // Whether to show the vertical scrollbar
    
    // Appearance settings
    thickness: 8.0,
    minThumbLength: 40.0,
    thumbColor: Colors.blue.withValues(alpha: 0.6),
    trackColor: Colors.grey.withValues(alpha: 0.2),
    thumbHoverColor: Colors.blue.withValues(alpha: 0.8),
    trackHoverColor: Colors.grey.withValues(alpha: 0.3),
    isDraggable: true,
  ),
)
```

The `TrinaGridScrollbarConfig` provides the following options:

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `isAlwaysShown` | `bool` | `false` | If true, scrollbars remain visible all the time. If false, they appear during scrolling and fade out after about 3 seconds of inactivity. |
| `thumbVisible` | `bool` | `true` | Whether the scrollbar thumb is visible at all. If false, scrollbars won't show even during scrolling. |
| `showTrack` | `bool` | `true` | Whether to show the scrollbar track background. |
| `showHorizontal` | `bool` | `true` | Whether to show the horizontal scrollbar. |
| `showVertical` | `bool` | `true` | Whether to show the vertical scrollbar. |
| `thickness` | `double` | `8.0` | Thickness of the scrollbar. |
| `minThumbLength` | `double` | `40.0` | Minimum length of the scrollbar thumb. |
| `thumbColor` | `Color?` | `null` | Color of the scrollbar thumb. |
| `trackColor` | `Color?` | `null` | Color of the scrollbar track. |
| `thumbHoverColor` | `Color?` | `null` | Color of the scrollbar thumb when hovered. |
| `trackHoverColor` | `Color?` | `null` | Color of the scrollbar track when hovered. |
| `isDraggable` | `bool` | `true` | Whether scrollbar thumbs can be dragged with mouse or touch to scroll. |

For more detailed information about scrollbar customization, see the [Scrollbars](../features/scrollbars.md) feature documentation.

### Column Configuration

Set default column behavior:

```dart
TrinaGridConfiguration(
  columnSize: TrinaGridColumnSizeConfig(
    autoSizeMode: TrinaAutoSizeMode.scale,
    resizeMode: TrinaResizeMode.normal,
  ),
)
```

To size columns to the values they hold rather than stretching them, use
`TrinaAutoSizeMode.fitContent`. See
[Column Resizing](../features/column-resizing.md) for its options.

## Behavior Configuration

### Selection Mode

Configure how cells or rows can be selected:

```dart
TrinaGridConfiguration(
  selectingMode: TrinaGridSelectingMode.cell, // or row, none
)
```

The available selection modes are:

- `TrinaGridSelectingMode.cell`: Allows selection of individual cells or ranges of cells
- `TrinaGridSelectingMode.row`: Selects entire rows when clicking on any cell  
- `TrinaGridSelectingMode.none`: Disables selection functionality

Note: This setting may be overridden by the grid mode:

- In `TrinaGridMode.select` or `TrinaGridMode.selectWithOneTap`, it's forced to `TrinaGridSelectingMode.none`
- In `TrinaGridMode.multiSelect`, it's forced to `TrinaGridSelectingMode.row`

### Editing Configuration

Control editing behavior:

```dart
TrinaGridConfiguration(
  enableMoveDownAfterSelecting: true,
  enterKeyAction: TrinaGridEnterKeyAction.editingAndMoveDown,
  enableEditingMode: true,
)
```

### Copy & Paste Configuration

Configure custom separators for copy and paste operations:

```dart
TrinaGridConfiguration(
  // Cell separator (default: null, which uses tab '\t')
  copyPasteCellSeparator: '\t',  // or ',' for CSV format

  // Line separator (default: null, which uses platform-specific line endings)
  // null = CRLF ('\r\n') on Windows, LF ('\n') on macOS/Linux
  copyPasteLineSeparator: '\n',  // Force LF on all platforms
)
```

**Configuration Options:**

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `copyPasteCellSeparator` | `String?` | `null` | Separator between cells in the same row. When `null`, uses tab (`\t`) for spreadsheet compatibility. |
| `copyPasteLineSeparator` | `String?` | `null` | Separator between rows. When `null`, uses platform-specific line endings (CRLF on Windows, LF on macOS/Linux). |

**Common Use Cases:**

```dart
// CSV format - comma-separated with LF line endings
TrinaGridConfiguration(
  copyPasteCellSeparator: ',',
  copyPasteLineSeparator: '\n',
)

// Excel-compatible format with platform-specific line endings
TrinaGridConfiguration(
  copyPasteCellSeparator: '\t',
  copyPasteLineSeparator: null,  // Uses platform-specific
)

// Custom format - pipe-separated
TrinaGridConfiguration(
  copyPasteCellSeparator: '|',
  copyPasteLineSeparator: '\n',
)
```

For more details, see the [Copy & Paste](../features/copy-paste.md) feature documentation.

### Keyboard Navigation

Configure keyboard shortcuts:

```dart
TrinaGridConfiguration(
  shortcut: TrinaGridShortcut(
    actions: {
      // Custom shortcuts
      LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyA):
          TrinaGridShortcutAction.selectAll,
    },
  ),
)
```

## Predefined Configurations

TrinaGrid provides some predefined configurations:

### Dark Mode

```dart
TrinaGrid(
  columns: columns,
  rows: rows,
  configuration: TrinaGridConfiguration.dark(),
)
```

### Material Theme Integration

By default the grid does not follow your app theme: the defaults are compile-time
constants, so a `const` constructor cannot read `Theme.of(context)`. Use
`fromTheme` to derive the grid colors from your app's `ColorScheme` instead:

```dart
TrinaGrid(
  columns: columns,
  rows: rows,
  configuration: TrinaGridConfiguration.fromTheme(context),
)
```

This also follows light/dark automatically, because `ColorScheme.brightness`
decides the grid's dark styling. Call it inside `build` so the grid tracks
theme changes.

`fromTheme` only sets `style`; chain `copyWith` for the other options, and
`TrinaGridStyleConfig.copyWith` to override individual colors:

```dart
TrinaGridConfiguration.fromTheme(context).copyWith(
  selectingMode: TrinaGridSelectingMode.row,
)
```

It is entirely opt-in - `TrinaGridConfiguration()` and
`TrinaGridConfiguration.dark()` keep the colors they have always had.

See [Themes](../features/themes.md) for the full role mapping.

### Custom Theme

You can create your own theme by extending the default configuration:

```dart
final myTheme = TrinaGridConfiguration(
  style: TrinaGridStyleConfig(
    gridBackgroundColor: Colors.indigo[50]!,
    borderColor: Colors.indigo[300]!,
    activatedBorderColor: Colors.indigo,
    activatedColor: Colors.indigo.withValues(alpha: 0.2),
    columnTextStyle: const TextStyle(
      color: Colors.indigo[900]!,
      fontWeight: FontWeight.bold,
    ),
    cellTextStyle: TextStyle(
      color: Colors.indigo[900]!,
    ),
    iconColor: Colors.indigo,
  ),
);

TrinaGrid(
  columns: columns,
  rows: rows,
  configuration: myTheme,
)
```

## Column-Specific Configuration

Many configuration options can be set at the column level, which will override the global configuration:

```dart
TrinaColumn(
  title: 'Name',
  field: 'name',
  type: TrinaColumnType.text(),
  width: 200,
  // Column-specific configuration
  textAlign: TrinaColumnTextAlign.center,
  titleTextAlign: TrinaColumnTextAlign.center,
  enableSorting: true,
  enableFilterMenuItem: true,
  enableContextMenu: true,
  enableDropToResize: true,
  enableRowDrag: false,
  enableRowChecked: false,
  enableEditingMode: true,
  readOnly: false,
  // Override Enter key behavior for this column's filter
  filterEnterKeyAction: TrinaGridEnterKeyAction.none,
)
```

### Text direction

A column whose values read against the grid, such as phone numbers or codes in a right to left grid, can set the direction its text is read in. `textDirection` applies to the cells, also while editing, and `titleTextDirection` to the title. Only the reading order changes: `textAlign` and `titleTextAlign` still follow the direction of the grid, so the column keeps its side.

```dart
TrinaColumn(
  title: 'Phone',
  field: 'phone',
  type: TrinaColumnType.text(),
  textDirection: TextDirection.ltr,
)
```

Cells drawn by a `renderer` and titles drawn by a `titleRenderer` are not affected.

## Row-Specific Configuration

Rows can also have specific configurations:

```dart
TrinaRow(
  cells: {
    'id': TrinaCell(value: '1'),
    'name': TrinaCell(value: 'John Doe'),
  },
  // Row-specific configuration
  checked: true,
  type: TrinaRowType.normal(), // or group
)
```

## Cell-Specific Configuration

Individual cells can have their own configuration:

```dart
TrinaCell(
  value: 'John Doe',
  // Cell-specific configuration
  renderer: (context) => Text(
    context.cell.value.toString(),
    style: const TextStyle(fontWeight: FontWeight.bold),
  ),
  // Custom padding for this specific cell
  padding: const EdgeInsets.all(16.0),
)
```

### Cell-Level Padding

Cells can override the default padding with the `padding` property. The padding system follows a priority hierarchy:

1. **Cell padding** (highest priority) - Custom padding set on individual cells
2. **Column padding** - Padding defined at the column level with `cellPadding`
3. **Configuration padding** (lowest priority) - Global default padding from grid configuration

```dart
// Examples of cell-level padding
TrinaCell(
  value: 'Emphasized Cell',
  padding: const EdgeInsets.all(20.0), // More padding for emphasis
)

TrinaCell(
  value: 'Compact Cell',
  padding: const EdgeInsets.symmetric(vertical: 4.0), // Less vertical space
)

TrinaCell(
  value: 'Asymmetric Cell',
  padding: const EdgeInsets.only(left: 16.0, right: 8.0), // Different sides
)
```

## Complete Configuration Example

Here's a complete example showing various configuration options:

```dart
TrinaGrid(
  columns: columns,
  rows: rows,
  onLoaded: (TrinaGridOnLoadedEvent event) {
    stateManager = event.stateManager;
  },
  configuration: TrinaGridConfiguration(
    // Style configuration
    style: TrinaGridStyleConfig(
      gridBackgroundColor: Colors.white,
      borderColor: Colors.grey[300]!,
      activatedBorderColor: Colors.blue,
      activatedColor: Colors.blue.withValues(alpha: 0.2),
      cellTextStyle: const TextStyle(fontSize: 14),
      columnTextStyle: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
      ),
      rowHeight: 45,
      columnHeight: 45,
      iconSize: 18,
      iconColor: Colors.blue,
      enableCellBorderHorizontal: true,
      enableCellBorderVertical: true,
      cellVerticalBorderWidth: 1.0,
      cellHorizontalBorderWidth: 1.0,
      gridBorderRadius: BorderRadius.circular(8),
      gridPopupBorderRadius: BorderRadius.circular(8),
      enableGridBorderShadow: true,
      oddRowColor: Colors.grey[100],
      evenRowColor: Colors.white,
    ),
    
    // Scrollbar configuration
    scrollbar: TrinaGridScrollbarConfig(
      isAlwaysShown: true,         // Always show scrollbars
      thumbVisible: true,          // Show scrollbar thumbs
      showTrack: true,             // Show scrollbar tracks
      thickness: 8.0,              // Scrollbar thickness
      minThumbLength: 40.0,        // Minimum thumb length
      thumbColor: Colors.blue.withValues(alpha: 0.6),  // Thumb color
      trackColor: Colors.grey.withValues(alpha: 0.2),  // Track color
      thumbHoverColor: Colors.blue.withValues(alpha: 0.8),
      trackHoverColor: Colors.grey.withValues(alpha: 0.3),
      isDraggable: true,
    ),
    
    // Column configuration
    columnSize: const TrinaGridColumnSizeConfig(
      autoSizeMode: TrinaAutoSizeMode.scale,
      resizeMode: TrinaResizeMode.normal,
    ),
    
    // Behavior configuration
    enableMoveDownAfterSelecting: true,
    enterKeyAction: TrinaGridEnterKeyAction.editingAndMoveDown,
    selectingMode: TrinaGridSelectingMode.cell,

    // Copy & Paste configuration
    copyPasteCellSeparator: null,  // Uses default tab separator
    copyPasteLineSeparator: null,  // Uses platform-specific line endings

    // Keyboard shortcuts
    shortcut: TrinaGridShortcut(
      actions: {
        LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyA):
            TrinaGridShortcutAction.selectAll,
      },
    ),
  ),
)
```

> **Note:** While most keyboard behavior is configured at the grid level with `enterKeyAction`, you can override the Enter key behavior for specific column filters using the `filterEnterKeyAction` property on individual columns. See [Column Filtering](../features/column-filtering.md#controlling-keyboard-navigation-in-column-filters) for more details.

## Next Steps

- [Column Types](../features/column-types.md)
- [Cell Renderers](../features/cell-renderer.md)
- [Custom Styling](../features/custom-styling.md)
