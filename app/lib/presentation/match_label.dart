library;

import '../domain/entities.dart';
import '../l10n/l10n.dart';

String matchLabelFor(AppLocalizations l10n, RetrievedPassage passage) =>
    switch (passage.matchReason) {
      'keywords' => l10n.matchByKeywords,
      'meaning' => l10n.matchByMeaning,
      'keywords + meaning' => l10n.matchByBoth,

      _ => l10n.matchFallback,
    };
