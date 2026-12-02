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
  String get linkLocalData =>
      'Lokale Daten dieses Geräts mit diesem Konto verknüpfen (nicht zusammenführen)';

  @override
  String get cloudAccountUnavailable =>
      'Cloud-Konten sind nicht verfügbar. Lokale Funktionen bleiben auf diesem Gerät nutzbar.';

  @override
  String get exportData => 'Meine Daten exportieren';

  @override
  String get exportCopied =>
      'Der private Export wurde in die Zwischenablage kopiert.';

  @override
  String get deleteData => 'Meine Daten löschen';

  @override
  String get deleteDataConfirm =>
      'Private Daten auf diesem Gerät werden sofort gelöscht. Eine Cloud-Löschung bleibt bei Verknüpfung bis zur Serverbestätigung ausstehend.';

  @override
  String get localDataDeleted => 'Lokale private Daten wurden gelöscht.';

  @override
  String get cloudDeletionPending =>
      'Lokale Daten sind gelöscht; die Cloud-Löschung wartet auf die Serverbestätigung.';

  @override
  String get cloudDeletionConfirmed =>
      'Der Server hat die Löschung des Cloud-Kontos bestätigt.';

  @override
  String get cloudSync => 'Cloud-Synchronisierung';

  @override
  String get cloudSyncLocalOnly =>
      'Nur lokal. Die Cloud ist optional; deine Daten bleiben auf diesem Gerät.';

  @override
  String syncSummary(int count, int conflicts) {
    return '$count ausstehend · $conflicts Konflikte benötigen eine Auswahl';
  }

  @override
  String get syncFailed =>
      'Der letzte Synchronisierungsversuch muss wiederholt werden.';

  @override
  String get retrySync => 'Synchronisierung wiederholen';

  @override
  String get keepLocalVersion => 'Version auf diesem Gerät behalten';

  @override
  String get useCloudVersion => 'Cloud-Version verwenden';

  @override
  String get resolveSyncConflict =>
      'Wähle die Version, die behalten werden soll';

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

  @override
  String get readerSettings => 'Lesebereich-Einstellungen';

  @override
  String get compareTranslations => 'Übersetzungen vergleichen';

  @override
  String get comparisonTranslation => 'Zweite Übersetzung';

  @override
  String get readerFontSize => 'Größe des Bibeltextes';

  @override
  String get readerLineHeight => 'Zeilenabstand';

  @override
  String get readerMargins => 'Seitenränder';

  @override
  String get readerNightMode => 'Nachtmodus beim Lesen';

  @override
  String get darkMode => 'Dunkelmodus';

  @override
  String get selectVerses => 'Verse auswählen';

  @override
  String get bookmark => 'Lesezeichen';

  @override
  String get highlightColor => 'Markierungsfarbe';

  @override
  String get copy => 'Kopieren';

  @override
  String get share => 'Teilen';

  @override
  String get edit => 'Bearbeiten';

  @override
  String get delete => 'Löschen';

  @override
  String get changeColor => 'Farbe ändern';

  @override
  String get noComparisonTranslation =>
      'Installiere eine weitere Bibelausgabe, um Übersetzungen zu vergleichen.';

  @override
  String get verseCopied => 'Bibelstelle in die Zwischenablage kopiert.';
}
