library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/destinations.dart';
import '../../core/note_body_projection.dart';
import '../../core/failure.dart';
import '../../design/design.dart';
import '../../domain/entities.dart';
import '../../injection.dart';
import '../notebook/indexing_providers.dart';
import '../notebook/library_providers.dart';
import '../notebook/note_attachments.dart';
import '../notebook/note_library.dart';
import '../notebook/note_tag_picker.dart';
import '../notebook/notes_providers.dart';
import '../notebook/save_failure_notice.dart';
import '../notebook/related_notes_region.dart';
import '../notes/note_delete.dart';
import 'note_editing_toolbar.dart';
import 'note_inline_image.dart';

const Key noteBodyField = Key('note-body');

const double _stackBelowScale = 1.3;

const Key saveStatusNotice = Key('note-save-status');

sealed class SaveOutcome {
  const factory SaveOutcome.saved() = NoteSaved;

  const factory SaveOutcome.failed(String reason) = NoteSaveFailed;

  const factory SaveOutcome.nothingToSave() = NothingToSave;
}

class NoteSaved implements SaveOutcome {
  const NoteSaved();
}

class NoteSaveFailed implements SaveOutcome {
  const NoteSaveFailed(this.reason);

  final String reason;
}

class NothingToSave implements SaveOutcome {
  const NothingToSave();
}

String saveStatusMessage(SaveOutcome outcome) => switch (outcome) {
  NoteSaved() => 'Saved to your notebook.',
  NoteSaveFailed() =>
    'Your note could not be saved. Your text is still here — try again.',
  NothingToSave() => '',
};

bool saveStatusIsSuccess(SaveOutcome outcome) => outcome is NoteSaved;

bool saveStatusAllowsLeaving(SaveOutcome outcome) => outcome is! NoteSaveFailed;

NoticeTone saveStatusTone(SaveOutcome outcome) =>
    saveStatusIsSuccess(outcome) ? NoticeTone.success : NoticeTone.error;

enum _NoteMenuAction { read, edit, delete }

class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({
    required this.noteId,
    this.highlightStart,
    this.highlightEnd,
    super.key,
  });

  final String noteId;

  final int? highlightStart;

  final int? highlightEnd;

  static bool isNew(String noteId) => noteId == newNoteSegment;

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

