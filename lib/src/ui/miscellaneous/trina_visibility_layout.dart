import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:trina_grid/trina_grid.dart';

/// It is used to lay out the widgets
/// of [TrinaCell] or [TrinaColumn], [TrinaColumnGroup] of [TrinaRow]
/// or render only the widgets displayed according to the screen width.
class TrinaVisibilityLayout extends RenderObjectWidget
    implements MultiChildRenderObjectWidget {
  const TrinaVisibilityLayout({
    super.key,
    required this.children,
    required this.delegate,
    required this.scrollController,
    this.initialViewportDimension = 1920,
  });

  @override
  final List<TrinaVisibilityLayoutId> children;

  final MultiChildLayoutDelegate delegate;

  final ScrollController scrollController;

  /// When the viewportDimension of scrollPosition cannot be obtained in the first build stage,
  /// it is used instead of viewportDimension of scroll.
  final double initialViewportDimension;

  @override
  TrinaVisibilityLayoutRenderObjectElement createElement() =>
      TrinaVisibilityLayoutRenderObjectElement(
        widget: this,
        scrollController: scrollController,
        initialViewportDimension: initialViewportDimension,
      );

  @override
  RenderCustomMultiChildLayoutBox createRenderObject(BuildContext context) {
    return _RenderGlidingLayoutBox(delegate: delegate);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderCustomMultiChildLayoutBox renderObject,
  ) {
    renderObject.delegate = delegate;
  }
}

/// Lays out like [RenderCustomMultiChildLayoutBox], and when its children
/// change order it paints them gliding from their old place to the new one.
///
/// Only the painting glides. Layout and hit testing use the new place at once.
///
/// Children are followed by their [LayoutId.id], because the render objects
/// keep their slot and take the id of whatever is laid out there.
class _RenderGlidingLayoutBox extends RenderCustomMultiChildLayoutBox {
  _RenderGlidingLayoutBox({required super.delegate});

  static const Duration _duration = Duration(milliseconds: 200);

  static const Curve _curve = Curves.easeOutCubic;

  /// Where each child was placed by the last layout.
  Map<Object, double> _dx = {};

  /// How far from its place each child is painted when the glide starts.
  Map<Object, double> _startShift = {};

  Ticker? _ticker;

  double _progress = 1;

  double _shift(Object? id) {
    return (_startShift[id] ?? 0) * (1 - _curve.transform(_progress));
  }

  /// Whether two children that were side by side one way are now the other
  /// way round. Resizing, hiding or adding children never does that.
  bool _reordered(Map<Object, double> oldDx) {
    Object? previous;

    for (final id in _dx.keys) {
      if (!oldDx.containsKey(id)) {
        continue;
      }
      if (previous != null &&
          (oldDx[id]! - oldDx[previous]!) * (_dx[id]! - _dx[previous]!) < 0) {
        return true;
      }
      previous = id;
    }

    return false;
  }

  void _tick(Duration elapsed) {
    _progress = (elapsed.inMicroseconds / _duration.inMicroseconds).clamp(0, 1);

    if (_progress == 1) {
      _ticker!.stop();
      _startShift = {};
    }

    markNeedsPaint();
  }

  @override
  void performLayout() {
    final oldDx = _dx;

    super.performLayout();

    _dx = {};
    for (RenderBox? child = firstChild; child != null;) {
      final parentData = child.parentData! as MultiChildLayoutParentData;
      _dx[parentData.id!] = parentData.offset.dx;
      child = parentData.nextSibling;
    }

    if (!_reordered(oldDx)) {
      return;
    }

    // A glide that is still running carries on from where it is painted.
    _startShift = {
      for (final MapEntry(key: id, value: dx) in _dx.entries)
        if (oldDx[id] case final double old) id: old + _shift(id) - dx,
    };
    _progress = 0;
    _ticker ??= Ticker(_tick);
    _ticker!
      ..stop()
      ..start();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_startShift.isEmpty) {
      super.paint(context, offset);
      return;
    }

    for (RenderBox? child = firstChild; child != null;) {
      final parentData = child.parentData! as MultiChildLayoutParentData;
      context.paintChild(
        child,
        parentData.offset + offset + Offset(_shift(parentData.id), 0),
      );
      child = parentData.nextSibling;
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }
}

