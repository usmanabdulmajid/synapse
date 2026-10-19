library;

import 'package:flutter_test/flutter_test.dart';
import 'package:synapse_app/design/design.dart';

Future<void> settleNoteRemoval(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(SynapseMotion.listRemoval);
  await tester.pump(SynapseMotion.listRemoval);
  await tester.pump();
}