enum _LoadState { loading, ready, missing, failed }

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  late final TextEditingController _title;
  final TextEditingController _body = TextEditingController();

  final GlobalKey<_EditorBodyState> _bodyStateKey =
      GlobalKey<_EditorBodyState>();

  EditorBody? _editorBody;

  Timer? _debounce;
  Note? _note;
  _LoadState _state = _LoadState.loading;
  String _failureMessage = '';

  String _inlineImageFailure = '';

  bool _reading = false;

  SaveOutcome? _saveNotice;

  bool _showsEscapingHint = true;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController();
    _title.addListener(_scheduleSave);
    _body.addListener(_scheduleSave);
    unawaited(_load());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _title.dispose();
    _body.dispose();
    _editorBody?.dispose();
    super.dispose();
  }

  @override
  void deactivate() {
    _debounce?.cancel();
    unawaited(_flushOnLeave());
    super.deactivate();
  }

  Future<void> _flushOnLeave() async {
    final noteId = _note?.id;
    if (noteId == null) return;

    final SaveFailureNotice recorder;
    try {
      recorder = ref.read(saveFailureNoticeProvider.notifier);
    } on Object {
      return;
    }
    SaveOutcome outcome;
    try {
      outcome = await _write();
    } on Object {
      outcome = const SaveOutcome.failed('the write did not complete');
    }
    try {
      switch (outcome) {
        case NoteSaveFailed(:final reason):
          recorder.reportFailure(noteId: noteId, reason: reason);
        case NoteSaved():
          recorder.clear();
        case NothingToSave():
          break;
      }
    } on Object {}
  }

  @override
  void didUpdateWidget(NoteEditorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.noteId == widget.noteId) return;

    _state = _LoadState.loading;
    unawaited(_reload());
  }

  Future<void> _reload() async {
    _debounce?.cancel();
    await _save();
    if (!mounted) return;
    _note = null;
    await _load();
  }

  Future<void> _load() async {
    if (NoteEditorScreen.isNew(widget.noteId)) {
      await _create();
      return;
    }
    final result = await ref
        .read(noteRepositoryProvider)
        .getNote(widget.noteId);
    if (!mounted) return;

    if (result.failureOrNull case final NoteNotFoundFailure _) {
      setState(() => _state = _LoadState.missing);
      return;
    }
    if (result.failureOrNull case final failure?) {
      _fail(failure.userMessage);
      return;
    }
    final note = result.valueOrNull;
    if (note == null) {
      setState(() => _state = _LoadState.missing);
      return;
    }
    _adopt(note);
  }

  Future<void> _create() async {
    final note = await ref.read(notesProvider.notifier).createNote();
    if (!mounted) return;

    context.pushReplacement(NoteDestination(id: note.id).location);
  }

  void _adopt(Note note) {
    _note = note;

    ref.read(saveFailureNoticeProvider.notifier).clear();
    _title.text = note.title;
    _editorBody?.dispose();
    final editorBody = EditorBody.open(note.body);
    _editorBody = editorBody;
    _body.text = note.body;

    if (editorBody is RichTextBody) {
      editorBody.controller.addListener(_scheduleSave);
    }
    _selectCitedSpan();
    setState(() => _state = _LoadState.ready);
  }

  String get _bodyText => switch (_editorBody) {
    final RichTextBody rich => rich.markdown(),
    _ => _body.text,
  };

  void _selectCitedSpan() {
    final start = widget.highlightStart;
    final end = widget.highlightEnd;
    if (start == null || end == null) return;
    final editorBody = _editorBody;
    if (editorBody is RichTextBody) {
      final length = editorBody.controller.document.length - 1;
      editorBody.controller.updateSelection(
        TextSelection(
          baseOffset: start.clamp(0, length),
          extentOffset: end.clamp(0, length),
        ),
        quill.ChangeSource.local,
      );
      return;
    }
    final length = _body.text.length;
    _body.selection = TextSelection(
      baseOffset: start.clamp(0, length),
      extentOffset: end.clamp(0, length),
    );
  }

  void _fail(String message) {
    setState(() {
      _failureMessage = message;
      _state = _LoadState.failed;
    });
  }

  void _scheduleSave() {
    if (_state != _LoadState.ready) return;
    _debounce?.cancel();

    if (_saveNotice != null) setState(() => _saveNotice = null);
    _debounce = Timer(const Duration(milliseconds: 600), _save);
  }

  Future<void> _toggleReading() async {
    if (_reading) {
      setState(() => _reading = false);
      return;
    }
    _debounce?.cancel();
    await _save();
    if (!mounted) return;
    setState(() => _reading = true);
  }

  Future<SaveOutcome> _save() async {
    final outcome = await _write();
    final noteId = _note?.id;
    if (mounted) {
      setState(() => _saveNotice = outcome);
      if (noteId != null && outcome is NoteSaved) {
        ref.read(saveFailureNoticeProvider.notifier).clear();
      }
    }
    return outcome;
  }

  Future<SaveOutcome> _write() async {
    final note = _note;
    if (note == null) return const SaveOutcome.nothingToSave();

    final body = _bodyText;
    if (note.title == _title.text && note.body == body) {
      return const SaveOutcome.nothingToSave();
    }

    final container = ref.container;
    final updated = Note(
      id: note.id,
      title: _title.text,
      body: body,
      updatedAt: DateTime.now(),
      createdAt: note.createdAt,
    );
    final result = await container
        .read(noteRepositoryProvider)
        .saveNote(updated);
    if (result.failureOrNull case final failure?) {
      return SaveOutcome.failed(failure.userMessage);
    }
    _note = updated;

    requestReindex(
      indexer: container.read(backgroundIndexerProvider),
      refreshPendingCount: () =>
          container.invalidate(pendingIndexCountProvider),
    );

    await container.read(notesProvider.notifier).reload();
    return const SaveOutcome.saved();
  }

  Future<void> _saveAndClose() async {
    _debounce?.cancel();
    final outcome = await _save();
    if (!mounted) return;
    if (saveStatusAllowsLeaving(outcome)) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(const NotesListDestination().location);
      }
      return;
    }
  }

  Future<void> _delete() async {
    final note = _note;
    if (note == null) return;
    final confirmed = await confirmNoteDeletion(context, note);
    if (!confirmed || !mounted) return;
    _debounce?.cancel();
    await ref.read(notesProvider.notifier).delete(note.id);
    if (!mounted) return;
    context.go(const NotesListDestination().location);
  }

  void _onMenuAction(_NoteMenuAction action) {
    switch (action) {
      case _NoteMenuAction.read:
      case _NoteMenuAction.edit:
        unawaited(_toggleReading());
      case _NoteMenuAction.delete:
        unawaited(_delete());
    }
  }

  Future<void> _attachImage() async {
    final body = _bodyStateKey.currentState;
    final editorBody = _editorBody;
    if (body == null || editorBody is! RichTextBody) return;
    final captured = body.captureSelection();
    final outcome = await ref
        .read(attachmentActionsProvider)
        .attach(widget.noteId);
    if (!mounted) return;
    if (outcome.attachmentId case final id?) {
      final current = _bodyStateKey.currentState;
      if (!identical(current, body)) return;

      insertImageMarker(editorBody.controller, captured?.extentOffset ?? 0, id);
    }

    setState(() => _inlineImageFailure = outcome.failure?.userMessage ?? '');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: Center(
          child: SizedBox(
            width: SynapseSizing.tapTargetMin,
            height: SynapseSizing.tapTargetMin,
            child: IconButton(
              icon: const Icon(LucideIcons.arrow_left),
              tooltip: 'Close note',
              onPressed: _saveAndClose,
            ),
          ),
        ),

        actions: [
          if (_state == _LoadState.ready)
            SizedBox(
              width: SynapseSizing.tapTargetMin,
              height: SynapseSizing.tapTargetMin,
              child: PopupMenuButton<_NoteMenuAction>(
                icon: const Icon(LucideIcons.ellipsis_vertical),

                tooltip: 'More note actions',
                onSelected: _onMenuAction,
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: _reading
                        ? _NoteMenuAction.edit
                        : _NoteMenuAction.read,
                    child: Text(_reading ? 'Edit note' : 'Read note'),
                  ),

                  const PopupMenuItem(
                    value: _NoteMenuAction.delete,
                    child: Text('Delete note'),
                  ),
                ],
              ),
            ),
        ],
      ),
      body: switch (_state) {
        _LoadState.loading => const Center(child: CircularProgressIndicator()),
        _LoadState.missing => const _EditorMessage(
          icon: LucideIcons.search_x,
          title: 'Note not found',
          message:
              'This note is not in your notebook. It may have been deleted, or '
              'the link may be out of date.',
        ),
        _LoadState.failed => _EditorMessage(
          icon: LucideIcons.circle_alert,
          title: 'Something went wrong',
          message: _failureMessage,
        ),
        _LoadState.ready => _EditorBody(
          key: _bodyStateKey,
          noteId: widget.noteId,
          title: _title,
          body: _body,
          editorBody: _editorBody,
          highlightStart: widget.highlightStart,
          reading: _reading,
          showsEscapingHint: _showsEscapingHint,
          inlineImageFailure: _inlineImageFailure,
          saveNotice: _saveNotice,
          onDismissEscapingHint: () =>
              setState(() => _showsEscapingHint = false),

          onTags: _openTagPicker,
          onMore: _openFormattingMenu,
        ),
      },
    );
  }

  void _openTagPicker() => showNoteTagPicker(context, widget.noteId);

  Future<void> _openFormattingMenu() async {
    final body = _bodyStateKey.currentState;
    if (body == null) return;
    final restored = body.captureSelection();
    if (restored == null) return;
    final anchor = body.formattingMenuAnchor();
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (overlay == null) return;
    final chosen = await showMenu<FormatCommand>(
      context: context,
      position: RelativeRect.fromRect(
        anchor ?? (Offset.zero & overlay.size),
        Offset.zero & overlay.size,
      ),
      items: [
        for (final command in FormatCommand.values)
          PopupMenuItem<FormatCommand>(
            value: command,
            child: ListTile(
              leading: Icon(command.icon, size: SynapseSizing.glyphMd),
              title: Text(command.label),
              contentPadding: EdgeInsets.zero,
              dense: true,
            ),
          ),
      ],
    );
    if (chosen == null || !mounted) return;

    if (!identical(_bodyStateKey.currentState, body)) return;
    body.applyFormat(chosen, restored);
  }
}