class TrinaVisibilityLayoutRenderObjectElement extends RenderObjectElement
    implements MultiChildRenderObjectElement {
  TrinaVisibilityLayoutRenderObjectElement({
    required TrinaVisibilityLayout widget,
    required this.scrollController,
    this.initialViewportDimension = 1920,
  }) : assert(!debugChildrenHaveDuplicateKeys(widget, widget.children)),
       super(widget);

  final ScrollController scrollController;

  final double initialViewportDimension;

  @override
  ContainerRenderObjectMixin<
    RenderObject,
    ContainerParentDataMixin<RenderObject>
  >
  get renderObject {
    return super.renderObject
        as ContainerRenderObjectMixin<
          RenderObject,
          ContainerParentDataMixin<RenderObject>
        >;
  }

  @override
  @protected
  @visibleForTesting
  Iterable<Element> get children => _children.where((Element child) {
    return !_forgottenChildren.contains(child);
  });

  late List<Element> _children;

  final Set<Element> _forgottenChildren = HashSet<Element>();

  Iterable<TrinaVisibilityLayoutId> get _widgetChildren {
    return (widget as TrinaVisibilityLayout).children;
  }

  double get _visibleFirst => scrollController.offset;

  double get _visibleLast => _visibleFirst + _contentSize;

  double get _contentSize {
    return scrollController.position.hasViewportDimension == true
        ? scrollController.position.viewportDimension
        : initialViewportDimension;
  }

  double get _maxScrollExtent {
    return _maxSize - _contentSize;
  }

  double get _maxSize => _widgetChildren.isNotEmpty
      ? (_widgetChildren.last.layoutChild.startPosition +
            _widgetChildren.last.layoutChild.width)
      : 0;

  double _previousMaxScroll = 0;

  double _previousVisibleFirstX1 = 0;

  double _previousVisibleFirstX2 = 0;

  double _previousVisibleLastX1 = 0;

  double _previousVisibleLastX2 = 0;

  bool _firstVisible = true;

  void scrollListener() {
    final bool sameBoundScroll =
        _previousVisibleFirstX1 <= _visibleFirst &&
        _visibleFirst <= _previousVisibleFirstX2 &&
        _previousVisibleLastX1 <= _visibleLast &&
        _visibleLast <= _previousVisibleLastX2;

    final bool sameMaxScrollExtent =
        _previousMaxScroll == _maxScrollExtent &&
        scrollController.position.maxScrollExtent == _maxScrollExtent;

    if (sameBoundScroll && sameMaxScrollExtent) {
      return;
    }

    _previousMaxScroll = _maxScrollExtent;

    markNeedsBuild();
  }

  bool visible({
    required double startOffset,
    required TrinaVisibilityLayoutChild layoutChild,
  }) {
    return layoutChild.keepAlive ||
        (startOffset <= _visibleLast &&
            startOffset + layoutChild.width >= _visibleFirst);
  }

  void updateLastVisible({required double startOffset, required double width}) {
    if (_firstVisible) {
      _previousVisibleFirstX1 = startOffset;
      _previousVisibleFirstX2 = startOffset + width;
      _firstVisible = false;
    }

    _previousVisibleLastX1 = startOffset;
    _previousVisibleLastX2 = startOffset + width;
  }

  @override
  void performRebuild() {
    super.performRebuild();

    final visibleWidgets = <Widget>[];
    double startOffset = 0;
    _firstVisible = true;

    for (int i = 0; i < _widgetChildren.length; i += 1) {
      final child = _widgetChildren.elementAt(i);
      final layoutChild = child.layoutChild;
      final width = layoutChild.width;

      if (visible(startOffset: startOffset, layoutChild: layoutChild)) {
        visibleWidgets.add(child);
        updateLastVisible(startOffset: startOffset, width: width);
      }

      startOffset += width;
    }

    // If no widgets are visible (e.g., scroll position is beyond new content),
    // show widgets from position 0 as fallback
    if (visibleWidgets.isEmpty && _widgetChildren.isNotEmpty) {
      startOffset = 0;
      _firstVisible = true;
      for (int i = 0; i < _widgetChildren.length; i += 1) {
        final child = _widgetChildren.elementAt(i);
        final layoutChild = child.layoutChild;
        final width = layoutChild.width;

        if (startOffset <= _contentSize) {
          visibleWidgets.add(child);
          updateLastVisible(startOffset: startOffset, width: width);
        }
        startOffset += width;
      }
    }

    for (final child in _children) {
      if (child is _NullElement) {
        continue;
      }

      final layoutChild = (child.widget as TrinaVisibilityLayoutId).layoutChild;

      if (!visible(
        startOffset: layoutChild.startPosition,
        layoutChild: layoutChild,
      )) {
        deactivateChild(child);
        _forgottenChildren.add(child);
      }
    }

    _children = updateChildren(
      _children,
      visibleWidgets,
      forgottenChildren: _forgottenChildren,
    );

    _forgottenChildren.clear();
  }

  @override
  void mount(Element? parent, Object? newSlot) {
    super.mount(parent, newSlot);

    scrollController.addListener(scrollListener);

    final List<Element> children = List<Element>.filled(
      _widgetChildren.length,
      _NullElement.instance,
    );

    Element? previousChild;
    double startOffset = 0;
    _firstVisible = true;

    for (int i = 0; i < children.length; i += 1) {
      final layoutChild = _widgetChildren.elementAt(i).layoutChild;
      final width = layoutChild.width;

      if (visible(startOffset: startOffset, layoutChild: layoutChild)) {
        final Element newChild = inflateWidget(
          _widgetChildren.elementAt(i),
          IndexedSlot<Element?>(i, previousChild),
        );
        children[i] = newChild;
        previousChild = newChild;

        updateLastVisible(startOffset: startOffset, width: width);
      } else {
        _forgottenChildren.add(children[i]);
      }

      startOffset += width;
    }

    _children = children;
  }

  @override
  void unmount() {
    super.unmount();

    scrollController.removeListener(scrollListener);
  }

  @override
  void update(TrinaVisibilityLayout newWidget) {
    super.update(newWidget);

    assert(widget == newWidget);

    assert(!debugChildrenHaveDuplicateKeys(widget, _widgetChildren));

    final List<Widget> visibleWidgets = [];
    double startOffset = 0;
    _firstVisible = true;

    for (int i = 0; i < _widgetChildren.length; i += 1) {
      final layoutChild = _widgetChildren.elementAt(i).layoutChild;
      final width = layoutChild.width;

      if (visible(startOffset: startOffset, layoutChild: layoutChild)) {
        visibleWidgets.add(_widgetChildren.elementAt(i));

        updateLastVisible(startOffset: startOffset, width: width);
      }

      startOffset += width;
    }

    // If no widgets are visible (e.g., scroll position is beyond new content),
    // show widgets from position 0 as fallback
    if (visibleWidgets.isEmpty && _widgetChildren.isNotEmpty) {
      startOffset = 0;
      _firstVisible = true;
      for (int i = 0; i < _widgetChildren.length; i += 1) {
        final child = _widgetChildren.elementAt(i);
        final layoutChild = child.layoutChild;
        final width = layoutChild.width;

        if (startOffset <= _contentSize) {
          visibleWidgets.add(child);
          updateLastVisible(startOffset: startOffset, width: width);
        }
        startOffset += width;
      }
    }

    _children = updateChildren(
      _children,
      visibleWidgets,
      forgottenChildren: _forgottenChildren,
    );

    _forgottenChildren.clear();
  }

  @override
  void insertRenderObjectChild(RenderObject child, IndexedSlot<Element?> slot) {
    final ContainerRenderObjectMixin<
      RenderObject,
      ContainerParentDataMixin<RenderObject>
    >
    renderObject = this.renderObject;
    assert(renderObject.debugValidateChild(child));
    renderObject.insert(child, after: slot.value?.renderObject);
    assert(renderObject == this.renderObject);
  }

  @override
  void moveRenderObjectChild(
    RenderObject child,
    IndexedSlot<Element?> oldSlot,
    IndexedSlot<Element?> newSlot,
  ) {
    final ContainerRenderObjectMixin<
      RenderObject,
      ContainerParentDataMixin<RenderObject>
    >
    renderObject = this.renderObject;
    assert(child.parent == renderObject);
    renderObject.move(child, after: newSlot.value?.renderObject);
    assert(renderObject == this.renderObject);
  }

  @override
  void removeRenderObjectChild(RenderObject child, Object? slot) {
    final ContainerRenderObjectMixin<
      RenderObject,
      ContainerParentDataMixin<RenderObject>
    >
    renderObject = this.renderObject;
    assert(child.parent == renderObject);
    renderObject.remove(child);
    assert(renderObject == this.renderObject);
  }

  @override
  void visitChildren(ElementVisitor visitor) {
    for (final Element child in _children) {
      if (!_forgottenChildren.contains(child)) visitor(child);
    }
  }

  @override
  void forgetChild(Element child) {
    assert(_children.contains(child));
    assert(!_forgottenChildren.contains(child));
    _forgottenChildren.add(child);
    super.forgetChild(child);
  }

  @override
  Element inflateWidget(Widget newWidget, Object? newSlot) {
    final Element newChild = super.inflateWidget(newWidget, newSlot);
    assert(_debugCheckHasAssociatedRenderObject(newChild));
    return newChild;
  }

  bool _debugCheckHasAssociatedRenderObject(Element newChild) {
    assert(() {
      if (newChild.renderObject == null) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: FlutterError.fromParts(<DiagnosticsNode>[
              ErrorSummary(
                'The children of `MultiChildRenderObjectElement` must each has an associated render object.',
              ),
              ErrorHint(
                'This typically means that the `${newChild.widget}` or its children\n'
                'are not a subtype of `RenderObjectWidget`.',
              ),
              newChild.describeElement(
                'The following element does not have an associated render object',
              ),
              DiagnosticsDebugCreator(DebugCreator(newChild)),
            ]),
          ),
        );
      }
      return true;
    }());
    return true;
  }
}

class TrinaVisibilityLayoutId extends LayoutId {
  TrinaVisibilityLayoutId({
    super.key,
    required super.id,
    required TrinaVisibilityLayoutChild super.child,
  });

  TrinaVisibilityLayoutChild get layoutChild =>
      child as TrinaVisibilityLayoutChild;
}

abstract class TrinaVisibilityLayoutChild implements Widget {
  double get width;

  double get startPosition;

  bool get keepAlive => false;
}

class _NullElement extends Element {
  _NullElement() : super(const _NullWidget());

  static _NullElement instance = _NullElement();

  @override
  bool get debugDoingBuild => throw UnimplementedError();

  @override
  void performRebuild() {
    super.performRebuild();
    throw UnimplementedError();
  }
}

class _NullWidget extends Widget {
  const _NullWidget();

  @override
  Element createElement() => throw UnimplementedError();
}
