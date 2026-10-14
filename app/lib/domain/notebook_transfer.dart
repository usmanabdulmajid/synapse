library;

import 'package:synapse_core/synapse_core.dart';

import '../core/failure.dart';
import '../core/result.dart';
import 'entities.dart';
import 'notebook_file_store.dart';
import 'repositories.dart';

sealed class ExportOutcome {
  const ExportOutcome();
}

final class ExportWritten extends ExportOutcome {
  const ExportWritten({
    required this.fileName,
    required this.notes,
    required this.notebooks,
    required this.imagesNotIncluded,
  });

  final String fileName;

  final int notes;

  final int notebooks;

  final int imagesNotIncluded;

  @override
  String toString() =>
      'ExportWritten($fileName, $notes notes, $imagesNotIncluded images left '
      'behind)';
}

final class ExportCancelled extends ExportOutcome {
  const ExportCancelled();

  @override
  String toString() => 'ExportCancelled()';
}

sealed class ImportChoice {
  const ImportChoice();
}

final class ImportChosen extends ImportChoice {
  const ImportChosen({required this.fileName, required this.plan});

  final String fileName;

  final NotebookImportPlan plan;

  @override
  String toString() => 'ImportChosen($fileName, $plan)';
}

final class ImportCancelled extends ImportChoice {
  const ImportCancelled();

  @override
  String toString() => 'ImportCancelled()';
}

class ImportOutcome {
  const ImportOutcome({
    required this.added,
    required this.replaced,
    required this.unchanged,
    required this.conflictsKept,
    required this.imagesNotIncluded,
    required this.missing,
    required this.notebooks,
  });

  final int added;

  final int replaced;

  final int unchanged;

  final int conflictsKept;

  final int imagesNotIncluded;

  final List<MissingExportField> missing;

  final int notebooks;

  int get written => added + replaced;

  @override
  String toString() =>
      'ImportOutcome($added added, $replaced replaced, $unchanged unchanged, '
      '$conflictsKept kept)';
}