class _EditorBody extends ConsumerStatefulWidget {
  const _EditorBody({
    super.key,
    required this.noteId,
    required this.title,
    required this.body,
    required this.onTags,
    required this.onMore,
    this.editorBody,
    this.highlightStart,
    this.reading = false,
    this.showsEscapingHint = false,
    this.inlineImageFailure = '',
    this.saveNotice,
    this.onDismissEscapingHint,
  });

  final String noteId;

  final TextEditingController title;
  final TextEditingController body;

  final VoidCallback onTags;

  final VoidCallback onMore;

  final EditorBody? editorBody;

  final bool reading;

  final bool showsEscapingHint;

  final String inlineImageFailure;

  final SaveOutcome? saveNotice;

  final VoidCallback? onDismissEscapingHint;

  final int? highlightStart;

  @override
  ConsumerState<_EditorBody> createState() => _EditorBodyState();
}

class _EditorBodyState extends ConsumerState<_EditorBody>
    with WidgetsBindingObserver {
  final GlobalKey _noteKey = GlobalKey();

  final FocusNode _bodyFocus = FocusNode();

  final GlobalKey _toolbarKey = GlobalKey();

  bool _keyboardUp = false;

  final ScrollController _editorScroll = ScrollController();

  double _lastInset = 0;

  double? _pageBeforeKeyboard;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _bodyFocus.addListener(_onBodyFocusChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _bodyFocus.removeListener(_onBodyFocusChanged);
    _bodyFocus.dispose();
    _editorScroll.dispose();
    super.dispose();
  }

  void _onBodyFocusChanged() {
    if (!mounted) return;
    setState(() {});
  }

  bool get _showsToolbar => !reading && _keyboardUp && _bodyFocus.hasFocus;

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    final inset = MediaQueryData.fromView(View.of(context)).viewInsets.bottom;
    final rising = inset > _lastInset;
    _lastInset = inset;
    final wasFocused = _bodyFocus.hasFocus;

    if ((inset > 0) != _keyboardUp) {
      _keyboardUp = inset > 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }

    if (rising && wasFocused) {
      final note = _noteKey.currentContext;
      _pageBeforeKeyboard ??= note == null
          ? null
          : Scrollable.maybeOf(note)?.position.pixels;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (wasFocused && (rising || inset > 0)) {
        _revealNote();
      } else if (inset == 0) {
        _settleNote();
      }
    });
  }

  void _settleNote() {
    final target = _pageBeforeKeyboard;
    _pageBeforeKeyboard = null;
    if (target == null) return;
    final note = _noteKey.currentContext;
    if (note == null) return;
    final page = Scrollable.maybeOf(note);
    if (page == null) return;
    page.position.jumpTo(
      target.clamp(
        page.position.minScrollExtent,
        page.position.maxScrollExtent,
      ),
    );
  }

  String get noteId => widget.noteId;
  TextEditingController get title => widget.title;
  TextEditingController get body => widget.body;
  EditorBody? get editorBody => widget.editorBody;
  bool get reading => widget.reading;
  bool get showsEscapingHint => widget.showsEscapingHint;
  VoidCallback? get onDismissEscapingHint => widget.onDismissEscapingHint;
  int? get highlightStart => widget.highlightStart;

  void _revealNote() {
    final note = _noteKey.currentContext;
    if (note == null) return;

    final page = Scrollable.maybeOf(note);
    if (page == null) return;
    final noteBox = note.findRenderObject() as RenderBox?;
    if (noteBox == null || !noteBox.hasSize) return;

    final media = MediaQueryData.fromView(View.of(context));

    final toolbarBox = _toolbarKey.currentContext?.findRenderObject();
    final visibleBottom = toolbarBox is RenderBox && toolbarBox.hasSize
        ? toolbarBox.localToGlobal(Offset.zero).dy
        : media.size.height - media.viewInsets.bottom;

    final measured =
        _caretBottom() ??
        (noteBox.localToGlobal(Offset.zero).dy + noteBox.size.height);
    final position = page.position;

    final base = _pageBeforeKeyboard;
    final pixelsNow = position.pixels;

    final line = base == null ? measured : measured + (pixelsNow - base);
    final anchor = base ?? pixelsNow;
    final overlap = line - visibleBottom;
    if (overlap <= 0) {
      if (pixelsNow != anchor) {
        position.jumpTo(
          anchor.clamp(position.minScrollExtent, position.maxScrollExtent),
        );
      }
      return;
    }
    final target = (anchor + overlap).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (target == pixelsNow) return;
    position.jumpTo(target);
  }

  quill.EditorState? _editorStateBelow(BuildContext root) {
    quill.EditorState? found;
    void visit(Element element) {
      if (found != null) return;
      if (element is StatefulElement && element.state is quill.EditorState) {
        found = element.state as quill.EditorState;
        return;
      }
      element.visitChildren(visit);
    }

    final element = root as Element;
    element.visitChildren(visit);
    return found;
  }

  double? _caretBottom() {
    final body = editorBody;
    if (body is RichTextBody) {
      final context = _noteKey.currentContext;
      if (context == null) return null;

      final state = _editorStateBelow(context);
      final render = state?.renderEditor;
      if (render == null) return null;
      final selection = body.controller.selection;
      if (!selection.isValid) return null;
      final local = render.getLocalRectForCaret(selection.extent);

      final box = context.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return null;
      return box.localToGlobal(local.topLeft).dy + local.height;
    }

    final root = _noteKey.currentContext?.findRenderObject();
    if (root == null) return null;
    RenderEditable? found;
    void visit(RenderObject node) {
      if (found != null) return;
      if (node is RenderEditable) {
        found = node;
        return;
      }
      node.visitChildren(visit);
    }

    if (root is RenderEditable) {
      found = root;
    } else {
      root.visitChildren(visit);
    }
    final editable = found;
    if (editable == null) return null;
    final selection = editable.selection;
    if (selection == null) return null;
    final local = editable.getLocalRectForCaret(selection.extent);
    return MatrixUtils.transformRect(
      editable.getTransformTo(null),
      local,
    ).bottom;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    final bodyStyle = theme.textTheme.bodyLarge?.copyWith(
      color: colors.onSurfaceVariant,
    );

    return Column(
      children: [
        Expanded(child: _page(context, bodyStyle)),
        if (_showsToolbar)
          NoteEditingToolbar(
            key: _toolbarKey,
            onChecklist: _toggleChecklist,
            onBulletedList: () => _shapeSelection(BlockMarker.bulleted),
            onImage: _attachImage,

            onTags: widget.onTags,
            onMore: widget.onMore,
          ),
      ],
    );
  }

  Widget _page(BuildContext context, TextStyle? bodyStyle) {
    final reading = this.reading;
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: SynapseSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (reading && widget.showsEscapingHint)
            _EscapingHint(onDismiss: widget.onDismissEscapingHint),

          ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: SynapseSizing.tapTargetMin,
            ),
            child: reading
                ? Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text.rich(
                      renderedInline(widget.title.text, _titleStyle(theme)),
                    ),
                  )
                : TextField(
                    controller: widget.title,

                    decoration: const InputDecoration(
                      hintText: 'Title',
                      labelText: 'Note title',
                      border: InputBorder.none,
                    ),
                    style: _titleStyle(theme),
                  ),
          ),
          const SizedBox(height: SynapseSpacing.sm),
          if (highlightStart != null)
            Padding(
              padding: const EdgeInsets.only(bottom: SynapseSpacing.sm),
              child: Text(
                'Opened at the cited passage.',
                style: theme.textTheme.labelSmall,
              ),
            ),

          ConstrainedBox(
            key: _noteKey,
            constraints: const BoxConstraints(
              minHeight: SynapseSizing.tapTargetMin,
            ),
            child: reading
                ? _RenderedNote(body: widget.body.text)
                : switch (editorBody) {
                    final RichTextBody body => _RichBodyEditor(
                      noteId: widget.noteId,
                      controller: body.controller,

                      onRemoveMarker: body.removeImageMarker,
                      focusNode: _bodyFocus,
                      scrollController: _editorScroll,
                      style: bodyStyle,
                    ),

                    _ => TextField(
                      key: noteBodyField,
                      controller: widget.body,
                      focusNode: _bodyFocus,
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                      decoration: const InputDecoration(
                        hintText: 'Write a note…',
                        labelText: 'Note body',
                        border: InputBorder.none,
                      ),
                      style: bodyStyle,
                    ),
                  },
          ),

          if (!reading && widget.inlineImageFailure.isNotEmpty) ...[
            const SizedBox(height: SynapseSpacing.sm),
            InlineNotice(
              key: inlineImageFailureNotice,
              tone: NoticeTone.error,
              message: widget.inlineImageFailure,
            ),
          ],

          if (saveStatusMessage(widget.saveNotice ?? const NothingToSave())
              case final message when message.isNotEmpty) ...[
            const SizedBox(height: SynapseSpacing.sm),
            InlineNotice(
              key: saveStatusNotice,
              tone: saveStatusTone(widget.saveNotice!),
              message: message,
            ),
          ],
          const SizedBox(height: SynapseSpacing.md),

          _NoteMetadataRow(noteId: widget.noteId),
          const SizedBox(height: SynapseSpacing.md),

          NoteAttachmentsRegion(
            noteId: widget.noteId,
            noteTitle: widget.title.text.trim().isEmpty
                ? null
                : widget.title.text,
          ),
          const SizedBox(height: SynapseSpacing.md),

          _RelatedNotesExpander(noteId: widget.noteId),
        ],
      ),
    );
  }

  TextStyle? _titleStyle(ThemeData theme) =>
      theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700);

  void _shapeSelection(BlockMarker marker, [TextSelection? at]) {
    final editorBody = this.editorBody;
    if (editorBody is! RichTextBody) return;
    final controller = editorBody.controller;

    final selection = at ?? controller.selection;
    if (!selection.isValid) return;
    final change = outlineSelection(
      text: controller.document.toPlainText(),
      selection: selection,
      marker: marker,
    );
    if (change.replacement.isNotEmpty) {
      controller.replaceText(
        change.start,
        change.end,
        change.replacement,
        change.selection,
      );
    }

    controller.updateSelection(change.selection, quill.ChangeSource.local);
  }

  void _toggleChecklist() {
    final editorBody = this.editorBody;
    if (editorBody is! RichTextBody) return;
    final controller = editorBody.controller;
    final selection = controller.selection;
    if (!selection.isValid) return;
    final lines = documentLines(controller.document);
    if (lines.isEmpty) return;
    final first = selection.start.clamp(0, controller.document.length - 1);
    var line = lines.first;
    for (final candidate in lines) {
      if (candidate.documentOffset <= first) line = candidate;
    }

    final terminator = line.documentOffset + line.length - 1;

    final on = listCheckedOf(line) != null;
    controller.formatText(
      terminator,
      0,
      on
          ? quill.Attribute.clone(quill.Attribute.unchecked, null)
          : quill.Attribute.unchecked,
    );

    controller.updateSelection(selection, quill.ChangeSource.local);
  }

  Rect? formattingMenuAnchor() {
    final box = _toolbarKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  void _attachImage() {
    final screen = context.findAncestorStateOfType<_NoteEditorScreenState>();
    assert(screen != null, 'the editor body is always built by its screen');
    screen?._attachImage();
  }

  TextSelection? captureSelection() {
    final editorBody = this.editorBody;
    if (editorBody is! RichTextBody) return null;
    final selection = editorBody.controller.selection;
    return selection.isValid ? selection : null;
  }

  void applyFormat(FormatCommand command, TextSelection restored) {
    final editorBody = this.editorBody;
    if (editorBody is! RichTextBody) return;
    final controller = editorBody.controller;
    controller.updateSelection(restored, quill.ChangeSource.local);
    switch (command) {
      case FormatCommand.bold:
        _formatInline(controller, restored, quill.Attribute.bold);
      case FormatCommand.italic:
        _formatInline(controller, restored, quill.Attribute.italic);
      case FormatCommand.code:
        _formatInline(controller, restored, quill.Attribute.inlineCode);
      case FormatCommand.heading:
        _toggleHeading(controller, restored);
      case FormatCommand.bulletedList:
        _shapeSelection(BlockMarker.bulleted, restored);
      case FormatCommand.numberedList:
        _shapeSelection(BlockMarker.numbered, restored);
    }
  }

  void _formatInline(
    quill.QuillController controller,
    TextSelection selection,
    quill.Attribute<Object?> attribute,
  ) {
    final length = controller.document.length - 1;
    var start = selection.start;
    var end = selection.end;
    if (start == end) {
      if (end >= length) {
        start = end > 0 ? end - 1 : 0;
      } else {
        end = start + 1;
      }
    }
    if (end <= start) return;

    controller.formatText(start, end - start, attribute);

    controller.updateSelection(selection, quill.ChangeSource.local);
  }

  void _toggleHeading(
    quill.QuillController controller,
    TextSelection selection,
  ) {
    final lines = documentLines(controller.document);
    if (lines.isEmpty) return;
    final first = selection.start.clamp(0, controller.document.length - 1);
    var line = lines.first;
    for (final candidate in lines) {
      if (candidate.documentOffset <= first) line = candidate;
    }

    final terminator = line.documentOffset + line.length - 1;
    final on = _lineHeader(controller, line.documentOffset) == 2;
    controller.formatText(
      terminator,
      1,
      on ? quill.Attribute.clone(quill.Attribute.h2, null) : quill.Attribute.h2,
    );

    controller.updateSelection(selection, quill.ChangeSource.local);
  }

  int? _lineHeader(quill.QuillController controller, int offset) {
    for (final line in documentLines(controller.document)) {
      if (offset >= line.documentOffset &&
          offset <= line.documentOffset + line.length) {
        final value = line.style.toJson()?['header'];
        return value is int ? value : null;
      }
    }
    return null;
  }
}

