library;

import 'dart:convert';

import 'package:crypto/crypto.dart';

String contentHashOf(String text) =>
    sha256.convert(utf8.encode(text)).toString();

enum EmbeddingStatus { pending, embedded, failed }

class StoredChunk {
  const StoredChunk({
    required this.chunkId,
    required this.contentHash,
    required this.status,
  });

  final String chunkId;

  final String contentHash;

  final EmbeddingStatus status;

  @override
  String toString() => 'StoredChunk($chunkId, ${status.name})';
}

class DesiredChunk {
  const DesiredChunk({
    required this.chunkId,
    required this.contentHash,
    required this.text,
  });

  factory DesiredChunk.of({required String chunkId, required String text}) =>
      DesiredChunk(
        chunkId: chunkId,
        contentHash: contentHashOf(text),
        text: text,
      );

  final String chunkId;

  final String contentHash;

  final String text;

  @override
  String toString() => 'DesiredChunk($chunkId)';
}

class IndexingPlan {
  const IndexingPlan({
    required this.toEmbed,
    required this.toReuse,
    required this.toDelete,
  });

  final List<DesiredChunk> toEmbed;

  final List<String> toReuse;

  final List<String> toDelete;

  bool get isNoop => toEmbed.isEmpty && toDelete.isEmpty;

  int get embedCount => toEmbed.length;

  @override
  String toString() =>
      'IndexingPlan(embed: ${toEmbed.length}, '
      'reuse: ${toReuse.length}, delete: ${toDelete.length})';
}

class IndexingPlanner {
  const IndexingPlanner();

  IndexingPlan plan({
    required List<StoredChunk> stored,
    required List<DesiredChunk> desired,
  }) {
    final storedById = <String, StoredChunk>{};
    for (final chunk in stored) {
      if (storedById.containsKey(chunk.chunkId)) {
        throw ArgumentError('Duplicate stored chunk id "${chunk.chunkId}".');
      }
      storedById[chunk.chunkId] = chunk;
    }

    final desiredIds = <String>{};
    final toEmbed = <DesiredChunk>[];
    final toReuse = <String>[];

    for (final chunk in desired) {
      if (!desiredIds.add(chunk.chunkId)) {
        throw ArgumentError('Duplicate desired chunk id "${chunk.chunkId}".');
      }

      final existing = storedById[chunk.chunkId];
      final isCurrent =
          existing != null &&
          existing.contentHash == chunk.contentHash &&
          existing.status == EmbeddingStatus.embedded;

      if (isCurrent) {
        toReuse.add(chunk.chunkId);
      } else {
        toEmbed.add(chunk);
      }
    }

    final toDelete = <String>[
      for (final chunk in stored)
        if (!desiredIds.contains(chunk.chunkId)) chunk.chunkId,
    ];

    return IndexingPlan(toEmbed: toEmbed, toReuse: toReuse, toDelete: toDelete);
  }
}
