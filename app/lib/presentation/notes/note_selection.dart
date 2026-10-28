library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities.dart';
import '../notebook/note_delete.dart';
import '../notebook/notes_providers.dart';

@immutable
class NoteSelection {
  const NoteSelection({this.ids = const <String>{}, this.busy = false});

  final Set<String> ids;

  final bool busy;

  bool get isActive => ids.isNotEmpty;

  int get count => ids.length;

  bool contains(String id) => ids.contains(id);

  NoteSelection toggle(String id) {
    final next = {...ids};
    if (!next.remove(id)) next.add(id);
    return NoteSelection(ids: Set.unmodifiable(next), busy: busy);
  }

  NoteSelection select(String id) =>
      NoteSelection(ids: Set.unmodifiable({...ids, id}), busy: busy);

  NoteSelection removeAll(Iterable<String> ids) {
    final next = {...this.ids}..removeAll(ids);
    return NoteSelection(ids: Set.unmodifiable(next), busy: busy);
  }

  NoteSelection withBusy(bool busy) => NoteSelection(ids: ids, busy: busy);
}

class NoteSelectionController extends Notifier<NoteSelection> {
  @override
  NoteSelection build() => const NoteSelection();

  void select(String id) {
    if (state.contains(id)) return;
    state = state.select(id);
  }

  void toggle(String id) {
    state = state.toggle(id);
  }

  void deselect(String id) {
    if (!state.contains(id)) return;
    state = state.removeAll([id]);
  }

  void clear() {
    if (!state.isActive && !state.busy) return;
    state = const NoteSelection();
  }

  bool beginDelete() {
    if (!state.isActive || state.busy) return false;
    state = state.withBusy(true);
    return true;
  }

  void endDelete() {
    if (!state.busy) return;
    state = state.withBusy(false);
  }

  void retainOnly(Iterable<String> visible) {
    if (!state.isActive || state.busy) return;
    final keep = visible.toSet();
    final next = state.ids.where(keep.contains).toSet();
    if (next.length == state.ids.length) return;
    state = NoteSelection(ids: Set.unmodifiable(next));
  }
}

final noteSelectionProvider =
    NotifierProvider<NoteSelectionController, NoteSelection>(
      NoteSelectionController.new,
    );

Future<void> deleteSelectedNotes(BuildContext context, WidgetRef ref) async {
  final selection = ref.read(noteSelectionProvider);
  final allNotes = ref.read(notesProvider).value ?? const <Note>[];
  final selected = [
    for (final note in allNotes)
      if (selection.contains(note.id)) note,
  ];
  if (selected.isEmpty) {
    ref.read(noteSelectionProvider.notifier).clear();
    return;
  }

  final controller = ref.read(noteSelectionProvider.notifier);
  if (!controller.beginDelete()) return;

  final confirmed = await confirmNotesDeletion(context, selected);
  if (!confirmed) {
    controller.endDelete();
    return;
  }

  final notes = ref.read(notesProvider.notifier);
  final search = ref.read(searchProvider.notifier);
  var allSucceeded = true;
  for (final note in selected) {
    allSucceeded = await notes.delete(note.id) && allSucceeded;
  }

  await search.rerun();

  if (allSucceeded) {
    controller.clear();
  } else {
    controller.endDelete();
  }
}
