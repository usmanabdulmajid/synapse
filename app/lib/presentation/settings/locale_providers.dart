library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../injection.dart';

const String appLanguageStorageKey = 'appearance_language';

const List<Locale> offeredLocales = [
  Locale('en'),
  Locale('fr'),
  Locale('es'),
  Locale('pt'),
  Locale('de'),
  Locale('ar'),
  Locale('sw'),
  Locale('zh'),
  Locale('ja'),
];

final appLocaleProvider = AsyncNotifierProvider<AppLocaleController, Locale?>(
  AppLocaleController.new,
);

class AppLocaleController extends AsyncNotifier<Locale?> {
  bool _chosen = false;

  Future<void> _writes = Future<void>.value();

  @override
  Future<Locale?> build() async {
    final stored = await _readStored();
    if (_chosen) return state.value;
    return stored;
  }

  Future<void> select(Locale? locale) async {
    if (!state.isLoading && state.value == locale) return;
    _chosen = true;
    state = AsyncData(locale);

    final store = ref.read(secretStoreProvider);
    _writes = _writes.then((_) async {
      try {
        if (locale == null) {
          await store.delete(appLanguageStorageKey);
        } else {
          await store.write(appLanguageStorageKey, locale.languageCode);
        }
      } on Object {
        // Keep the selected language for this session.
      }
    });
    await _writes;
  }

  Future<Locale?> _readStored() async {
    try {
      final raw = await ref
          .watch(secretStoreProvider)
          .read(appLanguageStorageKey);
      if (raw == null || raw.isEmpty) return null;

      for (final locale in offeredLocales) {
        if (locale.languageCode == raw) return locale;
      }
      return null;
    } on Object {
      return null;
    }
  }
}
