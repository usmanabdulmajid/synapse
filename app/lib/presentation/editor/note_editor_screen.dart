library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:auto_route/auto_route.dart';

import '../../app/app_router.gr.dart';
import '../../app/back.dart';
import '../../app/destinations.dart';
import '../../core/note_body_projection.dart';
import '../../core/failure.dart';
import '../../design/design.dart';
import '../../l10n/failure_text.dart';
import '../../l10n/l10n.dart';
import '../../domain/attachments.dart' show AttachmentOutcome;
import '../../domain/entities.dart';
import '../../domain/repositories.dart' show NoteRepository;
import '../../injection.dart';
import '../notebook/indexing_providers.dart';
import '../notebook/library_providers.dart';
import '../notebook/note_attachments.dart';
import '../notebook/note_actions.dart';
import '../notebook/note_tag_picker.dart';
import '../notebook/notes_providers.dart';
import '../notebook/save_failure_notice.dart';
import '../notebook/related_notes_providers.dart';
import 'attachment_source_view.dart';
import 'note_color_picker.dart';
import 'note_editing_toolbar.dart';
import 'note_inline_image.dart';

const Key noteBodyField = Key('note-body');

const Key saveStatusNotice = Key('note-save-status');

const Key seeRelatedNotesButton = Key('see-related-notes-button');

const Key noteEditorBottomStrip = Key('note-editor-bottom-strip');

const Key noteEditorBottomStripRow = Key('note-editor-bottom-strip-row');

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

String saveStatusMessage(AppLocalizations l10n, SaveOutcome outcome) =>
    switch (outcome) {
      NoteSaved() => l10n.editorSavedNotebook,
      NoteSaveFailed() => l10n.editorNoteCouldSavedTextStillHere,
      NothingToSave() => '',
    };

bool saveStatusIsSuccess(SaveOutcome outcome) => outcome is NoteSaved;

bool saveStatusAllowsLeaving(SaveOutcome outcome) => outcome is! NoteSaveFailed;

NoticeTone saveStatusTone(SaveOutcome outcome) =>
    saveStatusIsSuccess(outcome) ? NoticeTone.success : NoticeTone.error;

enum _NoteMenuAction { read, edit, delete }

