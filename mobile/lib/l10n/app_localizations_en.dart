// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get home => 'Home';

  @override
  String get explore => 'Explore';

  @override
  String get events => 'Events';

  @override
  String get saved => 'Saved';

  @override
  String get profile => 'Profile';

  @override
  String get globalDiscovery => 'Understand what is happening.';

  @override
  String get searchHint => 'Search stories, topics, countries...';

  @override
  String get latestStories => 'Latest stories';

  @override
  String get feedError => 'Could not load the news feed';

  @override
  String get tryConnection =>
      'Check your connection and API configuration, then try again.';

  @override
  String get retry => 'Try again';

  @override
  String get noStories => 'Your world feed is getting ready';

  @override
  String get changeFilters =>
      'No stories match these filters yet. Try another category or search.';
}
