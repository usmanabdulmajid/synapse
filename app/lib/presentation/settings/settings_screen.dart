library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../injection.dart';
import 'data_controls.dart';
import 'portable_controls.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _controller = TextEditingController();
  bool _obscured = true;
  bool _loading = true;
  String? _status;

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
      _status = key.isEmpty
          ? 'Key removed. Answers will be extracted from your notes.'
          : 'Key saved. Answers will be written by $llmModel.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.all(SynapseSpacing.lg),
      children: [
        Text('Answer generation', style: theme.textTheme.titleMedium),
        const SizedBox(height: SynapseSpacing.sm),
        Text(
          'Synapse works with no key at all: notes, search and answers all run on '
          'this device, and the answers are extracted from your notes rather '
          'than written by a model. Adding a key turns the answer into a written '
          'reply — still built only from your notes, and still cited.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: SynapseSpacing.xl),
        TextField(
          controller: _controller,
          obscureText: _obscured,
          decoration: InputDecoration(
            labelText: 'API key',
            helperText:
                'Stored on this device only. Never sent anywhere but the '
                'provider you choose.',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              icon: Icon(_obscured ? LucideIcons.eye : LucideIcons.eye_off),

              tooltip: _obscured ? 'Show key' : 'Hide key',
              onPressed: () => setState(() => _obscured = !_obscured),
            ),
          ),
        ),
        const SizedBox(height: SynapseSpacing.md),
        FilledButton.icon(
          onPressed: _save,
          icon: const Icon(LucideIcons.save),
          label: const Text('Save key'),
        ),
        if (_status case final status?) ...[
          const SizedBox(height: SynapseSpacing.md),
          InlineNotice(message: status, tone: NoticeTone.success),
        ],
        const SizedBox(height: SynapseSpacing.xxxl),
        const DataControls(),
        const Divider(height: SynapseSpacing.huge),
        const PortableControls(),
        const Divider(height: SynapseSpacing.huge),
        const StorageInfo(),
        const Divider(height: SynapseSpacing.huge),
        Text('Where the key lives', style: theme.textTheme.titleSmall),
        const SizedBox(height: SynapseSpacing.sm),
        Text(
          'On Android and iOS the key is kept in the platform keystore. On the '
          'web build there is no secure storage available to a page, so a key '
          'typed into the demo is readable by anything running on that page — '
          'which is why the demo needs no key and recommendation is to use a '
          'restricted key there, or none at all.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: SynapseSpacing.xl),
        Text('Model', style: theme.textTheme.titleSmall),
        const SizedBox(height: SynapseSpacing.sm),
        Text('$llmModel via $llmBaseUrl', style: theme.textTheme.bodySmall),
      ],
    );
  }
}