@RoutePage()
class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({
    @PathParam('id') required this.noteId,
    @QueryParam('start') this.highlightStart,
    @QueryParam('end') this.highlightEnd,
    @QueryParam('attachment') this.highlightAttachmentId,
    super.key,
  });

  final String noteId;

  final int? highlightStart;

  final int? highlightEnd;

  final String? highlightAttachmentId;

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

  SynapsePaperTone _paper = SynapsePaperTone.fallback;

  String _inlineImageFailure = '';

  bool _reading = false;

  SaveOutcome? _saveNotice;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController();
    _title.addListener(_scheduleSave);
    _body.addListener(_scheduleSave);
    if (widget.highlightAttachmentId == null) unawaited(_load());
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

    final container = _container;

    final SaveFailureNotice recorder;
    try {
      recorder = ref.read(saveFailureNoticeProvider.notifier);
    } on Object {
      return;
    }

    try {
      if (await _discardIfBornBlank(container)) return;
    } on Object {
      // Continue to the edit write even when the discard fails.
    }
    SaveOutcome outcome;
    try {
      outcome = await _write(container);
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
    } on Object {
      // The page is leaving and has no live widget to show this failure.
    }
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
    final noteId = widget.noteId;
    if (NoteEditorScreen.isNew(noteId)) {
      await _create();
      return;
    }
    final result = await ref.read(noteRepositoryProvider).getNote(noteId);
    if (!mounted || widget.noteId != noteId) return;

    if (result.failureOrNull case final NoteNotFoundFailure _) {
      setState(() => _state = _LoadState.missing);
      return;
    }
    if (result.failureOrNull case final failure?) {
      _fail(failureMessage(context.l10n, failure));
      return;
    }
    final note = result.valueOrNull;
    if (note == null) {
      setState(() => _state = _LoadState.missing);
      return;
    }
    _adopt(note);
  }

  bool _openedBlank = false;

  Future<void> _create() async {
    final noteId = widget.noteId;
    final note = await ref.read(notesProvider.notifier).createNote();
    if (!mounted || widget.noteId != noteId) return;

    context.router.root.replace(NoteEditorRoute(noteId: note.id));
  }

  void _adopt(Note note) {
    _note = note;
    _openedBlank = note.title.trim().isEmpty && note.body.trim().isEmpty;

    _paper = SynapsePaperTone.byId(note.paper);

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
    final outcome = await _write(_container);
    final noteId = _note?.id;
    if (mounted) {
      setState(() => _saveNotice = outcome);
      if (noteId != null && outcome is NoteSaved) {
        ref.read(saveFailureNoticeProvider.notifier).clear();
      }
    }
    return outcome;
  }

  ProviderContainer get _container => ref.container;

  bool get _isBlank => _title.text.trim().isEmpty && _bodyText.trim().isEmpty;

  Future<bool> _discardIfBornBlank(ProviderContainer container) async {
    final note = _note;
    if (!_openedBlank || note == null || !_isBlank) return false;

    final NoteRepository repository;
    final NotesNotifier notes;
    try {
      repository = container.read(noteRepositoryProvider);
      notes = container.read(notesProvider.notifier);
    } on Object {
      return false;
    }

    final List<AttachmentOutcome> attached;
    try {
      attached =
          (await repository.attachmentsOn(note.id)).valueOrNull?.outcomes ??
          const [];
    } on Object {
      return false;
    }
    if (attached.isNotEmpty) return false;
    _note = null;
    try {
      await notes.delete(note.id);
    } on Object {
      await repository.deleteNote(note.id);
    }
    return true;
  }

  Future<SaveOutcome> _write(ProviderContainer container) async {
    final note = _note;
    if (note == null) return const SaveOutcome.nothingToSave();

    final body = _bodyText;
    final paperId = _paper.id;
    if (note.title == _title.text &&
        note.body == body &&
        SynapsePaperTone.byId(note.paper).id == paperId) {
      return const SaveOutcome.nothingToSave();
    }

    final updated = Note(
      id: note.id,
      title: _title.text,
      body: body,
      updatedAt: DateTime.now(),
      createdAt: note.createdAt,

      paper: paperId,
    );
    final result = await container
        .read(noteRepositoryProvider)
        .saveNote(updated);
    if (result.failureOrNull case final failure?) {
      return SaveOutcome.failed(failure.toString());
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
    final container = _container;
    if (await _discardIfBornBlank(container)) {
      if (mounted) handleBack(context.router.root);
      return;
    }
    final outcome = await _save();
    if (!mounted) return;
    if (saveStatusAllowsLeaving(outcome)) {
      handleBack(context.router.root);
      return;
    }
  }

  Future<void> _delete() async {
    final note = _note;
    if (note == null) return;
    final deleted = await confirmAndDeleteNote(context, ref, note);
    if (!deleted || !mounted) return;
    _debounce?.cancel();
    context.router.root.navigatePath(const NotesListDestination().location);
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

      final selection = insertImageMarker(
        editorBody.controller,
        captured?.extentOffset ?? 0,
        id,
      );

      current?.revealSelection(selection);
    }

    setState(
      () => _inlineImageFailure = switch (outcome.failure) {
        final failure? => failureMessage(context.l10n, failure),
        null => '',
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.highlightAttachmentId case final attachmentId?) {
      return AttachmentSourceView(
        noteId: widget.noteId,
        attachmentId: attachmentId,
        start: widget.highlightStart,
        end: widget.highlightEnd,
      );
    }

    final tone = _state == _LoadState.ready
        ? _paper
        : SynapsePaperTone.fallback;

    final overlayStyle = systemUiStyleForSurface(tone.paper);
    final statusMessage = saveStatusMessage(
      context.l10n,
      _saveNotice ?? const NothingToSave(),
    );
    return SystemUiRegion(
      style: overlayStyle,
      child: Scaffold(
        backgroundColor: tone.paper,
        appBar: AppBar(
          backgroundColor: tone.paper,
          foregroundColor: tone.ink,
          surfaceTintColor: tone.paper,
          systemOverlayStyle: overlayStyle,

          leading: Center(
            child: SizedBox(
              width: SynapseSizing.tapTargetMin,
              height: SynapseSizing.tapTargetMin,
              child: SynapseBackButton(
                tooltip: context.l10n.editorCloseNote,
                onPressed: _saveAndClose,
              ),
            ),
          ),

          actions: [
            if (_state == _LoadState.ready) ...[
              if (statusMessage.isNotEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    end: SynapseSpacing.sm,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: _appBarStatusWidth(context),
                    ),
                    child: _SaveStatus(
                      key: saveStatusNotice,
                      message: statusMessage,
                      tone: saveStatusTone(_saveNotice!),
                      ink: tone.ink,
                    ),
                  ),
                ),

              SizedBox(
                width: SynapseSizing.tapTargetMin,
                height: SynapseSizing.tapTargetMin,
                child: PopupMenuButton<_NoteMenuAction>(
                  icon: const Icon(LucideIcons.ellipsis_vertical),

                  tooltip: context.l10n.editorMoreNoteActions,
                  onSelected: _onMenuAction,
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: _reading
                          ? _NoteMenuAction.edit
                          : _NoteMenuAction.read,
                      child: Text(
                        _reading
                            ? context.l10n.editorEditNote
                            : context.l10n.editorReadNote,
                      ),
                    ),

                    PopupMenuItem(
                      value: _NoteMenuAction.delete,
                      child: Text(context.l10n.editorDeleteNote),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        body: switch (_state) {
          _LoadState.loading => const Center(
            child: CircularProgressIndicator(),
          ),
          _LoadState.missing => _EditorMessage(
            icon: LucideIcons.search_x,
            title: context.l10n.editorNoteNotFound,
            message: context.l10n.editorNoteNotFoundBody,
            ink: tone.ink,
          ),
          _LoadState.failed => _EditorMessage(
            icon: LucideIcons.circle_alert,
            title: context.l10n.editorSomethingWentWrong,
            message: _failureMessage,
            ink: tone.ink,
          ),
          _LoadState.ready => _EditorBody(
            key: _bodyStateKey,
            noteId: widget.noteId,
            tone: tone,
            title: _title,
            body: _body,
            editorBody: _editorBody,
            highlightStart: widget.highlightStart,
            reading: _reading,
            inlineImageFailure: _inlineImageFailure,

            onTags: _openTagPicker,

            onPaper: _openPaperPicker,
          ),
        },
      ),
    );
  }

  double _appBarStatusWidth(BuildContext context) {
    final available =
        MediaQuery.sizeOf(context).width -
        kToolbarHeight -
        SynapseSizing.tapTargetMin -
        SynapseSpacing.lg;
    return available < 0 ? 0 : available;
  }

  void _openTagPicker() => showNoteTagPicker(context, widget.noteId);

  Future<void> _openPaperPicker() async {
    final noteId = widget.noteId;

    final body = _bodyStateKey.currentState;
    final selection = body?.captureSelection();
    final tone = await showNoteColorPicker(context, selected: _paper);
    if (!mounted || widget.noteId != noteId) return;
    if (tone != null) _setPaper(tone);
    _bodyStateKey.currentState?.restoreEditingContext(selection);
  }

  void _setPaper(SynapsePaperTone tone) {
    setState(() => _paper = tone);
    _scheduleSave();
  }
}

class _EditorBody extends ConsumerStatefulWidget {
  const _EditorBody({
    super.key,
    required this.noteId,
    required this.tone,
    required this.title,
    required this.body,
    required this.onTags,
    required this.onPaper,
    this.editorBody,
    this.highlightStart,
    this.reading = false,
    this.inlineImageFailure = '',
  });

  final String noteId;

  final SynapsePaperTone tone;

  final TextEditingController title;
  final TextEditingController body;

  final VoidCallback onTags;

  final VoidCallback onPaper;

  final EditorBody? editorBody;

  final bool reading;

  final String inlineImageFailure;

  final int? highlightStart;

  @override
  ConsumerState<_EditorBody> createState() => _EditorBodyState();
}

class _EditorBodyState extends ConsumerState<_EditorBody>
    with WidgetsBindingObserver {
  final GlobalKey _noteKey = GlobalKey();

  final FocusNode _bodyFocus = FocusNode();

  final GlobalKey _toolbarKey = GlobalKey();

  final GlobalKey _stripKey = GlobalKey();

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
  int? get highlightStart => widget.highlightStart;

  void _revealNote() {
    final note = _noteKey.currentContext;
    if (note == null) return;

    final page = Scrollable.maybeOf(note);
    if (page == null) return;
    final noteBox = note.findRenderObject() as RenderBox?;
    if (noteBox == null || !noteBox.hasSize) return;

    final media = MediaQueryData.fromView(View.of(context));

    final stripBox = _stripKey.currentContext?.findRenderObject();
    final toolbarBox = _toolbarKey.currentContext?.findRenderObject();
    final visibleBottom = stripBox is RenderBox && stripBox.hasSize
        ? stripBox.localToGlobal(Offset.zero).dy
        : toolbarBox is RenderBox && toolbarBox.hasSize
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
    final tone = widget.tone;
    final ink = tone.ink;

    final bodyStyle = SynapseNoteType.body(theme).copyWith(color: ink);

    return TextSelectionTheme(
      data: TextSelectionThemeData(
        cursorColor: ink,
        selectionColor: ink.withValues(alpha: SynapsePaperTone.selectionWash),
        selectionHandleColor: ink,
      ),
      child: ColoredBox(
        color: tone.paper,
        child: Column(
          children: [
            Expanded(child: _page(context, bodyStyle, tone)),

            ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: SynapseSizing.readingWidth,
              ),
              child: KeyedSubtree(
                key: _stripKey,
                child: _EditorBottomStrip(noteId: widget.noteId, tone: tone),
              ),
            ),
            if (_showsToolbar)
              ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: SynapseSizing.readingWidth,
                ),
                child: NoteEditingToolbar(
                  key: _toolbarKey,
                  tone: tone,

                  controller: switch (editorBody) {
                    final RichTextBody rich => rich.controller,
                    _ => null,
                  },

                  onBold: () => _toggleInline(quill.Attribute.bold),
                  onItalic: () => _toggleInline(quill.Attribute.italic),
                  onCode: () => _toggleInline(quill.Attribute.inlineCode),
                  onHeading: _toggleHeadingAtCaret,
                  onBulletedList: () => _shapeSelection(BlockMarker.bulleted),
                  onNumberedList: () => _shapeSelection(BlockMarker.numbered),
                  onChecklist: _toggleChecklist,
                  onImage: _attachImage,

                  onTags: widget.onTags,

                  onPaper: widget.onPaper,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _page(
    BuildContext context,
    TextStyle? bodyStyle,
    SynapsePaperTone tone,
  ) {
    final reading = this.reading;
    final theme = Theme.of(context);
    final ink = tone.ink;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: SynapseSpacing.lg),

      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: SynapseSizing.readingWidth,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: SynapseSizing.tapTargetMin,
                ),
                child: reading
                    ? Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text.rich(
                          renderedInline(
                            widget.title.text,
                            _titleStyle(theme, ink),
                          ),
                        ),
                      )
                    : TextField(
                        controller: widget.title,

                        decoration: InputDecoration(
                          hintText: context.l10n.editorTitle,
                          labelText: context.l10n.editorNoteTitle,
                          hintStyle: TextStyle(color: ink),
                          labelStyle: TextStyle(color: ink),
                          floatingLabelStyle: TextStyle(color: ink),
                          border: InputBorder.none,
                        ),
                        style: _titleStyle(theme, ink),
                      ),
              ),
              const SizedBox(height: SynapseSpacing.sm),
              if (highlightStart != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: SynapseSpacing.sm),
                  child: Text(
                    context.l10n.editorOpenedAtCitedPassage,
                    style: theme.textTheme.labelSmall?.copyWith(color: ink),
                  ),
                ),

              ConstrainedBox(
                key: _noteKey,
                constraints: const BoxConstraints(
                  minHeight: SynapseSizing.tapTargetMin,
                ),
                child: reading
                    ? _RenderedNote(body: widget.body.text, ink: ink)
                    : switch (editorBody) {
                        final RichTextBody body => _RichBodyEditor(
                          noteId: widget.noteId,
                          controller: body.controller,

                          onRemoveMarker: body.removeImageMarker,
                          focusNode: _bodyFocus,
                          scrollController: _editorScroll,
                          style: bodyStyle,
                          ink: ink,
                        ),

                        _ => TextField(
                          key: noteBodyField,
                          controller: widget.body,
                          focusNode: _bodyFocus,
                          maxLines: null,
                          keyboardType: TextInputType.multiline,
                          decoration: InputDecoration(
                            hintText: context.l10n.editorWriteNote,
                            labelText: context.l10n.editorNoteBody,
                            hintStyle: TextStyle(color: ink),
                            labelStyle: TextStyle(color: ink),
                            floatingLabelStyle: TextStyle(color: ink),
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

              const SizedBox(height: SynapseSpacing.md),
            ],
          ),
        ),
      ),
    );
  }

  TextStyle? _titleStyle(ThemeData theme, Color ink) => theme
      .textTheme
      .headlineSmall
      ?.copyWith(fontWeight: FontWeight.w700, color: ink);

  void _shapeSelection(BlockMarker marker, [TextSelection? at]) {
    final editorBody = this.editorBody;
    if (editorBody is! RichTextBody) return;
    final controller = editorBody.controller;

    final selection = at ?? controller.selection;
    if (!selection.isValid) return;
    final line = lineAtSelection(controller);
    if (line == null) return;

    final terminator = line.documentOffset + line.length - 1;
    final list = listKindOf(line);
    controller.formatText(
      terminator,
      0,
      list == marker.listAttribute.value
          ? quill.Attribute.clone(marker.listAttribute, null)
          : marker.listAttribute,
    );

    controller.updateSelection(selection, quill.ChangeSource.local);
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

  void revealSelection(TextSelection selection) {
    final editorBody = this.editorBody;
    if (editorBody is! RichTextBody) return;
    final controller = editorBody.controller;
    if (controller.selection != selection) {
      controller.updateSelection(selection, quill.ChangeSource.local);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _revealNote();
    });
  }

  void restoreEditingContext(TextSelection? selection) {
    _bodyFocus.requestFocus();
    if (selection != null) revealSelection(selection);
  }

  void _toggleHeadingAtCaret() {
    final editorBody = this.editorBody;
    if (editorBody is! RichTextBody) return;
    final controller = editorBody.controller;
    final selection = controller.selection;
    if (!selection.isValid) return;
    _toggleHeading(controller, selection);
  }

  void _toggleInline(quill.Attribute<Object?> attribute) {
    final editorBody = this.editorBody;
    if (editorBody is! RichTextBody) return;
    final controller = editorBody.controller;
    final selection = controller.selection;
    if (!selection.isValid) return;
    final active = inlineAttributeActive(controller, attribute);

    final format = active ? quill.Attribute.clone(attribute, null) : attribute;

    if (selection.isCollapsed) {
      controller.formatText(selection.start, 0, format);
      return;
    }

    controller.formatText(
      selection.start,
      selection.end - selection.start,
      format,
    );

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
    final on = headingLevelOf(line) == 2;
    controller.formatText(
      terminator,
      1,
      on ? quill.Attribute.clone(quill.Attribute.h2, null) : quill.Attribute.h2,
    );

    controller.updateSelection(selection, quill.ChangeSource.local);
  }
}

