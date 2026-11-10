library;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';
import 'package:synapse_app/l10n/l10n.dart';
import 'package:synapse_app/presentation/settings/settings_rows.dart';

Future<void> pumpRow(WidgetTester tester, Locale locale) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: SynapseTheme.light,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(
        body: SettingsRow(
          icon: LucideIcons.sparkles,
          title: 'Answer generation',
          onTap: () {},
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('a left-to-right row points its chevron right', (tester) async {
    await pumpRow(tester, const Locale('en'));

    expect(find.byIcon(LucideIcons.chevron_right), findsOneWidget);
    expect(find.byIcon(LucideIcons.chevron_left), findsNothing);
  });

  testWidgets('an Arabic row points its chevron left', (tester) async {
    await pumpRow(tester, const Locale('ar'));

    expect(find.byIcon(LucideIcons.chevron_left), findsOneWidget);
    expect(find.byIcon(LucideIcons.chevron_right), findsNothing);
  });
}
