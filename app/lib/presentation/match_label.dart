library;

import '../domain/entities.dart';

String matchLabelFor(RetrievedPassage passage) => switch (passage.matchReason) {
  'keywords' => 'Matched by keywords',
  'meaning' => 'Matched by meaning',
  'keywords + meaning' => 'Matched by both',

  _ => 'Matched',
};