String _bodyLabel(AppLocalizations l10n) => l10n.editorNoteBody;

class _RichBodyEditor extends StatelessWidget {
  const _RichBodyEditor({
    required this.noteId,
    required this.controller,
    required this.onRemoveMarker,
    required this.focusNode,
    required this.scrollController,
    required this.ink,
    this.style,
  });

  final String noteId;

  final quill.QuillController controller;

  final bool Function(String attachmentId) onRemoveMarker;

  final FocusNode focusNode;

  final ScrollController scrollController;

  final Color ink;

  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final defaultLists = quill.DefaultStyles.getInstance(context).lists!;
    final lists = defaultLists.copyWith(
      style: defaultLists.style.copyWith(color: ink),
      checkboxUIBuilder: _NoteCheckboxBuilder(ink: ink),
    );

    return Semantics(
      key: noteBodyField,

      container: true,
      explicitChildNodes: true,
      label: _bodyLabel(context.l10n),
      textField: true,

      onTap: focusNode.requestFocus,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: style?.color),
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
            placeholder: context.l10n.editorWriteNote,
            padding: EdgeInsets.zero,
            customStyles: quill.DefaultStyles(
              paragraph: quill.DefaultTextBlockStyle(
                style ?? const TextStyle(),
                const quill.HorizontalSpacing(0, 0),
                const quill.VerticalSpacing(0, 0),
                const quill.VerticalSpacing(0, 0),
                null,
              ),

              lists: lists,
            ),
          ),
        ),
      ),
    );
  }
}

