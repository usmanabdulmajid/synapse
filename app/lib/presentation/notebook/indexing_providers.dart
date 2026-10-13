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

  bool get isRunning => _running;

  void request() {
    if (_running) {
      _queued = true;
      return;
    }
    unawaited(_run());
  }

  Future<void> _run() async {
    _running = true;
    try {
      do {
        _queued = false;
        await _indexer.indexPending();
      } while (_queued);
    } finally {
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
  indexer.request();
  unawaited(() async {
    while (indexer.isRunning) {
      await Future<void>.delayed(const Duration(milliseconds: 60));
    }
    refreshPendingCount();
  }());
}