enum BlockMarker {
  bulleted('- '),

  numbered('1. ');

  const BlockMarker(this.prefix);

  final String prefix;
}

enum FormatCommand {
  bold('Bold', LucideIcons.bold),

  italic('Italic', LucideIcons.italic),

  code('Code', LucideIcons.code),

  heading('Heading', LucideIcons.heading_2),

  bulletedList('Bulleted list', LucideIcons.list),

  numberedList('Numbered list', LucideIcons.list_ordered);

  const FormatCommand(this.label, this.icon);

  final String label;

  final IconData icon;
}

class OutlineChange {
  const OutlineChange({
    required this.start,
    required this.end,
    required this.replacement,
    required this.selection,
  });

  final int start;

  final int end;

  final String replacement;

  final TextSelection selection;
}

OutlineChange outlineSelection({
  required String text,
  required TextSelection selection,
  required BlockMarker marker,
}) {
  final clampedBase = selection.baseOffset.clamp(0, text.length);
  final clampedExtent = selection.extentOffset.clamp(0, text.length);
  final first = clampedBase < clampedExtent ? clampedBase : clampedExtent;
  final last = clampedBase < clampedExtent ? clampedExtent : clampedBase;
  final lineStart = text.lastIndexOf('\n', first > 0 ? first - 1 : 0);
  final start = lineStart == -1 ? 0 : lineStart + 1;
  final lineEnd = text.indexOf('\n', start);
  final end = lineEnd == -1 ? text.length : lineEnd;
  if (text.substring(start, end).startsWith(marker.prefix)) {
    return OutlineChange(
      start: start,
      end: start,
      replacement: '',
      selection: TextSelection(baseOffset: first, extentOffset: last),
    );
  }
  return OutlineChange(
    start: start,
    end: start,
    replacement: marker.prefix,
    selection: TextSelection(
      baseOffset: first + marker.prefix.length,
      extentOffset: last + marker.prefix.length,
    ),
  );
}

