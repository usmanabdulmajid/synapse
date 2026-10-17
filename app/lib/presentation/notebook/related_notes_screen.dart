library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';

import '../../app/destinations.dart';
import '../../design/design.dart';
import 'related_notes_region.dart';

class RelatedNotesScreen extends StatelessWidget {
  const RelatedNotesScreen({required this.noteId, super.key});

  final String noteId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrow_left),
          tooltip: 'Back',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(defaultLocation);
            }
          },
        ),

        title: Text(RelatedNotesDestination(noteId: noteId).displayTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          SynapseSpacing.lg,
          SynapseSpacing.lg,
          SynapseSpacing.lg,
          SynapseSpacing.xxl,
        ),
        children: [RelatedNotesRegion(noteId: noteId)],
      ),
    );
  }
}
