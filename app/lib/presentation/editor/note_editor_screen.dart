library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/destinations.dart';
import '../../core/failure.dart';
import '../../design/design.dart';
import '../../domain/entities.dart';
import '../../injection.dart';
import '../notebook/indexing_providers.dart';
import '../notebook/note_attachments.dart';
import '../notebook/note_library.dart';
import '../notebook/notes_providers.dart';
import '../notebook/related_notes_region.dart';
import '../notes/note_delete.dart';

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
  late final TextEditingController _body;
  Timer? _debounce;
  Note? _note;
  _LoadState _state = _LoadState.loading;
  String _failureMessage = '';

  bool _reading = false;

  bool _showsEscapingHint = true;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController();
    _body = TextEditingController();
    _title.addListener(_scheduleSave);
    _body.addListener(_scheduleSave);
    unawaited(_load());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  void deactivate() {
    _debounce?.cancel();
    unawaited(_flushOnLeave());
    super.deactivate();
  }

  Future<void> _flushOnLeave() async {
    try {
      await _save();
    } catch (_) {}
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
    _title.text = note.title;
    _body.text = note.body;
    _selectCitedSpan();
    setState(() => _state = _LoadState.ready);
  }

  void _selectCitedSpan() {
    final start = widget.highlightStart;
    final end = widget.highlightEnd;
    if (start == null || end == null) return;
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

  Future<void> _save() async {
    final note = _note;
    if (note == null) return;

    if (note.title == _title.text && note.body == _body.text) return;

    final container = ref.container;
    final updated = Note(
      id: note.id,
      title: _title.text,
      body: _body.text,
      updatedAt: DateTime.now(),
      createdAt: note.createdAt,
    );
    await container.read(noteRepositoryProvider).saveNote(updated);
    _note = updated;

    requestReindex(
      indexer: container.read(backgroundIndexerProvider),
      refreshPendingCount: () =>
          container.invalidate(pendingIndexCountProvider),
    );

    await container.read(notesProvider.notifier).reload();
  }

  Future<void> _saveAndClose() async {
    _debounce?.cancel();
    await _save();
    if (!mounted) return;

    if (context.canPop()) {
      context.pop();
    } else {
      context.go(const NotesListDestination().location);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(LucideIcons.arrow_left),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => Navigator.maybePop(context),
              )
            : null,
        title: Text(_appBarTitle),
        actions: [
          if (!NoteEditorScreen.isNew(widget.noteId))
            IconButton(
              icon: const Icon(LucideIcons.trash),

              tooltip: 'Delete note',
              onPressed: _state == _LoadState.ready ? _delete : null,
            ),

          if (_state == _LoadState.ready)
            IconButton(
              icon: Icon(_reading ? LucideIcons.pencil : LucideIcons.eye),
              tooltip: _reading ? 'Edit the note' : 'Read the note',
              onPressed: _toggleReading,
            ),
          IconButton(
            icon: const Icon(LucideIcons.check),
            tooltip: 'Save and close',
            onPressed: _saveAndClose,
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
          noteId: widget.noteId,
          title: _title,
          body: _body,
          highlightStart: widget.highlightStart,
          reading: _reading,
          showsEscapingHint: _showsEscapingHint,
          onDismissEscapingHint: () =>
              setState(() => _showsEscapingHint = false),
        ),
      },
    );
  }

  String get _appBarTitle {
    if (_state != _LoadState.ready) return 'Note';
    if (_title.text.trim().isEmpty) return 'Untitled note';

    return _reading ? 'Read note' : 'Edit note';
  }
}

class _EditorBody extends StatefulWidget {
  const _EditorBody({
    required this.noteId,
    required this.title,
    required this.body,
    this.highlightStart,
    this.reading = false,
    this.showsEscapingHint = false,
    this.onDismissEscapingHint,
  });

  final String noteId;

  final TextEditingController title;
  final TextEditingController body;

  final bool reading;

  final bool showsEscapingHint;

  final VoidCallback? onDismissEscapingHint;

  final int? highlightStart;

  @override
  State<_EditorBody> createState() => _EditorBodyState();
}