const String _bodyLabel = 'Note body';

class _RichBodyEditor extends StatelessWidget {
  const _RichBodyEditor({
    required this.noteId,
    required this.controller,
    required this.onRemoveMarker,
    required this.focusNode,
    required this.scrollController,
    this.style,
  });

  final String noteId;

  final quill.QuillController controller;

  final bool Function(String attachmentId) onRemoveMarker;

  final FocusNode focusNode;

  final ScrollController scrollController;

  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: noteBodyField,

      container: true,
      explicitChildNodes: true,
      label: _bodyLabel,
      textField: true,

      onTap: focusNode.requestFocus,
      child: quill.QuillEditor.basic(
        controller: controller,
        focusNode: focusNode,
        scrollController: scrollController,
        config: quill.QuillEditorConfig(
          scrollable: false,
          expands: false,

          enableSelectionToolbar: false,

          embedBuilders: [
            InlineImageEmbedBuilder(noteId: noteId, onRemove: onRemoveMarker),
          ],
          placeholder: 'Write a note…',
          padding: EdgeInsets.zero,
          customStyles: quill.DefaultStyles(
            paragraph: quill.DefaultTextBlockStyle(
              style ?? const TextStyle(),
              const quill.HorizontalSpacing(0, 0),
              const quill.VerticalSpacing(0, 0),
              const quill.VerticalSpacing(0, 0),
              null,
            ),
          ),
        ),
      ),
    );
  }
}

