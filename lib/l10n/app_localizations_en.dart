// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Bible AI';

  @override
  String get home => 'Home';

  @override
  String get bible => 'Bible';

  @override
  String get assistant => 'Ask AI';

  @override
  String get plans => 'Plans';

  @override
  String get search => 'Search';

  @override
  String get searchHint => 'Search words or phrases';

  @override
  String get searchInstructions =>
      'Search the selected Bible version by word or phrase.';

  @override
  String get searchNoResults => 'No matching verses found.';

  @override
  String get profile => 'Profile';

  @override
  String get verseOfTheDay => 'Verse of the day';

  @override
  String get continueReading => 'Continue reading';

  @override
  String get askAnything => 'Ask anything about the Bible';

  @override
  String get welcome => 'A little time in the Word can change your whole day.';

  @override
  String get loading => 'Loading…';

  @override
  String get signIn => 'Sign in';

  @override
  String get linkLocalData =>
      'Link this device\'s local data to this account (no merging)';

  @override
  String get cloudAccountUnavailable =>
      'Cloud accounts are unavailable. Local features still work on this device.';

  @override
  String get exportData => 'Export my data';

  @override
  String get exportCopied => 'Your private export was copied to the clipboard.';

  @override
  String get deleteData => 'Delete my data';

  @override
  String get deleteDataConfirm =>
      'This immediately deletes this device\'s private data. Cloud deletion, if linked, stays pending until the server confirms it.';

  @override
  String get localDataDeleted => 'Local private data was deleted.';

  @override
  String get cloudDeletionPending =>
      'Local data is deleted; cloud deletion is still pending server confirmation.';

  @override
  String get cloudDeletionConfirmed =>
      'The server confirmed cloud account deletion.';

  @override
  String get cloudSync => 'Cloud sync';

  @override
  String get cloudSyncLocalOnly =>
      'Local-only. Cloud is optional; your data stays on this device.';

  @override
  String syncSummary(int count, int conflicts) {
    return '$count pending · $conflicts conflicts need a choice';
  }

  @override
  String get syncFailed => 'The last sync attempt needs a retry.';

  @override
  String get retrySync => 'Retry sync';

  @override
  String get keepLocalVersion => 'Keep this device\'s version';

  @override
  String get useCloudVersion => 'Use cloud version';

  @override
  String get resolveSyncConflict => 'Choose which version to keep';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get signInWithGoogle => 'Continue with Google';

  @override
  String get signInWithApple => 'Continue with Apple';

  @override
  String get createAccount => 'Create account';

  @override
  String get books => 'Books';

  @override
  String get translationVersion => 'Bible version';

  @override
  String get searchBible => 'Search the Bible';

  @override
  String get savedVerses => 'Saved verses';

  @override
  String get highlights => 'Highlights';

  @override
  String get notes => 'Notes';

  @override
  String get noVerses => 'No verses found. Check your Bible content setup.';

  @override
  String get noTranslations =>
      'No Bible edition is installed for offline reading.';

  @override
  String get sendQuestion => 'Send your question';

  @override
  String get questionHint => 'What would you like to understand?';

  @override
  String get readingPlans => 'Reading plans';

  @override
  String get noOfflinePlans =>
      'No offline reading plans are available on this device.';

  @override
  String days(int count) {
    return '$count days';
  }

  @override
  String get startPlan => 'Start plan';

  @override
  String completeDay(int day) {
    return 'Complete day $day';
  }

  @override
  String get profileStats => 'Your reading journey';

  @override
  String get streak => 'Day streak';

  @override
  String get language => 'Language';

  @override
  String get signOut => 'Sign out';

  @override
  String get enableNotifications => 'Enable notifications';

  @override
  String get setupTitle => 'Firebase setup needed';

  @override
  String get setupDescription =>
      'Add the Firebase configuration files for Android and iOS, then restart the app.';

  @override
  String get retry => 'Retry';

  @override
  String get error => 'Something went wrong';

  @override
  String get noteHint => 'Add a personal note';

  @override
  String get readerSettings => 'Reader settings';

  @override
  String get compareTranslations => 'Compare translations';

  @override
  String get comparisonTranslation => 'Second translation';

  @override
  String get readerFontSize => 'Bible text size';

  @override
  String get readerLineHeight => 'Line spacing';

  @override
  String get readerMargins => 'Page margins';

  @override
  String get readerNightMode => 'Night reading';

  @override
  String get darkMode => 'Dark mode';

  @override
  String get selectVerses => 'Select verses';

  @override
  String get bookmark => 'Bookmark';

  @override
  String get highlightColor => 'Highlight color';

  @override
  String get copy => 'Copy';

  @override
  String get share => 'Share';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String get changeColor => 'Change color';

  @override
  String get noComparisonTranslation =>
      'Install another Bible edition to compare translations.';

  @override
  String get verseCopied => 'Passage copied to clipboard.';
}
