// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AutoRouterGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:auto_route/auto_route.dart' as _i15;
import 'package:flutter/material.dart' as _i16;
import 'package:synapse_app/presentation/ask/ask_screen.dart' as _i3;
import 'package:synapse_app/presentation/ask/other_retrieved_notes_screen.dart'
    as _i10;
import 'package:synapse_app/presentation/editor/note_editor_screen.dart' as _i7;
import 'package:synapse_app/presentation/notebook/related_notes_screen.dart'
    as _i12;
import 'package:synapse_app/presentation/notes/notes_screen.dart' as _i9;
import 'package:synapse_app/presentation/settings/advanced_screen.dart' as _i1;
import 'package:synapse_app/presentation/settings/answer_generation_screen.dart'
    as _i2;
import 'package:synapse_app/presentation/settings/how_it_works_screen.dart'
    as _i5;
import 'package:synapse_app/presentation/settings/language_screen.dart' as _i6;
import 'package:synapse_app/presentation/settings/notebook_data_screen.dart'
    as _i8;
import 'package:synapse_app/presentation/settings/privacy_storage_screen.dart'
    as _i11;
import 'package:synapse_app/presentation/settings/search_indexing_screen.dart'
    as _i13;
import 'package:synapse_app/presentation/settings/settings_screen.dart' as _i14;
import 'package:synapse_app/presentation/shell/home_screen.dart' as _i4;

/// generated route for
/// [_i1.AdvancedDemoScreen]
class AdvancedDemoRoute extends _i15.PageRouteInfo<void> {
  const AdvancedDemoRoute({List<_i15.PageRouteInfo>? children})
    : super(AdvancedDemoRoute.name, initialChildren: children);

  static const String name = 'AdvancedDemoRoute';

  static _i15.PageInfo page = _i15.PageInfo(
    name,
    builder: (data) {
      return const _i1.AdvancedDemoScreen();
    },
  );
}

/// generated route for
/// [_i2.AnswerGenerationScreen]
class AnswerGenerationRoute extends _i15.PageRouteInfo<void> {
  const AnswerGenerationRoute({List<_i15.PageRouteInfo>? children})
    : super(AnswerGenerationRoute.name, initialChildren: children);

  static const String name = 'AnswerGenerationRoute';

  static _i15.PageInfo page = _i15.PageInfo(
    name,
    builder: (data) {
      return const _i2.AnswerGenerationScreen();
    },
  );
}

/// generated route for
/// [_i3.AskScreen]
class AskRoute extends _i15.PageRouteInfo<void> {
  const AskRoute({List<_i15.PageRouteInfo>? children})
    : super(AskRoute.name, initialChildren: children);

  static const String name = 'AskRoute';

  static _i15.PageInfo page = _i15.PageInfo(
    name,
    builder: (data) {
      return const _i3.AskScreen();
    },
  );
}

/// generated route for
/// [_i4.HomeScreen]
class HomeRoute extends _i15.PageRouteInfo<void> {
  const HomeRoute({List<_i15.PageRouteInfo>? children})
    : super(HomeRoute.name, initialChildren: children);

  static const String name = 'HomeRoute';

  static _i15.PageInfo page = _i15.PageInfo(
    name,
    builder: (data) {
      return const _i4.HomeScreen();
    },
  );
}

/// generated route for
/// [_i5.HowItWorksScreen]
class HowItWorksRoute extends _i15.PageRouteInfo<void> {
  const HowItWorksRoute({List<_i15.PageRouteInfo>? children})
    : super(HowItWorksRoute.name, initialChildren: children);

  static const String name = 'HowItWorksRoute';

  static _i15.PageInfo page = _i15.PageInfo(
    name,
    builder: (data) {
      return const _i5.HowItWorksScreen();
    },
  );
}

/// generated route for
/// [_i6.LanguageScreen]
class LanguageRoute extends _i15.PageRouteInfo<void> {
  const LanguageRoute({List<_i15.PageRouteInfo>? children})
    : super(LanguageRoute.name, initialChildren: children);

  static const String name = 'LanguageRoute';

  static _i15.PageInfo page = _i15.PageInfo(
    name,
    builder: (data) {
      return const _i6.LanguageScreen();
    },
  );
}

/// generated route for
/// [_i7.NoteEditorScreen]
class NoteEditorRoute extends _i15.PageRouteInfo<NoteEditorRouteArgs> {
  NoteEditorRoute({
    required String noteId,
    int? highlightStart,
    int? highlightEnd,
    String? highlightAttachmentId,
    _i16.Key? key,
    List<_i15.PageRouteInfo>? children,
  }) : super(
         NoteEditorRoute.name,
         args: NoteEditorRouteArgs(
           noteId: noteId,
           highlightStart: highlightStart,
           highlightEnd: highlightEnd,
           highlightAttachmentId: highlightAttachmentId,
           key: key,
         ),
         rawPathParams: {'id': noteId},
         rawQueryParams: {
           'start': highlightStart,
           'end': highlightEnd,
           'attachment': highlightAttachmentId,
         },
         initialChildren: children,
       );

  static const String name = 'NoteEditorRoute';

  static _i15.PageInfo page = _i15.PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final queryParams = data.queryParams;
      final args = data.argsAs<NoteEditorRouteArgs>(
        orElse: () => NoteEditorRouteArgs(
          noteId: pathParams.getString('id'),
          highlightStart: queryParams.optInt('start'),
          highlightEnd: queryParams.optInt('end'),
          highlightAttachmentId: queryParams.optString('attachment'),
        ),
      );
      return _i7.NoteEditorScreen(
        noteId: args.noteId,
        highlightStart: args.highlightStart,
        highlightEnd: args.highlightEnd,
        highlightAttachmentId: args.highlightAttachmentId,
        key: args.key,
      );
    },
  );
}

