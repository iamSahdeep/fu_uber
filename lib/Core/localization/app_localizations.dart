import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const Map<String, Map<String, String>> _localizedValues = {
    'fr': {
      'title': 'Ocity',
      'welcome': 'Bienvenue sur Ocity',
      'book_taxi': 'Réserver un Taxi',
      'tickets': 'Billets Bus & Train',
      'wallet': 'Mon Portefeuille',
    },
    'en': {
      'title': 'Ocity',
      'welcome': 'Welcome to Ocity',
      'book_taxi': 'Book a Taxi',
      'tickets': 'Bus & Train Tickets',
      'wallet': 'My Wallet',
    },
  };

  String translate(String key) {
    return _localizedValues[locale.languageCode]?[key] ?? key;
  }
}
