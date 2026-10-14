library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

class NameSource {
  const NameSource({
    required this.platform,
    required this.where,
    required this.value,
    required this.isUserVisible,
  });

  final String platform;

  final String where;

  final String value;

  final bool isUserVisible;

  String get label => '$platform $where';
}

class NameFinding {
  const NameFinding(this.source, this.reason);

  final NameSource source;
  final String reason;

  @override
  String toString() => '${source.label} is "${source.value}": $reason';
}

const String androidManifestPath = 'android/app/src/main/AndroidManifest.xml';

const List<String> androidManifestPaths = [
  androidManifestPath,
  'android/app/src/debug/AndroidManifest.xml',
  'android/app/src/profile/AndroidManifest.xml',
];

const String iosPlistPath = 'ios/Runner/Info.plist';
const String pubspecPath = 'pubspec.yaml';
const String webManifestPath = 'web/manifest.json';
const String webIndexPath = 'web/index.html';

final RegExp packageTokenInName = RegExp(r'[A-Za-z0-9]+[_-][A-Za-z0-9]+');
final RegExp lowercaseStart = RegExp(r'^[a-z]');

String? displayNameProblem(String name, String packageName) {
  if (name.isEmpty) {
    return 'it is empty';
  }
  if (name == packageName) {
    return 'it is exactly the package name';
  }
  if (name.toLowerCase().replaceAll(' ', '_') == packageName) {
    return 'it is the package name with the separator swapped';
  }
  if (packageTokenInName.hasMatch(name)) {
    return 'it contains an underscore-style package token';
  }
  if (name.contains(RegExp(r'\s'))) {
    return 'it contains whitespace, so it reads as an identifier spelling';
  }
  if (lowercaseStart.hasMatch(name)) {
    return 'it starts lower-case, like an identifier rather than a name';
  }
  return null;
}

String packageNameFromPubspec(String yaml) {
  for (final line in yaml.split('\n')) {
    if (line.startsWith('name:')) {
      return line.substring('name:'.length).trim();
    }
  }
  throw StateError('pubspec.yaml declares no top-level `name:`');
}

List<NameSource> readUserVisibleNames(Directory root) {
  final names = <NameSource>[];

  for (final path in androidManifestPaths) {
    final file = File('${root.path}/$path');
    if (!file.existsSync()) {
      throw StateError(
        'installed-app-name check: $path does not exist under ${root.path}. '
        'The check cannot see what the launcher reads; fix the path rather '
        'than deleting the check.',
      );
    }
    final labels = RegExp(r'android:label\s*=\s*"([^"]*)"')
        .allMatches(file.readAsStringSync())
        .toList();
    for (final label in labels) {
      names.add(
        NameSource(
          platform: 'android',
          where: '$path android:label',
          value: label.group(1)!,

          isUserVisible: true,
        ),
      );
    }
  }

  final plist = File('${root.path}/$iosPlistPath');
  if (!plist.existsSync()) {
    throw StateError(
      'installed-app-name check: $iosPlistPath does not exist under '
      '${root.path}. The check cannot see what the iOS launcher reads.',
    );
  }
  final plistText = plist.readAsStringSync();
  for (final key in const ['CFBundleDisplayName', 'CFBundleName']) {
    final value = _plistString(plistText, key);
    if (value == null) {
      throw StateError(
        'installed-app-name check: $key is not declared in $iosPlistPath. '
        'iOS falls back to the bundle name, which is how the package name '
        'became a user-visible name.',
      );
    }
    names.add(
      NameSource(
        platform: 'ios',
        where: key,
        value: value,
        isUserVisible: true,
      ),
    );
  }

  final webManifest = File('${root.path}/$webManifestPath');
  final webIndex = File('${root.path}/$webIndexPath');
  if (!webManifest.existsSync() || !webIndex.existsSync()) {
    throw StateError(
      'installed-app-name check: $webManifestPath or $webIndexPath does not '
      'exist under ${root.path}.',
    );
  }
  for (final key in const ['name', 'short_name']) {
    final value = RegExp('"$key"\\s*:\\s*"([^"]*)"')
        .firstMatch(webManifest.readAsStringSync())
        ?.group(1);
    if (value == null) {
      throw StateError(
        'installed-app-name check: $webManifestPath declares no "$key".',
      );
    }
    names.add(
      NameSource(
        platform: 'web',
        where: 'manifest.json $key',
        value: value,
        isUserVisible: true,
      ),
    );
  }
  final title = RegExp(r'<title>([^<]*)</title>')
      .firstMatch(webIndex.readAsStringSync())
      ?.group(1);
  if (title == null) {
    throw StateError(
      'installed-app-name check: $webIndexPath declares no <title>.',
    );
  }
  names.add(
    NameSource(
      platform: 'web',
      where: 'index.html <title>',
      value: title,
      isUserVisible: true,
    ),
  );

  return names;
}

List<NameFinding> userVisibleNameFindings(
  List<NameSource> names,
  String packageName,
) {
  final findings = <NameFinding>[];
  for (final source in names) {
    if (!source.isUserVisible) continue;
    final problem = displayNameProblem(source.value, packageName);
    if (problem != null) {
      findings.add(NameFinding(source, problem));
    }
  }
  return findings;
}

String? _plistString(String plist, String key) {
  final match = RegExp('<key>$key</key>\\s*<string>([^<]*)</string>')
      .firstMatch(plist);
  return match?.group(1);
}

void main() {
  final root = Directory.current;

  final pubspec = File('${root.path}/$pubspecPath');
  final packageName = packageNameFromPubspec(pubspec.readAsStringSync());

  test('the package name is read from the pubspec, not assumed', () {
    expect(packageName, 'synapse_app');
  });

  test('the platform files declare the names a launcher reads', () {
    final names = readUserVisibleNames(root);
    final byLabel = {for (final name in names) name.label: name.value};

    expect(
      byLabel,
      containsPair('android $androidManifestPath android:label', 'Synapse'),
    );
    expect(byLabel, containsPair('ios CFBundleDisplayName', 'Synapse'));
    expect(byLabel, containsPair('ios CFBundleName', 'Synapse'));
    expect(byLabel, containsPair('web manifest.json name', 'Synapse'));
    expect(byLabel, containsPair('web index.html <title>', 'Synapse'));
  });

  test('no user-visible name is the package name or a package token', () {
    final findings = userVisibleNameFindings(
      readUserVisibleNames(root),
      packageName,
    );
    expect(
      findings,
      isEmpty,
      reason:
          'a launcher, an app switcher or an installed-app list would read a '
          'package identifier as the app name:\n${findings.join('\n')}',
    );
  });

  test('the rules bite: the names the rename produced are findings', () {
    for (final name in [
      'synapse_app',
      'synapse_app_something',
      'Synapse App',
    ]) {
      expect(
        displayNameProblem(name, packageName),
        isNotNull,
        reason: '"$name" must not pass as a display name',
      );
    }

    expect(displayNameProblem('Synapse', packageName), isNull);
  });
}