class NoteEditorRouteArgs {
  const NoteEditorRouteArgs({
    required this.noteId,
    this.highlightStart,
    this.highlightEnd,
    this.highlightAttachmentId,
    this.key,
  });

  final String noteId;

  final int? highlightStart;

  final int? highlightEnd;

  final String? highlightAttachmentId;

  final _i16.Key? key;

  @override
  String toString() {
    return 'NoteEditorRouteArgs{noteId: $noteId, highlightStart: $highlightStart, highlightEnd: $highlightEnd, highlightAttachmentId: $highlightAttachmentId, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! NoteEditorRouteArgs) return false;
    return noteId == other.noteId &&
        highlightStart == other.highlightStart &&
        highlightEnd == other.highlightEnd &&
        highlightAttachmentId == other.highlightAttachmentId &&
        key == other.key;
  }

  @override
  int get hashCode =>
      noteId.hashCode ^
      highlightStart.hashCode ^
      highlightEnd.hashCode ^
      highlightAttachmentId.hashCode ^
      key.hashCode;
}

/// generated route for
/// [_i8.NotebookDataScreen]
class NotebookDataRoute extends _i15.PageRouteInfo<void> {
  const NotebookDataRoute({List<_i15.PageRouteInfo>? children})
    : super(NotebookDataRoute.name, initialChildren: children);

  static const String name = 'NotebookDataRoute';

  static _i15.PageInfo page = _i15.PageInfo(
    name,
    builder: (data) {
      return const _i8.NotebookDataScreen();
    },
  );
}

/// generated route for
/// [_i9.NotesScreen]
class NotesRoute extends _i15.PageRouteInfo<void> {
  const NotesRoute({List<_i15.PageRouteInfo>? children})
    : super(NotesRoute.name, initialChildren: children);

  static const String name = 'NotesRoute';

  static _i15.PageInfo page = _i15.PageInfo(
    name,
    builder: (data) {
      return const _i9.NotesScreen();
    },
  );
}

/// generated route for
/// [_i10.OtherRetrievedNotesScreen]
class OtherRetrievedNotesRoute extends _i15.PageRouteInfo<void> {
  const OtherRetrievedNotesRoute({List<_i15.PageRouteInfo>? children})
    : super(OtherRetrievedNotesRoute.name, initialChildren: children);

  static const String name = 'OtherRetrievedNotesRoute';

  static _i15.PageInfo page = _i15.PageInfo(
    name,
    builder: (data) {
      return const _i10.OtherRetrievedNotesScreen();
    },
  );
}

/// generated route for
/// [_i11.PrivacyStorageScreen]
class PrivacyStorageRoute extends _i15.PageRouteInfo<void> {
  const PrivacyStorageRoute({List<_i15.PageRouteInfo>? children})
    : super(PrivacyStorageRoute.name, initialChildren: children);

  static const String name = 'PrivacyStorageRoute';

  static _i15.PageInfo page = _i15.PageInfo(
    name,
    builder: (data) {
      return const _i11.PrivacyStorageScreen();
    },
  );
}

/// generated route for
/// [_i12.RelatedNotesScreen]
class RelatedNotesRoute extends _i15.PageRouteInfo<RelatedNotesRouteArgs> {
  RelatedNotesRoute({
    required String noteId,
    _i16.Key? key,
    List<_i15.PageRouteInfo>? children,
  }) : super(
         RelatedNotesRoute.name,
         args: RelatedNotesRouteArgs(noteId: noteId, key: key),
         rawPathParams: {'id': noteId},
         initialChildren: children,
       );

  static const String name = 'RelatedNotesRoute';

  static _i15.PageInfo page = _i15.PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final args = data.argsAs<RelatedNotesRouteArgs>(
        orElse: () => RelatedNotesRouteArgs(noteId: pathParams.getString('id')),
      );
      return _i12.RelatedNotesScreen(noteId: args.noteId, key: args.key);
    },
  );
}

class RelatedNotesRouteArgs {
  const RelatedNotesRouteArgs({required this.noteId, this.key});

  final String noteId;

  final _i16.Key? key;

  @override
  String toString() {
    return 'RelatedNotesRouteArgs{noteId: $noteId, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! RelatedNotesRouteArgs) return false;
    return noteId == other.noteId && key == other.key;
  }

  @override
  int get hashCode => noteId.hashCode ^ key.hashCode;
}

/// generated route for
/// [_i13.SearchIndexingScreen]
class SearchIndexingRoute extends _i15.PageRouteInfo<void> {
  const SearchIndexingRoute({List<_i15.PageRouteInfo>? children})
    : super(SearchIndexingRoute.name, initialChildren: children);

  static const String name = 'SearchIndexingRoute';

  static _i15.PageInfo page = _i15.PageInfo(
    name,
    builder: (data) {
      return const _i13.SearchIndexingScreen();
    },
  );
}

/// generated route for
/// [_i14.SettingsScreen]
class SettingsRoute extends _i15.PageRouteInfo<void> {
  const SettingsRoute({List<_i15.PageRouteInfo>? children})
    : super(SettingsRoute.name, initialChildren: children);

  static const String name = 'SettingsRoute';

  static _i15.PageInfo page = _i15.PageInfo(
    name,
    builder: (data) {
      return const _i14.SettingsScreen();
    },
  );
}