class _RenderedNote extends StatelessWidget {
  const _RenderedNote({required this.body});

  final String body;

  @override
  Widget build(BuildContext context) {
    final rendered = renderedBody(body);
    return SingleChildScrollView(
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child:
            rendered ??
            Text(body, style: Theme.of(context).textTheme.bodyMedium),
      ),
    );
  }
}

class _EscapingHint extends StatelessWidget {
  const _EscapingHint({this.onDismiss});

  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return MaterialBanner(
      content: Text(
        'Markdown is rendered here. To show a marker as text, put a backslash '
        r'before it (\*), or wrap it in backticks (`*`).',
      ),
      leading: const Icon(LucideIcons.circle_question_mark),
      actions: [TextButton(onPressed: onDismiss, child: const Text('Got it'))],
    );
  }
}

class _EditorMessage extends StatelessWidget {
  const _EditorMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: SynapseSpacing.huge),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: SynapseSizing.glyphLg,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: SynapseSpacing.lg),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: SynapseSpacing.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteMetadataRow extends ConsumerStatefulWidget {
  const _NoteMetadataRow({required this.noteId});

  final String noteId;

  @override
  ConsumerState<_NoteMetadataRow> createState() => _NoteMetadataRowState();
}

class _NoteMetadataRowState extends ConsumerState<_NoteMetadataRow> {
  bool _tagsExpanded = false;