class _NoteCheckboxBuilder extends quill.QuillCheckboxBuilder {
  _NoteCheckboxBuilder({required this.ink});

  final Color ink;

  @override
  Widget build({
    required BuildContext context,
    required bool isChecked,
    required ValueChanged<bool> onChanged,
  }) => _NoteCheckbox(checked: isChecked, ink: ink, onChanged: onChanged);
}

class _NoteCheckbox extends StatelessWidget {
  const _NoteCheckbox({
    required this.checked,
    required this.ink,
    required this.onChanged,
  });

  final bool checked;

  final Color ink;

  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.only(end: SynapseSizing.glyphSm / 2),
      child: SizedBox(
        width: SynapseSizing.glyphSm,
        height: SynapseSizing.glyphSm,
        child: Semantics(
          checked: checked,
          child: InkResponse(
            containedInkWell: true,
            onTap: () => onChanged(!checked),
            child: Icon(
              checked ? LucideIcons.square_check : LucideIcons.square,
              size: SynapseSizing.glyphSm,
              color: checked
                  ? ink
                  : ink.withValues(alpha: SynapsePaperTone.quietInk),
            ),
          ),
        ),
      ),
    );
  }
}

class _RenderedNote extends StatelessWidget {
  const _RenderedNote({required this.body, required this.ink});

