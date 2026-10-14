library;

import 'dart:io';

import 'package:flutter/foundation.dart';

const List<String> screenedPaths = [
  'lib/main.dart',
  'lib/presentation',
  'lib/design',
];

const List<String> excludedPaths = ['lib/design/tokens'];

void assertScreenedPathsExist(
  Directory packageRoot, {
  List<String> paths = screenedPaths,
}) {
  for (final path in paths) {
    final asFile = File('${packageRoot.path}/$path');
    final asDirectory = Directory('${packageRoot.path}/$path');
    if (!asFile.existsSync() && !asDirectory.existsSync()) {
      throw StateError(
        'token guard: screened path `$path` does not exist under '
        '${packageRoot.path}, so the scan would silently screen nothing. Fix '
        'screenedPaths in test/design/token_guard.dart to name the new home.',
      );
    }
  }
}

enum LiteralKind { colour, spacing, radius, sizing, opacity }

@immutable
final class LiteralFinding {
  const LiteralFinding({
    required this.file,
    required this.kind,
    required this.literal,
  });

  final String file;

  final LiteralKind kind;

  final String literal;

  String get key => '$file|${kind.name}|$literal';

  @override
  String toString() => key;
}

@immutable
final class TokenReference {
  const TokenReference({
    required this.file,
    required this.scale,
    required this.step,
  });

  final String file;

  final String scale;

  final String step;

  @override
  String toString() => '$file|$scale.$step';
}

List<String> screenedFiles(
  Directory packageRoot, {
  List<String> paths = screenedPaths,
}) {
  assertScreenedPathsExist(packageRoot, paths: paths);
  final files = <String>[];
  for (final path in paths) {
    final entry = File('${packageRoot.path}/$path');
    if (entry.existsSync()) {
      files.add(path);
      continue;
    }
    final directory = Directory(entry.path);
    if (!directory.existsSync()) continue;
    for (final found in directory.listSync(recursive: true)) {
      if (found is! File || !found.path.endsWith('.dart')) continue;
      final relative = found.path.substring(packageRoot.path.length + 1);
      if (excludedPaths.any((skip) => relative.startsWith('$skip/'))) continue;
      files.add(relative);
    }
  }
  files.sort();
  return files;
}

final _colourLiteral = RegExp(r'Color\(\s*0x[0-9A-Fa-f]+\s*\)');
final _colourConstructor = RegExp(r'Color\.from(?:ARGB|RGBO)\(');
final _materialColour = RegExp(r'\bColors\.[A-Za-z]+');
final _inset = RegExp(r'EdgeInsets\.[A-Za-z]+\([^()]*\)');
final _extent = RegExp(r'\b(?:height|width):\s*\d+(?:\.\d+)?');
final _spacingKeyword = RegExp(r'\b(?:spacing|runSpacing):\s*\d+(?:\.\d+)?');
final _radiusKeyword = RegExp(r'\bradius:\s*\d+(?:\.\d+)?');
final _circularRadius = RegExp(
  r'BorderRadius\.circular\(\s*\d+(?:\.\d+)?\s*\)',
);
final _sizeKeyword = RegExp(
  r'\b(?:size|fontSize|iconSize|strokeWidth|blurRadius):\s*\d+(?:\.\d+)?',
);

final _blurRadius = RegExp(r'\bsigma(?:X|Y):\s*\d+(?:\.\d+)?');
final _opacityKeyword = RegExp(
  r'\b(?:alpha|opacity|fillOpacity|borderOpacity|highlightOpacity)'
  r':\s*\d+(?:\.\d+)?',
);

final _alphaMethod = RegExp(
  r'\.(?:withValues|withOpacity)\(\s*'
  r'[A-Za-z]{0,8}\s*[:=]?\s*(\d+(?:\.\d+)?)(?![\w.])',
);
final _borderWidth = RegExp(r'\bborderWidth:\s*\d+(?:\.\d+)?');
final _digit = RegExp(r'\d');
final _tokenReference = RegExp(
  r'\b(SynapseSpacing|SynapseRadius|SynapseTypeScale|SynapseSizing)'
  r'\.([A-Za-z_][A-Za-z0-9_]*)',
);

