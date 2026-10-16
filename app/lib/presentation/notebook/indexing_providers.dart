library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/indexer.dart';
import '../../injection.dart';

class BackgroundIndexer {
  BackgroundIndexer(this._indexer);

  final NoteIndexer _indexer;

  bool _running = false;
  bool _queued = false;

  List<Completer<void>> _roundWaiters = <Completer<void>>[];

  bool get isRunning => _running;

  Future<void> request() {
    if (_running) {
      _queued = true;
    } else {
      unawaited(_run());
    }
    final waiter = Completer<void>();
    _roundWaiters.add(waiter);
    return waiter.future;
  }

  Future<void> _run() async {
    _running = true;
    try {
      do {
        final waiters = _roundWaiters;
        _roundWaiters = <Completer<void>>[];
        _queued = false;

        await _indexer.indexPending();

        for (final waiter in waiters) {
          if (!waiter.isCompleted) waiter.complete();
        }
      } while (_queued);
    } finally {
      final leftover = _roundWaiters;
      _roundWaiters = <Completer<void>>[];
      for (final waiter in leftover) {
        if (!waiter.isCompleted) waiter.complete();
      }
      _running = false;
    }
  }
}

final backgroundIndexerProvider = Provider<BackgroundIndexer>((ref) {
  return BackgroundIndexer(ref.watch(noteIndexerProvider));
});

void requestReindex({
  required BackgroundIndexer indexer,
  required void Function() refreshPendingCount,
}) {
  unawaited(indexer.request().then((_) => refreshPendingCount()));
}
