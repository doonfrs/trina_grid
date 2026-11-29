import 'dart:async';
import 'package:flutter/material.dart';
import 'package:trina_grid/trina_grid.dart';

// A simple constant to determine if we are in a test environment
// Use a function that returns true if Flutter's testing flag is set
// This avoids directly importing flutter_test which would create a circular dependency
bool get _isTestEnvironment =>
    WidgetsBinding.instance.toString().contains('TestWidgetsFlutterBinding');

// Mirror the clamp used by the rendered thumb so position, hit-testing and
// drag math all share the same effective size as the visible rectangle.
double _effectiveThumbExtent(double proportional, double track, double minLen) {
  if (proportional.isNaN) return track;
  final double effectiveMin = minLen > track ? track : minLen;
  return proportional.clamp(effectiveMin, track);
}

class TrinaHorizontalScrollBar extends StatefulWidget {
  const TrinaHorizontalScrollBar({
    super.key,
    required this.stateManager,
    required this.horizontalScrollExtentNotifier,
    required this.horizontalViewportExtentNotifier,
    required this.horizontalScrollOffsetNotifier,
    required this.context,
    required this.width,
  });

  final TrinaGridStateManager stateManager;
  final ValueNotifier<double> horizontalScrollExtentNotifier;
  final ValueNotifier<double> horizontalViewportExtentNotifier;
  final ValueNotifier<double> horizontalScrollOffsetNotifier;
  final BuildContext context;
  final double width;

  @override
  State<TrinaHorizontalScrollBar> createState() =>
      _TrinaHorizontalScrollBarState();
}

