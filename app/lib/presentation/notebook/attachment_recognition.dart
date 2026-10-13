library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

class RecognitionJobs extends Notifier<Set<String>> {
  @override
  Set<String> build() => const <String>{};

  void started(String noteId) => state = {...state, noteId};

  void finished(String noteId) => state = {...state}..remove(noteId);
}

final recognitionJobsProvider = NotifierProvider<RecognitionJobs, Set<String>>(
  RecognitionJobs.new,
);
