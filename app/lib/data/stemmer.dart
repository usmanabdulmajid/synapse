library;

const List<String> _suffixes = ['ings', 'ing', 'ed', 'es', 'ly', 's'];

String stemOf(String word) {
  var w = word;
  if (w.length > 3 && w.endsWith('e')) {
    w = w.substring(0, w.length - 1);
  }

  for (final suffix in _suffixes) {
    if (w.length >= suffix.length + 3 && w.endsWith(suffix)) {
      if (suffix == 's' && w.endsWith('ss')) break;
      w = w.substring(0, w.length - suffix.length);
      break;
    }
  }
  return w;
}
