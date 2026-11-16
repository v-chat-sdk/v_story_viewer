import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 3D Cube page view transition for story groups.
/// Falls back to a standard PageView for vertical scrolling.
class CubePageView extends StatefulWidget {
  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final PageController? controller;
  final Axis scrollDirection;
  final bool enableCubeTransition;
  final bool animateTransitions;
  final void Function(int index)? onPageChanged;
  final void Function()? onDragStart;
  final void Function()? onDragEnd;
  final void Function()? onDragCancel;
  const CubePageView({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.controller,
    this.scrollDirection = Axis.horizontal,
    this.enableCubeTransition = true,
    this.animateTransitions = true,
    this.onPageChanged,
    this.onDragStart,
    this.onDragEnd,
    this.onDragCancel,
  });
  @override
  State<CubePageView> createState() => _CubePageViewState();
}

class _CubePageViewState extends State<CubePageView> {
  late PageController _controller;
  late double _currentPage;
  bool _isDragging = false;
  double _dragDistance = 0;
  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? PageController();
    _currentPage = _controller.initialPage.toDouble();
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller.removeListener(_onScroll);
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _onScroll() {
    setState(() {
      _currentPage = _controller.page ?? 0;
    });
  }

  void _startInstantDrag(DragStartDetails details) {
    _isDragging = true;
    _dragDistance = 0;
    widget.onDragStart?.call();
  }

  void _updateInstantDrag(DragUpdateDetails details) {
    _dragDistance += details.primaryDelta ?? 0;
  }

  void _endInstantDrag(DragEndDetails details) {
    if (!_isDragging) return;
    if (widget.itemCount == 0 || !_controller.hasClients) {
      _cancelInstantDrag();
      return;
    }
    _isDragging = false;
    final velocity = details.primaryVelocity ?? 0;
    final current = _controller.page?.round() ?? _controller.initialPage;
    var target = current;
    if (_dragDistance.abs() >= 40 || velocity.abs() >= 300) {
      final motion = velocity.abs() >= 300 ? velocity : _dragDistance;
      final reversed =
          widget.scrollDirection == Axis.horizontal &&
          Directionality.of(context) == TextDirection.rtl;
      final forward = reversed ? motion > 0 : motion < 0;
      target = (current + (forward ? 1 : -1)).clamp(0, widget.itemCount - 1);
    }
    _dragDistance = 0;
    if (target != current) {
      _controller.jumpToPage(target);
      widget.onDragEnd?.call();
    } else {
      widget.onDragCancel?.call();
    }
  }

  void _cancelInstantDrag() {
    if (!_isDragging) return;
    _isDragging = false;
    _dragDistance = 0;
    widget.onDragCancel?.call();
  }

  @override
  Widget build(BuildContext context) {
    final pager = PageView.builder(
      controller: _controller,
      scrollDirection: widget.scrollDirection,
      itemCount: widget.itemCount,
      physics: widget.animateTransitions
          ? const BouncingScrollPhysics()
          : const NeverScrollableScrollPhysics(),
      onPageChanged: widget.onPageChanged,
      itemBuilder: (context, index) {
        final child = widget.itemBuilder(context, index);
        if (!widget.animateTransitions ||
            widget.scrollDirection == Axis.vertical ||
            !widget.enableCubeTransition) {
          return child;
        }
        final diff = index - _currentPage;
        return _buildCubePage(child: child, index: index, diff: diff);
      },
    );
    if (!widget.animateTransitions) {
      final horizontal = widget.scrollDirection == Axis.horizontal;
      return Listener(
        onPointerCancel: (_) => _cancelInstantDrag(),
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: horizontal ? _startInstantDrag : null,
          onHorizontalDragUpdate: horizontal ? _updateInstantDrag : null,
          onHorizontalDragEnd: horizontal ? _endInstantDrag : null,
          onHorizontalDragCancel: horizontal ? _cancelInstantDrag : null,
          onVerticalDragStart: horizontal ? null : _startInstantDrag,
          onVerticalDragUpdate: horizontal ? null : _updateInstantDrag,
          onVerticalDragEnd: horizontal ? null : _endInstantDrag,
          onVerticalDragCancel: horizontal ? null : _cancelInstantDrag,
          child: pager,
        ),
      );
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollStartNotification) {
          if (!_isDragging) {
            _isDragging = true;
            widget.onDragStart?.call();
          }
        } else if (notification is ScrollEndNotification) {
          if (_isDragging) {
            _isDragging = false;
            final page = _controller.page?.round() ?? 0;
            if (page == _controller.initialPage) {
              widget.onDragCancel?.call();
            } else {
              widget.onDragEnd?.call();
            }
          }
        }
        return false;
      },
      child: pager,
    );
  }

  Widget _buildCubePage({
    required Widget child,
    required int index,
    required double diff,
  }) {
    // No transformation when page is fully visible
    if (diff.abs() < 0.001) {
      return child;
    }
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final rotationY = diff * (isRtl ? 90 : -90) * math.pi / 180;
    final alignment = diff > 0
        ? (isRtl ? Alignment.centerLeft : Alignment.centerRight)
        : (isRtl ? Alignment.centerRight : Alignment.centerLeft);
    return Transform(
      alignment: alignment,
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.001) // Perspective
        ..rotateY(rotationY),
      child: RepaintBoundary(child: child),
    );
  }
}
