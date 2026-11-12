library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/l10n/l10n.dart';
import 'package:synapse_app/presentation/settings/settings_page.dart';

Future<void> pumpSettingsPage(WidgetTester tester, Locale locale) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: SynapseTheme.light,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const SettingsPage(title: 'Language', children: []),
    ),
  );
}

void main() {
  testWidgets('an English page points its back control left', (tester) async {
    await pumpSettingsPage(tester, const Locale('en'));

    expect(find.byIcon(LucideIcons.arrow_left), findsOneWidget);
    expect(find.byIcon(LucideIcons.arrow_right), findsNothing);
  });

  testWidgets('an Arabic page points its back control right', (tester) async {
    await pumpSettingsPage(tester, const Locale('ar'));

    expect(find.byIcon(LucideIcons.arrow_right), findsOneWidget);
    expect(find.byIcon(LucideIcons.arrow_left), findsNothing);
  });
}