  final String body;

  final Color ink;

  @override
  Widget build(BuildContext context) {
    final rendered = renderedBody(body, ink: ink);
    return SingleChildScrollView(
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child:
            rendered ??
            Text(
              body,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: ink),
            ),
      ),
    );
  }
}

class _SaveStatus extends StatelessWidget {
  const _SaveStatus({
    required this.message,
    required this.tone,
    required this.ink,
    super.key,
  });

  final String message;

  final NoticeTone tone;

  final Color ink;

  @override
  Widget build(BuildContext context) {
    final colours = context.synapseColors;
    final failed = tone == NoticeTone.error;
    return Tooltip(
      message: message,
      excludeFromSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            failed ? LucideIcons.circle_alert : LucideIcons.circle_check,
            size: SynapseSizing.glyphSm,
            color: failed ? colours.error : colours.primary,
          ),
          const SizedBox(width: SynapseSpacing.xs),
          Flexible(
            child: Text(
              message,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditorMessage extends StatelessWidget {
  const _EditorMessage({
    required this.icon,
    required this.title,
    required this.message,
    required this.ink,
  });

  final IconData icon;
  final String title;
  final String message;

  final Color ink;

  @override
  Widget build(BuildContext context) =>
      EmptyState(icon: icon, title: title, message: message, ink: ink);
}

bool _hasRelatedNotes(WidgetRef ref, String noteId) {
  final related = ref.watch(relatedNotesProvider(noteId));
  if (related.hasError) return false;
  final notes = related.value;
  return notes != null && notes.isNotEmpty;
}

class _TagCount extends StatelessWidget {
  const _TagCount({required this.count, required this.ink});

  final int count;

  final Color ink;

  @override
  Widget build(BuildContext context) {
    if (count == 0) return const SizedBox.shrink();
    return Text(
      context.l10n.editorTagCount(count),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(color: ink),
    );
  }
}

class _SeeRelatedNotesButton extends StatelessWidget {
  const _SeeRelatedNotesButton({required this.noteId, required this.ink});

  final String noteId;

  final Color ink;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      key: seeRelatedNotesButton,
      onPressed: () =>
          context.router.root.push(RelatedNotesRoute(noteId: noteId)),

      style: TextButton.styleFrom(
        minimumSize: const Size(0, SynapseSizing.tapTargetMin),
        alignment: AlignmentDirectional.centerStart,

        foregroundColor: ink,
      ),
      child: Text(context.l10n.editorSeeRelatedNotes),
    );
  }
}

class _EditorBottomStrip extends ConsumerWidget {
  const _EditorBottomStrip({required this.noteId, required this.tone});

  final String noteId;

  final SynapsePaperTone tone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(tagsOnNoteProvider(noteId)).value?.length ?? 0;
    final related = _hasRelatedNotes(ref, noteId);

    if (count == 0 && !related) {
      return const SizedBox.shrink(key: noteEditorBottomStrip);
    }

    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return ColoredBox(
      key: noteEditorBottomStrip,

      color: tone.paper,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          SynapseSpacing.lg,
          SynapseSpacing.sm,
          SynapseSpacing.lg,
          SynapseSpacing.sm + safeBottom,
        ),
        child: Row(
          key: noteEditorBottomStripRow,

          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (count > 0) ...[
              _TagCount(count: count, ink: tone.ink),
              const SizedBox(width: SynapseSpacing.md),
            ],

            if (related)
              Flexible(
                child: _SeeRelatedNotesButton(noteId: noteId, ink: tone.ink),
              ),
          ],
        ),
      ),
    );
  }
}