  Widget _tagSummary(String label) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: SynapseSizing.tapTargetMin),
    child: TextButton.icon(
      onPressed: () => setState(() => _tagsExpanded = !_tagsExpanded),
      icon: const Icon(LucideIcons.tag),
      label: Text(label),
    ),
  );

  Widget get _imageCount => _ImageCount(noteId: widget.noteId);

  Widget get _indicator => const _IndexIndicator();

  static bool _fitsOnOneLine(TextScaler scaler) =>
      scaler.scale(1) < _stackBelowScale;

  Widget _singleLine(String label) => Row(
    children: [
      _tagSummary(label),
      const SizedBox(width: SynapseSpacing.sm),
      _imageCount,
      const Spacer(),
      _indicator,
    ],
  );

  Widget _stacked(String label) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _tagSummary(label),
            const SizedBox(height: SynapseSpacing.sm),
            _imageCount,
          ],
        ),
      ),
      const SizedBox(width: SynapseSpacing.sm),
      _indicator,
    ],
  );

  @override
  Widget build(BuildContext context) {
    final tags = ref.watch(tagsOnNoteProvider(widget.noteId));
    final count = tags.value?.length ?? 0;
    final label = count == 0
        ? 'Add tags'
        : '$count tag${count == 1 ? '' : 's'}';

    final scaler = MediaQuery.textScalerOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: SynapseSizing.tapTargetMin,
          ),
          child: _fitsOnOneLine(scaler) ? _singleLine(label) : _stacked(label),
        ),
        if (_tagsExpanded) ...[
          const SizedBox(height: SynapseSpacing.sm),
          NoteLibraryRegion(noteId: widget.noteId),
        ],
      ],
    );
  }
}

