import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

class AppLocalizations {
  final Locale locale;
  late Map<String, String> _strings;
  AppLocalizations(this.locale);

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  Future<bool> load() async {
    // Try common asset paths as some build setups may strip the leading lib/
    final candidates = [
      'lib/l10n/intl_${locale.languageCode}.json',
      'assets/l10n/intl_${locale.languageCode}.json',
      'l10n/intl_${locale.languageCode}.json',
      'intl_${locale.languageCode}.json',
    ];
    String? data;
    for (final c in candidates) {
      try {
        data = await rootBundle.loadString(c);
        break;
      } catch (_) {
        // try next
      }
    }
    if (data == null) {
      throw Exception(
        'Localization asset for ${locale.languageCode} not found',
      );
    }
    final map = json.decode(data) as Map<String, dynamic>;
    _strings = map.map((k, v) => MapEntry(k, v.toString()));
    return true;
  }

  String t(String key) => _strings[key] ?? key;

  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations)!;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['en', 'ar'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    final localizations = AppLocalizations(locale);
    await localizations.load();
    return localizations;
  }

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) =>
      false;
}
