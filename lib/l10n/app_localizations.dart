import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('pt')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Bible AI'**
  String get appTitle;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @bible.
  ///
  /// In en, this message translates to:
  /// **'Bible'**
  String get bible;

  /// No description provided for @assistant.
  ///
  /// In en, this message translates to:
  /// **'Ask AI'**
  String get assistant;

  /// No description provided for @plans.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get plans;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search words or phrases'**
  String get searchHint;

  /// No description provided for @searchInstructions.
  ///
  /// In en, this message translates to:
  /// **'Search the selected Bible version by word or phrase.'**
  String get searchInstructions;

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching verses found.'**
  String get searchNoResults;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @verseOfTheDay.
  ///
  /// In en, this message translates to:
  /// **'Verse of the day'**
  String get verseOfTheDay;

  /// No description provided for @continueReading.
  ///
  /// In en, this message translates to:
  /// **'Continue reading'**
  String get continueReading;

  /// No description provided for @askAnything.
  ///
  /// In en, this message translates to:
  /// **'Ask anything about the Bible'**
  String get askAnything;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'A little time in the Word can change your whole day.'**
  String get welcome;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @linkLocalData.
  ///
  /// In en, this message translates to:
  /// **'Link this device\'s local data to this account (no merging)'**
  String get linkLocalData;

  /// No description provided for @cloudAccountUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Cloud accounts are unavailable. Local features still work on this device.'**
  String get cloudAccountUnavailable;

  /// No description provided for @exportData.
  ///
  /// In en, this message translates to:
  /// **'Export my data'**
  String get exportData;

  /// No description provided for @exportCopied.
  ///
  /// In en, this message translates to:
  /// **'Your private export was copied to the clipboard.'**
  String get exportCopied;

  /// No description provided for @deleteData.
  ///
  /// In en, this message translates to:
  /// **'Delete my data'**
  String get deleteData;

  /// No description provided for @deleteDataConfirm.
  ///
  /// In en, this message translates to:
  /// **'This immediately deletes this device\'s private data. Cloud deletion, if linked, stays pending until the server confirms it.'**
  String get deleteDataConfirm;

  /// No description provided for @localDataDeleted.
  ///
  /// In en, this message translates to:
  /// **'Local private data was deleted.'**
  String get localDataDeleted;

  /// No description provided for @cloudDeletionPending.
  ///
  /// In en, this message translates to:
  /// **'Local data is deleted; cloud deletion is still pending server confirmation.'**
  String get cloudDeletionPending;

  /// No description provided for @cloudDeletionConfirmed.
  ///
  /// In en, this message translates to:
  /// **'The server confirmed cloud account deletion.'**
  String get cloudDeletionConfirmed;

  /// No description provided for @cloudSync.
  ///
  /// In en, this message translates to:
  /// **'Cloud sync'**
  String get cloudSync;

  /// No description provided for @cloudSyncLocalOnly.
  ///
  /// In en, this message translates to:
  /// **'Local-only. Cloud is optional; your data stays on this device.'**
  String get cloudSyncLocalOnly;

  /// No description provided for @syncSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} pending · {conflicts} conflicts need a choice'**
  String syncSummary(int count, int conflicts);

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'The last sync attempt needs a retry.'**
  String get syncFailed;

  /// No description provided for @retrySync.
  ///
  /// In en, this message translates to:
  /// **'Retry sync'**
  String get retrySync;

  /// No description provided for @keepLocalVersion.
  ///
  /// In en, this message translates to:
  /// **'Keep this device\'s version'**
  String get keepLocalVersion;

  /// No description provided for @useCloudVersion.
  ///
  /// In en, this message translates to:
  /// **'Use cloud version'**
  String get useCloudVersion;

  /// No description provided for @resolveSyncConflict.
  ///
  /// In en, this message translates to:
  /// **'Choose which version to keep'**
  String get resolveSyncConflict;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @signInWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get signInWithGoogle;

  /// No description provided for @signInWithApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get signInWithApple;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @books.
  ///
  /// In en, this message translates to:
  /// **'Books'**
  String get books;

  /// No description provided for @translationVersion.
  ///
  /// In en, this message translates to:
  /// **'Bible version'**
  String get translationVersion;

  /// No description provided for @searchBible.
  ///
  /// In en, this message translates to:
  /// **'Search the Bible'**
  String get searchBible;

  /// No description provided for @savedVerses.
  ///
  /// In en, this message translates to:
  /// **'Saved verses'**
  String get savedVerses;

  /// No description provided for @highlights.
  ///
  /// In en, this message translates to:
  /// **'Highlights'**
  String get highlights;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @noVerses.
  ///
  /// In en, this message translates to:
  /// **'No verses found. Check your Bible content setup.'**
  String get noVerses;

  /// No description provided for @noTranslations.
  ///
  /// In en, this message translates to:
  /// **'No Bible edition is installed for offline reading.'**
  String get noTranslations;

  /// No description provided for @sendQuestion.
  ///
  /// In en, this message translates to:
  /// **'Send your question'**
  String get sendQuestion;

  /// No description provided for @questionHint.
  ///
  /// In en, this message translates to:
  /// **'What would you like to understand?'**
  String get questionHint;

  /// No description provided for @readingPlans.
  ///
  /// In en, this message translates to:
  /// **'Reading plans'**
  String get readingPlans;

  /// No description provided for @noOfflinePlans.
  ///
  /// In en, this message translates to:
  /// **'No offline reading plans are available on this device.'**
  String get noOfflinePlans;

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String days(int count);

  /// No description provided for @startPlan.
  ///
  /// In en, this message translates to:
  /// **'Start plan'**
  String get startPlan;

  /// No description provided for @completeDay.
  ///
  /// In en, this message translates to:
  /// **'Complete day {day}'**
  String completeDay(int day);

  /// No description provided for @profileStats.
  ///
  /// In en, this message translates to:
  /// **'Your reading journey'**
  String get profileStats;

  /// No description provided for @streak.
  ///
  /// In en, this message translates to:
  /// **'Day streak'**
  String get streak;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @enableNotifications.
  ///
  /// In en, this message translates to:
  /// **'Enable notifications'**
  String get enableNotifications;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Firebase setup needed'**
  String get setupTitle;

  /// No description provided for @setupDescription.
  ///
  /// In en, this message translates to:
  /// **'Add the Firebase configuration files for Android and iOS, then restart the app.'**
  String get setupDescription;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get error;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'Add a personal note'**
  String get noteHint;

  /// No description provided for @readerSettings.
  ///
  /// In en, this message translates to:
  /// **'Reader settings'**
  String get readerSettings;

  /// No description provided for @compareTranslations.
  ///
  /// In en, this message translates to:
  /// **'Compare translations'**
  String get compareTranslations;

  /// No description provided for @comparisonTranslation.
  ///
  /// In en, this message translates to:
  /// **'Second translation'**
  String get comparisonTranslation;

  /// No description provided for @readerFontSize.
  ///
  /// In en, this message translates to:
  /// **'Bible text size'**
  String get readerFontSize;

  /// No description provided for @readerLineHeight.
  ///
  /// In en, this message translates to:
  /// **'Line spacing'**
  String get readerLineHeight;

  /// No description provided for @readerMargins.
  ///
  /// In en, this message translates to:
  /// **'Page margins'**
  String get readerMargins;

  /// No description provided for @readerNightMode.
  ///
  /// In en, this message translates to:
  /// **'Night reading'**
  String get readerNightMode;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get darkMode;

  /// No description provided for @selectVerses.
  ///
  /// In en, this message translates to:
  /// **'Select verses'**
  String get selectVerses;

  /// No description provided for @bookmark.
  ///
  /// In en, this message translates to:
  /// **'Bookmark'**
  String get bookmark;

  /// No description provided for @highlightColor.
  ///
  /// In en, this message translates to:
  /// **'Highlight color'**
  String get highlightColor;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @changeColor.
  ///
  /// In en, this message translates to:
  /// **'Change color'**
  String get changeColor;

  /// No description provided for @noComparisonTranslation.
  ///
  /// In en, this message translates to:
  /// **'Install another Bible edition to compare translations.'**
  String get noComparisonTranslation;

  /// No description provided for @verseCopied.
  ///
  /// In en, this message translates to:
  /// **'Passage copied to clipboard.'**
  String get verseCopied;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
        'ar',
        'de',
        'en',
        'es',
        'fr',
        'it',
        'pt'
      ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'it':
      return AppLocalizationsIt();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
