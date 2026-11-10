library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:auto_route/auto_route.dart';

import '../../l10n/l10n.dart';
import '../../app/back.dart';
import '../../app/destinations.dart';
import 'related_notes_region.dart';

@RoutePage()
class RelatedNotesScreen extends StatelessWidget {
  const RelatedNotesScreen({@PathParam('id') required this.noteId, super.key});

  final String noteId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrow_left),
          tooltip: context.l10n.notebookBack,
          onPressed: () => handleBack(context.router.root),
        ),

        title: Text(
          destinationTitle(
            context.l10n,
            RelatedNotesDestination(noteId: noteId),
          ),
        ),
      ),
      body: RelatedNotesRegion(noteId: noteId),
    );
  }
}