class _EditorBodyState extends State<_EditorBody> with WidgetsBindingObserver {
  final GlobalKey _noteKey = GlobalKey();

  final FocusNode _bodyFocus = FocusNode();

  double _lastInset = 0;

  double? _pageBeforeKeyboard;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _bodyFocus.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    final inset = MediaQueryData.fromView(View.of(context)).viewInsets.bottom;
    final rising = inset > _lastInset;
    _lastInset = inset;
    final wasFocused = _bodyFocus.hasFocus;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (rising && wasFocused) {
        final note = _noteKey.currentContext;
        final page = note == null ? null : Scrollable.maybeOf(note);
        _pageBeforeKeyboard ??= page?.position.pixels;
        _revealNote();
      } else if (!rising) {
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
    page.position.jumpTo(target);
  }

  String get noteId => widget.noteId;
  TextEditingController get title => widget.title;
  TextEditingController get body => widget.body;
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
    final visibleBottom = media.size.height - media.viewInsets.bottom;
    final overlap =
        noteBox.localToGlobal(Offset.zero).dy +
        noteBox.size.height -
        visibleBottom;
    if (overlap <= 0) return;
    final position = page.position;
    final target = (position.pixels + overlap).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (target == position.pixels) return;
    page.position.jumpTo(target);
  }

  @override
  Widget build(BuildContext context) {
    final reading = this.reading;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: SynapseSpacing.lg),
      child: LayoutBuilder(
        builder: (context, page) {
          final room = page.maxHeight;
          final noteHeight = room < SynapseSizing.noteMax
              ? room
              : SynapseSizing.noteMax;
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: page.maxHeight),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (reading && showsEscapingHint)
                    _EscapingHint(onDismiss: onDismissEscapingHint),

                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: SynapseSizing.tapTargetMin,
                    ),
                    child: reading
                        ? Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text.rich(
                              renderedInline(
                                title.text,
                                Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                          )
                        : TextField(
                            controller: title,

                            decoration: const InputDecoration(
                              hintText: 'Title',
                              labelText: 'Note title',
                              border: InputBorder.none,
                            ),
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                  ),
                  const Divider(),
                  if (highlightStart != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: SynapseSpacing.sm),
                      child: Text(
                        'Opened at the cited passage.',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),

                  SizedBox(
                    key: _noteKey,
                    height: noteHeight,
                    child: reading
                        ? _RenderedNote(body: body.text)
                        : TextField(
                            controller: body,
                            focusNode: _bodyFocus,
                            maxLines: null,
                            expands: true,
                            textAlignVertical: TextAlignVertical.top,
                            keyboardType: TextInputType.multiline,
                            decoration: const InputDecoration(
                              hintText: 'Write a note…',
                              labelText: 'Note body',
                              border: InputBorder.none,
                            ),
                          ),
                  ),
                  const SizedBox(height: SynapseSpacing.md),

                  NoteLibraryRegion(noteId: noteId),
                  const SizedBox(height: SynapseSpacing.md),

                  NoteAttachmentsRegion(
                    noteId: noteId,
                    noteTitle: title.text.trim().isEmpty ? null : title.text,
                  ),
                  const SizedBox(height: SynapseSpacing.md),

                  RelatedNotesRegion(noteId: noteId),
                  const _IndexStatusBar(),
                ],
              ),
            ),
          );
        },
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

class _IndexStatusBar extends ConsumerWidget {
  const _IndexStatusBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingIndexCountProvider);
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    return pending.maybeWhen(
      data: (count) => Padding(
        padding: const EdgeInsets.only(bottom: SynapseSpacing.md),
        child: Row(
          children: [
            Icon(
              count == 0 ? LucideIcons.circle_check : LucideIcons.refresh_cw,
              size: SynapseSizing.glyphSm,
              color: count == 0 ? colors.primary : colors.onSurfaceVariant,
            ),
            const SizedBox(width: SynapseSpacing.sm),
            Text(
              count == 0
                  ? 'Indexed — searchable by meaning'
                  : '$count passage${count == 1 ? '' : 's'} awaiting embedding',
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ),
      orElse: () => const SizedBox(height: SynapseSpacing.xxxl),
    );
  }
}
