library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:auto_route/auto_route.dart';

import '../../l10n/l10n.dart';
import '../../app/destinations.dart';
import '../../design/design.dart';
import '../../injection.dart';
import 'settings_page.dart';
import 'settings_rows.dart';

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

  String _savedKey = '';

  String? _status;

  bool get _showStoredNotice => _status == null && _hasStoredKey;

  bool get _canSave => _controller.text.trim() != _savedKey;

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
    final key = await ref.read(apiKeyStoreProvider).read(apiKeyStorageKey);

    await ref.read(answerGenerationEnabledProvider.future);
    if (!mounted) return;
    setState(() {
      _controller.text = key ?? '';
      _savedKey = key?.trim() ?? '';
      _hasStoredKey = key != null && key.trim().isNotEmpty;
      _loading = false;
    });
  }

  Future<void> _save() async {
    final key = _controller.text.trim();
    FocusScope.of(context).unfocus();
    final store = ref.read(apiKeyStoreProvider);
    if (key.isEmpty) {
      await store.delete(apiKeyStorageKey);
    } else {
      await store.write(apiKeyStorageKey, key);
    }
    ref.invalidate(apiKeyProvider);
    if (!mounted) return;
    final enabled = ref.read(answerGenerationEnabledProvider).value ?? true;
    final message = key.isEmpty
        ? context.l10n.settingsKeyRemovedAnswersWillExtractedFrom
        : enabled
        ? context.l10n.settingsKeySavedModel(llmModel)
        : context.l10n.settingsKeySavedDevice;
    setState(() {
      _savedKey = key;
      _hasStoredKey = key.isNotEmpty;
      _status = message;
    });
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(MaterialLocalizations.of(context).okButtonLabel),
          ),
        ],
      ),
    );
  }

  Future<void> _setEnabled(bool enabled) async {
    if (_status != null) setState(() => _status = null);
    await ref
        .read(answerGenerationEnabledProvider.notifier)
        .setEnabled(enabled);
  }

  void _edited(String _) {
    setState(() => _status = null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.synapseColors;
    final enabled = ref.watch(answerGenerationEnabledProvider).value ?? true;

    return SettingsPage(
      title: destinationTitle(
        context.l10n,
        const AnswerGenerationDestination(),
      ),
      children: [
        if (_loading)
          const Padding(
            padding: EdgeInsets.only(top: SynapseSpacing.huge),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          Text(
            context.l10n.settingsSynapseAnswersFromNotesNoKey,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: SynapseSpacing.xxl),

          SettingsRow(
            icon: LucideIcons.sparkles,
            title: context.l10n.settingsUseAnswerGeneration,
            subtitle: !enabled
                ? context.l10n.settingsAnswerGenerationOff
                : _hasStoredKey
                ? context.l10n.settingsAnswerGenerationOn
                : context.l10n.settingsAnswerGenerationOnNoKey,
            onTap: () => _setEnabled(!enabled),
            showChevron: false,
            trailing: Switch(value: enabled, onChanged: _setEnabled),
          ),
          const SizedBox(height: SynapseSpacing.xxl),
          TextField(
            controller: _controller,
            obscureText: _obscured,
            onChanged: _edited,
            decoration: InputDecoration(
              labelText: context.l10n.settingsApiKey,
              helperText:
                  context.l10n.settingsStoredDeviceOnlyNeverSentAnywhere,

              helperMaxLines: 2,
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(SynapseRadius.xxl),
                ),
              ),
              suffixIcon: IconButton(
                icon: Icon(_obscured ? LucideIcons.eye : LucideIcons.eye_off),

                tooltip: _obscured
                    ? context.l10n.settingsShowKey
                    : context.l10n.settingsHideKey,
                onPressed: () => setState(() => _obscured = !_obscured),
              ),
            ),
          ),
          const SizedBox(height: SynapseSpacing.md),

          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.icon(
              onPressed: _canSave ? _save : null,
              icon: const Icon(LucideIcons.save),
              label: Text(context.l10n.settingsSaveKey),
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
                    ? context.l10n.settingsKeySavedDevice
                    : context.l10n.settingsNoKeySavedAnswersExtractedFrom),
            tone: _status == null && !_hasStoredKey
                ? NoticeTone.info
                : NoticeTone.success,
          ),
          const SizedBox(height: SynapseSpacing.xxl),
          Text(
            context.l10n.settingsKeyKeptDevicesSecureStorage,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),

          if (enabled) ...[
            const SizedBox(height: SynapseSpacing.md),
            Text(
              context.l10n.settingsReplyModel(llmModel, llmBaseUrl),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ],
    );
  }
}