class _TrinaHorizontalScrollBarState extends State<TrinaHorizontalScrollBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late CurvedAnimation _fadeAnimation;
  bool _hovering = false;
  bool _isDragging = false;
  bool _isThumbHovered = false;

  // Track the last scroll position to detect scrolling
  double _lastScrollOffset = 0;

  // Timer for hiding scrollbar
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();

    // Create a fade animation controller
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );

    // Initialize the fade controller based on isAlwaysShown setting
    if (widget.stateManager.configuration.scrollbar.isAlwaysShown) {
      _fadeController.value = 1.0;
    } else {
      _fadeController.value = 0.0;
    }

    // Listen for scroll changes to show the scrollbar temporarily
    widget.horizontalScrollOffsetNotifier.addListener(_handleScrollChange);

    // Listen to stateManager for configuration changes
    widget.stateManager.addListener(_handleConfigChange);
  }

  void _handleConfigChange() {
    // Check configuration changes, specifically scrollbar settings
    final scrollConfig = widget.stateManager.configuration.scrollbar;
    if (scrollConfig.isAlwaysShown && scrollConfig.thumbVisible) {
      // Always show the scrollbar
      _fadeController.animateTo(1.0);
    } else if (!scrollConfig.thumbVisible) {
      // Hide scrollbar if thumbVisible is false
      _fadeController.animateTo(0.0);
    } else if (!scrollConfig.isAlwaysShown) {
      // Hide scrollbar if not always shown and not actively scrolling/hovering
      if (!_hovering && !_isDragging) {
        _fadeController.animateTo(0.0);
      }
    }
  }

  @override
  void didUpdateWidget(TrinaHorizontalScrollBar oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Get old and new configurations
    final oldConfig = oldWidget.stateManager.configuration.scrollbar;
    final newConfig = widget.stateManager.configuration.scrollbar;

    // Check for changes in visibility settings
    if (oldConfig.isAlwaysShown != newConfig.isAlwaysShown ||
        oldConfig.thumbVisible != newConfig.thumbVisible) {
      // When isAlwaysShown or thumbVisible changes
      if (newConfig.isAlwaysShown && newConfig.thumbVisible) {
        // Always show the scrollbar
        _fadeController.animateTo(1.0);
      } else if (!newConfig.thumbVisible) {
        // Hide scrollbar if thumbVisible is false
        _fadeController.animateTo(0.0);
      } else if (!newConfig.isAlwaysShown) {
        // Hide scrollbar if not always shown and not actively scrolling/hovering
        if (!_hovering && !_isDragging) {
          _fadeController.animateTo(0.0);
        }
      }
    }
  }

  void _handleScrollChange() {
    final scrollConfig = widget.stateManager.configuration.scrollbar;
    final currentOffset = widget.horizontalScrollOffsetNotifier.value;

    // If not set to always shown and we detect scrolling
    if (!scrollConfig.isAlwaysShown && currentOffset != _lastScrollOffset) {
      _showScrollbar();
      _lastScrollOffset = currentOffset;
    }
  }

  void _showScrollbar() {
    _fadeController.forward();

    // Cancel any existing timer
    _hideTimer?.cancel();

    // If not hovering or dragging, hide after delay
    if (!widget.stateManager.configuration.scrollbar.isAlwaysShown &&
        !_hovering &&
        !_isDragging) {
      // Use a shorter duration in tests to avoid lingering timers
      final duration = Duration(milliseconds: _isTestEnvironment ? 300 : 3000);

      _hideTimer = Timer(duration, () {
        if (!_hovering && !_isDragging && mounted) {
          _fadeController.reverse();
        }
      });
    }
  }

  @override
  void dispose() {
    widget.horizontalScrollOffsetNotifier.removeListener(_handleScrollChange);
    widget.stateManager.removeListener(_handleConfigChange);

    // Cancel any pending timer
    _hideTimer?.cancel();
    _hideTimer = null;

    _fadeAnimation.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scrollConfig = widget.stateManager.configuration.scrollbar;

    return MouseRegion(
      onEnter: (_) {
        setState(() {
          _hovering = true;
          if (!scrollConfig.isAlwaysShown) {
            _fadeController.forward();
          }
        });
      },
      onExit: (_) {
        setState(() {
          _hovering = false;
          _isThumbHovered = false;
          if (!scrollConfig.isAlwaysShown && !_isDragging) {
            _fadeController.reverse();
          }
        });
      },
      child: GestureDetector(
        onTapUp: (details) {
          // Handle clicks on the track to jump to that position
          final scrollController =
              widget.stateManager.scroll.bodyRowsHorizontal;
          if (scrollController == null) return;

          final scrollExtent = widget.horizontalScrollExtentNotifier.value;
          final viewportExtent = widget.horizontalViewportExtentNotifier.value;

          if (scrollExtent <= 0) return;

          final double thumbWidth = _effectiveThumbExtent(
            (viewportExtent / (viewportExtent + scrollExtent)) * widget.width,
            widget.width,
            scrollConfig.minThumbLength,
          );

          // Get the local X position of the tap
          final tapX = details.localPosition.dx;

          // For RTL, we need to adjust the tap position
          final adjustedTapX = widget.stateManager.isRTL
              ? widget.width - tapX
              : tapX;

          // Calculate the scroll position where the center of the thumb should be at tapX
          // thumbPosition = (scrollOffset / scrollExtent) * (widget.width - thumbWidth)
          // Solving for scrollOffset when thumbPosition + thumbWidth/2 = tapX:
          final targetThumbPosition = adjustedTapX - (thumbWidth / 2);
          final newScrollOffset =
              (targetThumbPosition / (widget.width - thumbWidth)) *
              scrollExtent;

          // Clamp to valid range
          final clampedOffset = newScrollOffset.clamp(
            0.0,
            scrollController.position.maxScrollExtent,
          );

          // Use animateTo for smooth scrolling instead of jumpTo
          scrollController.animateTo(
            clampedOffset,
            duration: scrollConfig.trackClickDuration,
            curve: scrollConfig.trackClickCurve,
          );
        },
        onPanDown: (_) {
          setState(() {
            _isDragging = true;
          });
        },
        onPanEnd: (_) {
          setState(() {
            _isDragging = false;
            if (!scrollConfig.isAlwaysShown && !_hovering) {
              _fadeController.reverse();
            }
          });
        },
        onPanCancel: () {
          setState(() {
            _isDragging = false;
            if (!scrollConfig.isAlwaysShown && !_hovering) {
              _fadeController.reverse();
            }
          });
        },
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ValueListenableBuilder<double>(
            valueListenable: widget.horizontalScrollExtentNotifier,
            builder: (context, scrollExtent, _) {
              if (scrollExtent <= 0) {
                // Keep the same footprint as the overflowing branch below.
                //
                // This strip is a sibling of the rows viewport, so its height is
                // subtracted from the vertical scroll extent. Changing it with
                // the overflow state would shift the body by 4px whenever a
                // column resize crosses the overflow threshold, and would make
                // the body's maxScrollExtent differ from the frozen rows lists
                // that share its vertical scroll controller group.
                return SizedBox(height: scrollConfig.effectiveThickness);
              }

              return ValueListenableBuilder<double>(
                valueListenable: widget.horizontalViewportExtentNotifier,
                builder: (context, viewportExtent, _) {
                  final double thumbWidth = _effectiveThumbExtent(
                    (viewportExtent / (viewportExtent + scrollExtent)) *
                        widget.width,
                    widget.width,
                    scrollConfig.minThumbLength,
                  );

                  return ValueListenableBuilder<double>(
                    valueListenable: widget.horizontalScrollOffsetNotifier,
                    builder: (context, scrollOffset, _) {
                      final double thumbPosition =
                          (scrollOffset / scrollExtent) *
                          (widget.width - thumbWidth);

                      // For RTL languages, we need to flip the thumb position calculation
                      final double adjustedThumbPosition =
                          widget.stateManager.isRTL
                          ? widget.width - thumbWidth - thumbPosition
                          : thumbPosition;

                      return SizedBox(
                        width: widget.width,
                        height: scrollConfig.effectiveThickness,
                        child: Stack(
                          children: [
                            // Track
                            if (scrollConfig.showTrack)
                              Container(
                                height: scrollConfig.thickness,
                                margin: const EdgeInsets.symmetric(vertical: 2),
                                decoration: BoxDecoration(
                                  color: _hovering
                                      ? scrollConfig.effectiveTrackHoverColor
                                      : scrollConfig.effectiveTrackColor,
                                  borderRadius: BorderRadius.circular(
                                    scrollConfig.effectiveRadius,
                                  ),
                                ),
                              ),
                            // Thumb
                            if (scrollConfig.thumbVisible)
                              Positioned(
                                left: adjustedThumbPosition.isNaN
                                    ? 0
                                    : adjustedThumbPosition,
                                width: thumbWidth,
                                height: scrollConfig.thickness,
                                top: 2,
                                child: MouseRegion(
                                  cursor: SystemMouseCursors.grab,
                                  onEnter: (_) {
                                    if (!_isThumbHovered) {
                                      setState(() {
                                        _isThumbHovered = true;
                                      });
                                    }
                                  },
                                  onExit: (_) {
                                    if (_isThumbHovered) {
                                      setState(() {
                                        _isThumbHovered = false;
                                      });
                                    }
                                  },
                                  child: GestureDetector(
                                    onHorizontalDragStart:
                                        scrollConfig.isDraggable
                                        ? (details) {
                                            setState(() {
                                              _isDragging = true;
                                            });
                                          }
                                        : null,
                                    onHorizontalDragUpdate:
                                        scrollConfig.isDraggable
                                        ? (details) {
                                            // Direct thumb manipulation approach.
                                            // In RTL, the visual thumb position is
                                            // mirrored (width - thumb - position),
                                            // so a physical drag-right must
                                            // *decrease* the underlying scroll
                                            // offset to keep the thumb tracking
                                            // the finger.
                                            final double dragDelta =
                                                widget.stateManager.isRTL
                                                ? -details.delta.dx
                                                : details.delta.dx;

                                            // Calculate how much to scroll based on thumb movement
                                            // The available space for the thumb to move is (widget.width - thumbWidth)
                                            // The total scrollable content is scrollExtent
                                            final double scrollableRatio =
                                                scrollExtent /
                                                (widget.width - thumbWidth);
                                            final double scrollDelta =
                                                dragDelta * scrollableRatio;

                                            // Get the scroll controller
                                            final scrollController = widget
                                                .stateManager
                                                .scroll
                                                .bodyRowsHorizontal;
                                            if (scrollController != null &&
                                                scrollController.hasClients) {
                                              // Apply the scroll by adding delta to current position
                                              final currentOffset =
                                                  scrollController.offset;
                                              final newOffset =
                                                  (currentOffset + scrollDelta)
                                                      .clamp(
                                                        0.0,
                                                        scrollController
                                                            .position
                                                            .maxScrollExtent,
                                                      );

                                              // Use jumpTo for immediate response during drag
                                              scrollController.jumpTo(
                                                newOffset,
                                              );
                                            }
                                          }
                                        : null,
                                    onHorizontalDragEnd:
                                        scrollConfig.isDraggable
                                        ? (_) {
                                            setState(() {
                                              _isDragging = false;
                                              if (!scrollConfig.isAlwaysShown &&
                                                  !_hovering) {
                                                _fadeController.reverse();
                                              }
                                            });
                                          }
                                        : null,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: _isThumbHovered || _isDragging
                                            ? scrollConfig
                                                  .effectiveThumbHoverColor
                                            : scrollConfig.effectiveThumbColor,
                                        borderRadius: BorderRadius.circular(
                                          scrollConfig.effectiveRadius,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
