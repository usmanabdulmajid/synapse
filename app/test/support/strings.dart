library;

import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:synapse_app/l10n/l10n.dart';

final AppLocalizations englishStrings = _englishStrings();

AppLocalizations _englishStrings() {
  initializeDateFormatting();
  return lookupAppLocalizations(const Locale('en'));
}
