library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../injection.dart';
import 'notes_providers.dart';

final demoSeedProvider = FutureProvider<int>((ref) async {
  final startup = ref.watch(demoStartupProvider);
  final result = await startup.run();
  final written = result.getOrElse((failure) => 0);

  if (written > 0) {
    ref.invalidate(notesProvider);
    ref.invalidate(pendingIndexCountProvider);
  }
  return written;
});