class NotebookTransfer {
  NotebookTransfer({
    required this.repository,
    required this.files,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final NoteRepository repository;

  final NotebookFileStore files;

  final DateTime Function() _now;

  Future<Result<ExportOutcome>> export() async {
    final notes = await repository.listNotes();
    if (notes.isErr) return Err(notes.failureOrNull!);
    final notebooks = await repository.listNotebooks();
    if (notebooks.isErr) return Err(notebooks.failureOrNull!);

    final portable = <PortableNote>[];
    for (final note in notes.valueOrNull!) {
      final tags = await repository.tagsOn(note.id);
      if (tags.isErr) return Err(tags.failureOrNull!);
      final attachments = await repository.attachmentsOn(note.id);
      if (attachments.isErr) return Err(attachments.failureOrNull!);

      final images = <PortableImage>[
        for (final attachment in attachments.valueOrNull!.showable)
          PortableImage(
            id: attachment.id,
            mimeType: attachment.mimeType,
            byteLength: attachment.byteLength,
            description: attachment.description,
          ),
      ];

      portable.add(
        PortableNote(
          id: note.id,
          title: note.title,
          body: note.body,
          createdAt: note.createdAt,
          updatedAt: note.updatedAt,
          tags: [for (final tag in tags.valueOrNull!) tag.name],
          notebookId: note.notebookId,
          images: images,
          unreadableImages: attachments.valueOrNull!.summary.unreadable,
        ),
      );
    }

    final notebook = NotebookExport(
      exportedAt: _now().toUtc(),
      notebooks: [
        for (final entry in notebooks.valueOrNull!)
          PortableNotebook(id: entry.id, name: entry.name),
      ],
      notes: portable,
    );

    final outcome = await files.writeText(
      suggestedName: suggestedExportName(_now()),
      contents: writeNotebookExport(notebook),
    );

    return switch (outcome) {
      FileWritten(:final name) => Ok(
        ExportWritten(
          fileName: name,
          notes: portable.length,
          notebooks: notebook.notebooks.length,
          imagesNotIncluded: notebook.imagesNotIncluded,
        ),
      ),
      FileWriteCancelled() => const Ok<ExportOutcome>(ExportCancelled()),
      FileWriteFailed(:final detail) => Err(NotebookTransferFailure(detail)),
    };
  }

  Future<Result<ImportChoice>> chooseImport() => _choose(files.readChosen());

  Future<Result<ImportChoice>> chooseLastExport() =>
      _choose(files.readLastExport());

  Future<Result<ImportChoice>> _choose(Future<FileReadOutcome> read) async {
    final outcome = await read;
    switch (outcome) {
      case FileReadCancelled():
        return const Ok<ImportChoice>(ImportCancelled());
      case FileReadFailed(:final detail):
        return Err(NotebookTransferFailure(detail));
      case FileChosen(:final name, :final contents):
        final parsed = readNotebookExport(contents);
        switch (parsed) {
          case UnreadableNotebookExport(:final reason):
            return Err(NotebookTransferFailure(reason));
          case ReadNotebookExport(:final export, :final missing):
            final local = await _readLocalNotes();
            if (local.isErr) return Err(local.failureOrNull!);
            return Ok(
              ImportChosen(
                fileName: name,
                plan: planNotebookImport(
                  from: export,
                  into: local.valueOrNull!,
                  missing: missing,
                ),
              ),
            );
        }
    }
  }

  Future<Result<ImportOutcome>> applyImport(
    NotebookImportPlan plan,
    Map<String, ConflictChoice> decisions,
  ) async {
    for (final notebook in plan.notebooks) {
      final saved = await repository.saveNotebook(
        id: notebook.id,
        name: notebook.name,
      );
      if (saved.isErr) return Err(saved.failureOrNull!);
    }

    final written = plan.resolve(decisions);
    final writtenIds = {for (final note in written) note.id};
    var added = 0;
    var replaced = 0;

    for (final note in written) {
      final save = await repository.saveNote(
        Note(
          id: note.id,
          title: note.title,
          body: note.body,
          createdAt: note.createdAt,
          updatedAt: note.updatedAt,
        ),
      );
      if (save.isErr) return Err(save.failureOrNull!);

      final tags = await repository.setTagsOn(note.id, note.tags);
      if (tags.isErr) return Err(tags.failureOrNull!);

      final filed = await repository.setNotebookOn(note.id, note.notebookId);
      if (filed.isErr) return Err(filed.failureOrNull!);
    }

    for (final planned in plan.notes) {
      if (!writtenIds.contains(planned.note.id)) continue;
      if (planned.status == ImportNoteStatus.added) {
        added++;
      } else {
        replaced++;
      }
    }

    return Ok(
      ImportOutcome(
        added: added,
        replaced: replaced,
        unchanged: plan.unchanged,
        conflictsKept: plan.conflicts - replaced,
        imagesNotIncluded: plan.imagesNotIncluded,
        missing: plan.missing,
        notebooks: plan.notebooks.length,
      ),
    );
  }

  Future<Result<List<PortableNote>>> _readLocalNotes() async {
    final notes = await repository.listNotes();
    if (notes.isErr) return Err(notes.failureOrNull!);

    final portable = <PortableNote>[];
    for (final note in notes.valueOrNull!) {
      final tags = await repository.tagsOn(note.id);
      if (tags.isErr) return Err(tags.failureOrNull!);
      portable.add(
        PortableNote(
          id: note.id,
          title: note.title,
          body: note.body,
          createdAt: note.createdAt,
          updatedAt: note.updatedAt,
          tags: [for (final tag in tags.valueOrNull!) tag.name],
          notebookId: note.notebookId,
        ),
      );
    }
    return Ok(portable);
  }
}

String suggestedExportName(DateTime at) =>
    'synapse-notebook-${at.toIso8601String().substring(0, 10)}.synapse.md';
