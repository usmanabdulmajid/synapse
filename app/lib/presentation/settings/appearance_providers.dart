library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../injection.dart';

const String appearanceThemeStorageKey = 'appearance_theme_mode';

const String _systemValue = 'system';
const String _lightValue = 'light';
const String _darkValue = 'dark';

final themeModeProvider = AsyncNotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

class ThemeModeController extends AsyncNotifier<ThemeMode> {
  bool _chosen = false;

  Future<void> _writes = Future<void>.value();

  @override
  Future<ThemeMode> build() async {
    final stored = await _readStored();

    if (_chosen) return state.value ?? stored;
    return stored;
  }

  Future<void> select(ThemeMode mode) async {
    if (!state.isLoading && state.value == mode) return;
    _chosen = true;
    state = AsyncData(mode);

    final store = ref.read(secretStoreProvider);
    _writes = _writes.then((_) async {
      try {
        await store.write(appearanceThemeStorageKey, _encode(mode));
      } on Object {
        // Keep the selected appearance for this session.
      }
    });
    await _writes;
  }

  Future<ThemeMode> _readStored() async {
    try {
      final raw = await ref
          .watch(secretStoreProvider)
          .read(appearanceThemeStorageKey);
      return _decode(raw);
    } on Object {
      return ThemeMode.system;
    }
  }
}

String _encode(ThemeMode mode) => switch (mode) {
  ThemeMode.system => _systemValue,
  ThemeMode.light => _lightValue,
  ThemeMode.dark => _darkValue,
};

ThemeMode _decode(String? raw) => switch (raw) {
  _lightValue => ThemeMode.light,
  _darkValue => ThemeMode.dark,
  _ => ThemeMode.system,
};
