library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:auto_route/auto_route.dart';

import '../../app/destinations.dart';
import '../../design/design.dart';
import '../../injection.dart';
import 'settings_page.dart';

@RoutePage()
class AnswerGenerationScreen extends ConsumerStatefulWidget {
  const AnswerGenerationScreen({super.key});

  @override
  ConsumerState<AnswerGenerationScreen> createState() =>
      _AnswerGenerationScreenState();
}

class _AnswerGenerationScreenState
    extends ConsumerState<AnswerGenerationScreen> {
  final _controller = TextEditingController();
  bool _obscured = true;
  bool _loading = true;

  bool _hasStoredKey = false;

  String? _status;

  bool get _showStoredNotice => _status == null && _hasStoredKey;

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadExisting() async {
    final key = await ref.read(secretStoreProvider).read(apiKeyStorageKey);
    if (!mounted) return;
    setState(() {
      _controller.text = key ?? '';
      _hasStoredKey = key != null && key.trim().isNotEmpty;
      _loading = false;
    });
  }

  Future<void> _save() async {
    final key = _controller.text.trim();
    final store = ref.read(secretStoreProvider);
    if (key.isEmpty) {
      await store.delete(apiKeyStorageKey);
    } else {
      await store.write(apiKeyStorageKey, key);
    }
    ref.invalidate(apiKeyProvider);
    if (!mounted) return;
    setState(() {
      _hasStoredKey = key.isNotEmpty;
      _status = key.isEmpty
          ? 'Key removed. Answers will be extracted from your notes.'
          : 'Key saved. Answers will be written by $llmModel.';
    });
  }

  void _edited(String _) {
    if (_status == null) return;
    setState(() => _status = null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;

    return SettingsPage(
      title: const AnswerGenerationDestination().displayTitle,
      children: [
        if (_loading)
          const Padding(
            padding: EdgeInsets.only(top: SynapseSpacing.huge),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          Text(
            'Synapse answers from your notes with no key at all: the reply is '
            'extracted on this device. A key lets a model write the reply '
            'instead — still built only from your notes, and still cited.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: SynapseSpacing.xxl),
          TextField(
            controller: _controller,
            obscureText: _obscured,
            onChanged: _edited,
            decoration: InputDecoration(
              labelText: 'API key',
              helperText:
                  'Stored on this device only. Never sent anywhere but the '
                  'provider you choose.',

              helperMaxLines: 2,
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(SynapseRadius.xxl),
                ),
              ),
              suffixIcon: IconButton(
                icon: Icon(_obscured ? LucideIcons.eye : LucideIcons.eye_off),

                tooltip: _obscured ? 'Show key' : 'Hide key',
                onPressed: () => setState(() => _obscured = !_obscured),
              ),
            ),
          ),
          const SizedBox(height: SynapseSpacing.md),

          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: _save,
              icon: const Icon(LucideIcons.save),
              label: const Text('Save key'),
              style: ButtonStyle(
                shape: WidgetStateProperty.all(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(SynapseRadius.xxl),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: SynapseSpacing.md),
          InlineNotice(
            message:
                _status ??
                (_showStoredNotice
                    ? 'A key is saved on this device.'
                    : 'No key saved. Answers are extracted from your notes.'),
            tone: _status == null && !_hasStoredKey
                ? NoticeTone.info
                : NoticeTone.success,
          ),
          const SizedBox(height: SynapseSpacing.xxl),
          Text(
            'The key is kept in this device\'s secure storage. On the web there '
            'is no secure storage available to a page, so a key typed into the '
            'demo is readable by anything running on that page.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: SynapseSpacing.md),
          Text(
            'With a key saved, replies are written by $llmModel via $llmBaseUrl.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