class _ImageCount extends ConsumerWidget {
  const _ImageCount({required this.noteId});

  final String noteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attachments = ref.watch(attachmentsOnNoteProvider(noteId));
    final theme = Theme.of(context);
    final count = attachments.value?.summary.total ?? 0;
    if (count == 0) {
      return Text('No images', style: theme.textTheme.labelSmall);
    }
    return Text(
      '$count image${count == 1 ? '' : 's'}',
      style: theme.textTheme.labelSmall,
    );
  }
}

class _IndexIndicator extends ConsumerWidget {
  const _IndexIndicator();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingIndexCountProvider);
    final colors = context.synapseColors;

    return pending.maybeWhen(
      data: (count) => Tooltip(
        message: count == 0
            ? 'Indexed — searchable by meaning'
            : '$count passage${count == 1 ? '' : 's'} awaiting embedding',
        child: Icon(
          count == 0 ? LucideIcons.circle_check : LucideIcons.refresh_cw,
          size: SynapseSizing.glyphSm,
          color: count == 0 ? colors.primary : colors.onSurfaceVariant,
        ),
      ),
      orElse: () => const SizedBox(
        width: SynapseSizing.glyphSm,
        height: SynapseSizing.glyphSm,
      ),
    );
  }
}

class _RelatedNotesExpander extends StatefulWidget {
  const _RelatedNotesExpander({required this.noteId});

  final String noteId;

  @override
  State<_RelatedNotesExpander> createState() => _RelatedNotesExpanderState();
}

class _RelatedNotesExpanderState extends State<_RelatedNotesExpander> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,

          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: SynapseSizing.tapTargetMin,
            ),
            child: TextButton.icon(
              onPressed: () => setState(() => _expanded = !_expanded),
              icon: Icon(
                _expanded ? LucideIcons.chevron_up : LucideIcons.chevron_down,
              ),
              label: const Text('Related notes'),
            ),
          ),
        ),
        if (_expanded) RelatedNotesRegion(noteId: widget.noteId),
      ],
    );
  }
}
