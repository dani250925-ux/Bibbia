// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Bible AI';

  @override
  String get home => 'Start';

  @override
  String get bible => 'Bibel';

  @override
  String get assistant => 'KI fragen';

  @override
  String get plans => 'Pläne';

  @override
  String get search => 'Suchen';

  @override
  String get searchHint => 'Wörter oder Sätze suchen';

  @override
  String get searchInstructions =>
      'Suche nach Wörtern oder Sätzen in der ausgewählten Bibelübersetzung.';

  @override
  String get searchNoResults => 'Keine passenden Verse gefunden.';

  @override
  String get profile => 'Profil';

  @override
  String get verseOfTheDay => 'Vers des Tages';

  @override
  String get continueReading => 'Weiterlesen';

  @override
  String get askAnything => 'Frage etwas über die Bibel';

  @override
  String get welcome =>
      'Ein wenig Zeit im Wort kann deinen ganzen Tag verändern.';

  @override
  String get loading => 'Wird geladen…';

  @override
  String get signIn => 'Anmelden';

  @override
  String get email => 'E-Mail';

  @override
  String get password => 'Passwort';

  @override
  String get signInWithGoogle => 'Weiter mit Google';

  @override
  String get signInWithApple => 'Weiter mit Apple';

  @override
  String get createAccount => 'Konto erstellen';

  @override
  String get books => 'Bücher';

  @override
  String get translationVersion => 'Bibelübersetzung';

  @override
  String get searchBible => 'In der Bibel suchen';

  @override
  String get savedVerses => 'Gespeicherte Verse';

  @override
  String get highlights => 'Markierungen';

  @override
  String get notes => 'Notizen';

  @override
  String get noVerses =>
      'Keine Verse gefunden. Prüfe die Einrichtung der Bibelinhalte.';

  @override
  String get noTranslations =>
      'Für das Offline-Lesen ist keine Bibelausgabe installiert.';

  @override
  String get sendQuestion => 'Frage senden';

  @override
  String get questionHint => 'Was möchtest du verstehen?';

  @override
  String get readingPlans => 'Lesepläne';

  @override
  String get noOfflinePlans =>
      'Auf diesem Gerät sind keine Offline-Lesepläne verfügbar.';

  @override
  String days(int count) {
    return '$count Tage';
  }

  @override
  String get startPlan => 'Plan starten';

  @override
  String completeDay(int day) {
    return 'Tag $day abschließen';
  }

  @override
  String get profileStats => 'Dein Leseweg';

  @override
  String get streak => 'Tage in Folge';

  @override
  String get language => 'Sprache';

  @override
  String get signOut => 'Abmelden';

  @override
  String get enableNotifications => 'Benachrichtigungen aktivieren';

  @override
  String get setupTitle => 'Firebase-Einrichtung erforderlich';

  @override
  String get setupDescription =>
      'Füge die Firebase-Konfigurationsdateien für Android und iOS hinzu und starte die App neu.';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get error => 'Etwas ist schiefgelaufen';

  @override
  String get noteHint => 'Persönliche Notiz hinzufügen';
}
