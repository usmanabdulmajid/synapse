library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../tokens/motion.dart';

Widget noteRemovalTransition(Animation<double> animation, Widget child) {
  final departure = CurvedAnimation(
    parent: animation,
    curve: SynapseMotion.listDeparture,
  );
  return SizeTransition(
    sizeFactor: departure,
    alignment: Alignment.topCenter,
    child: FadeTransition(opacity: departure, child: child),
  );
}

class AnimatedItemList<T> extends StatefulWidget {
  const AnimatedItemList({
    required this.items,
    required this.idOf,
    required this.itemBuilder,
    this.empty,
    this.loading,
    this.padding = EdgeInsets.zero,
    this.physics,
    super.key,
  });

  final List<T>? items;

  final Object Function(T item) idOf;

  final Widget Function(
    BuildContext context,
    T item,
    Animation<double> animation,
  )
  itemBuilder;

  final Widget? empty;

  final Widget? loading;

  final EdgeInsetsGeometry padding;

  final ScrollPhysics? physics;

  @override
  State<AnimatedItemList<T>> createState() => _AnimatedItemListState<T>();
}

class _AnimatedItemListState<T> extends State<AnimatedItemList<T>> {
  GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();

  List<T> _shown = <T>[];

  List<T>? _pendingOrder;

  int _leaving = 0;

  final Set<Timer> _settles = <Timer>{};

  @override
  void dispose() {
    for (final timer in _settles) {
      timer.cancel();
    }
    _settles.clear();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _shown = List<T>.of(widget.items ?? <T>[], growable: true);
  }

  @override
  void didUpdateWidget(covariant AnimatedItemList<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _reconcile(widget.items);
  }

  @override
  Widget build(BuildContext context) {
    if (_shown.isEmpty && _leaving == 0) {
      if (widget.items == null) {
        return widget.loading ?? const SizedBox.shrink();
      }
      return widget.empty ?? const SizedBox.shrink();
    }

    return AnimatedList(
      key: _listKey,

      initialItemCount: _shown.length,
      padding: widget.padding,
      physics: widget.physics,
      itemBuilder: (context, index, animation) {
        if (index < 0 || index >= _shown.length) {
          return const SizedBox.shrink();
        }
        return widget.itemBuilder(context, _shown[index], animation);
      },
    );
  }

  void _reconcile(List<T>? next) {
    if (next == null) return;

    final nextIds = [for (final item in next) widget.idOf(item)];
    final shownIds = [for (final item in _shown) widget.idOf(item)];
    final nextSet = nextIds.toSet();

    final leavingIndices = <int>[
      for (var i = shownIds.length - 1; i >= 0; i--)
        if (!nextSet.contains(shownIds[i])) i,
    ];
    if (leavingIndices.isNotEmpty) {
      final leaving = <T>[for (final index in leavingIndices) _shown[index]];
      for (final index in leavingIndices) {
        _shown.removeAt(index);
      }
      _leaving += leaving.length;

      final state = _listKey.currentState;
      for (var i = 0; i < leavingIndices.length; i++) {
        final index = leavingIndices[i];
        final item = leaving[i];
        state?.removeItem(
          index,
          (context, animation) => noteRemovalTransition(
            animation,

            widget.itemBuilder(context, item, animation),
          ),
          duration: SynapseMotion.listRemoval,
        );
      }
      _settle(leaving.length);
    }

    final shownAfter = [for (final item in _shown) widget.idOf(item)];
    for (var i = 0; i < next.length; i++) {
      final item = next[i];
      if (shownAfter.contains(widget.idOf(item))) continue;
      final index = i < _shown.length ? i : _shown.length;
      _shown.insert(index, item);
      _listKey.currentState?.insertItem(
        index,
        duration: SynapseMotion.listRemoval,
      );
      shownAfter.insert(index, widget.idOf(item));
    }

    final settled = [for (final item in _shown) widget.idOf(item)];
    final inOrder =
        settled.length == nextIds.length &&
        Iterable<int>.generate(nextIds.length)
            .every((i) => settled[i] == nextIds[i]);
    if (inOrder) {
      _pendingOrder = null;
      return;
    }
    if (_leaving > 0) {
      _pendingOrder = next;
      return;
    }
    _applyOrder(next);
  }

  void _applyOrder(List<T> next) {
    _pendingOrder = null;
    if (_shown.length == next.length) {
      _shown = List<T>.of(next, growable: true);
      setState(() {});
      return;
    }

    _shown = List<T>.of(next, growable: true);
    _listKey = GlobalKey<AnimatedListState>();
    setState(() {});
  }

  void _settle(int count) {
    late final Timer timer;
    timer = Timer(SynapseMotion.listRemoval, () {
      _settles.remove(timer);
      if (!mounted) return;
      setState(() => _leaving -= count);

      final pending = _pendingOrder;
      _pendingOrder = null;
      if (_leaving == 0 && pending != null) {
        final shownIds = {for (final item in _shown) widget.idOf(item)};
        final pendingIds = {for (final item in pending) widget.idOf(item)};
        final sameSet =
            shownIds.length == pendingIds.length &&
            shownIds.containsAll(pendingIds);
        if (!sameSet) _reconcile(pending);
      }
    });
    _settles.add(timer);
  }
}