List<LiteralFinding> scanScreenLiterals(
  Directory packageRoot, {
  List<String> paths = screenedPaths,
}) {
  final findings = <LiteralFinding>[];
  for (final file in screenedFiles(packageRoot, paths: paths)) {
    final lines = File('${packageRoot.path}/$file').readAsLinesSync();
    for (final line in lines) {
      void record(LiteralKind kind, String literal) {
        findings.add(
          LiteralFinding(
            file: file,
            kind: kind,
            literal: literal.trim().replaceAll(RegExp(r'\s+'), ' '),
          ),
        );
      }

      for (final match in _colourLiteral.allMatches(line)) {
        record(LiteralKind.colour, match.group(0)!);
      }
      for (final match in _colourConstructor.allMatches(line)) {
        record(LiteralKind.colour, match.group(0)!);
      }
      for (final match in _materialColour.allMatches(line)) {
        record(LiteralKind.colour, match.group(0)!);
      }
      for (final match in _inset.allMatches(line)) {
        if (_digit.hasMatch(match.group(0)!)) {
          record(LiteralKind.spacing, match.group(0)!);
        }
      }
      for (final match in _extent.allMatches(line)) {
        record(LiteralKind.spacing, match.group(0)!);
      }
      for (final match in _spacingKeyword.allMatches(line)) {
        record(LiteralKind.spacing, match.group(0)!);
      }
      for (final match in _radiusKeyword.allMatches(line)) {
        record(LiteralKind.radius, match.group(0)!);
      }
      for (final match in _circularRadius.allMatches(line)) {
        record(LiteralKind.radius, match.group(0)!);
      }
      for (final match in _sizeKeyword.allMatches(line)) {
        record(LiteralKind.sizing, match.group(0)!);
      }
      for (final match in _opacityKeyword.allMatches(line)) {
        record(LiteralKind.opacity, match.group(0)!);
      }
      for (final match in _alphaMethod.allMatches(line)) {
        record(LiteralKind.opacity, match.group(1)!);
      }
      for (final match in _borderWidth.allMatches(line)) {
        record(LiteralKind.sizing, match.group(0)!);
      }
      for (final match in _blurRadius.allMatches(line)) {
        record(LiteralKind.sizing, match.group(0)!);
      }
    }
  }
  return findings;
}

List<TokenReference> scanScreenTokenReferences(
  Directory packageRoot, {
  List<String> paths = screenedPaths,
}) {
  final references = <TokenReference>[];
  for (final file in screenedFiles(packageRoot, paths: paths)) {
    final lines = File('${packageRoot.path}/$file').readAsLinesSync();
    for (final line in lines) {
      for (final match in _tokenReference.allMatches(line)) {
        references.add(
          TokenReference(
            file: file,
            scale: match.group(1)!,
            step: match.group(2)!,
          ),
        );
      }
    }
  }
  return references;
}

const List<String> widgetBaseClasses = [
  'StatelessWidget',
  'StatefulWidget',
  'ConsumerWidget',
  'ConsumerStatefulWidget',
  'ConsumerState',
  'State',
];

final _widgetClass = RegExp(
  r'\bclass\s+([A-Za-z_][A-Za-z0-9_]*)\b[^{]*\bextends\s+('
  '${widgetBaseClasses.join('|')}'
  r')\b',
);

List<String> widgetClassesIn(Directory packageRoot, String path) {
  final directory = Directory('${packageRoot.path}/$path');
  final found = <String>[];
  if (!directory.existsSync()) return found;
  for (final entity in directory.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final relative = entity.path.substring(packageRoot.path.length + 1);
    final lines = entity.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      final trimmed = lines[i].trimLeft();
      if (trimmed.startsWith('//') || trimmed.startsWith('*')) continue;
      final match = _widgetClass.firstMatch(lines[i]);
      if (match == null) continue;
      found.add(
        '$relative:${i + 1}|${match.group(1)} extends ${match.group(2)}',
      );
    }
  }
  found.sort();
  return found;
}
