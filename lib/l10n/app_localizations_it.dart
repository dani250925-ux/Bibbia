// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get appTitle => 'Bible AI';

  @override
  String get home => 'Home';

  @override
  String get bible => 'Bibbia';

  @override
  String get assistant => 'Chiedi all\'AI';

  @override
  String get plans => 'Piani';

  @override
  String get search => 'Cerca';

  @override
  String get searchHint => 'Cerca parole o frasi';

  @override
  String get searchInstructions =>
      'Cerca parole o frasi nella versione biblica selezionata.';

  @override
  String get searchNoResults => 'Nessun versetto corrispondente.';

  @override
  String get profile => 'Profilo';

  @override
  String get verseOfTheDay => 'Versetto del giorno';

  @override
  String get continueReading => 'Continua a leggere';

  @override
  String get askAnything => 'Chiedi qualsiasi cosa sulla Bibbia';

  @override
  String get welcome =>
      'Un po\' di tempo nella Parola può cambiare tutta la giornata.';

  @override
  String get loading => 'Caricamento…';

  @override
  String get signIn => 'Accedi';

  @override
  String get linkLocalData =>
      'Collega i dati locali di questo dispositivo a questo account (senza unirli)';

  @override
  String get cloudAccountUnavailable =>
      'Gli account cloud non sono disponibili. Le funzioni locali restano utilizzabili su questo dispositivo.';

  @override
  String get exportData => 'Esporta i miei dati';

  @override
  String get exportCopied =>
      'L\'esportazione privata è stata copiata negli appunti.';

  @override
  String get deleteData => 'Elimina i miei dati';

  @override
  String get deleteDataConfirm =>
      'I dati privati su questo dispositivo saranno eliminati subito. L\'eliminazione cloud, se collegata, resta in attesa di conferma del server.';

  @override
  String get localDataDeleted => 'I dati privati locali sono stati eliminati.';

  @override
  String get cloudDeletionPending =>
      'I dati locali sono eliminati; l\'eliminazione cloud attende la conferma del server.';

  @override
  String get cloudDeletionConfirmed =>
      'Il server ha confermato l\'eliminazione dell\'account cloud.';

  @override
  String get cloudSync => 'Sincronizzazione cloud';

  @override
  String get cloudSyncLocalOnly =>
      'Solo locale. Il cloud è facoltativo; i dati restano su questo dispositivo.';

  @override
  String syncSummary(int count, int conflicts) {
    return '$count in attesa · $conflicts conflitti da risolvere';
  }

  @override
  String get syncFailed =>
      'L\'ultimo tentativo di sincronizzazione richiede un nuovo tentativo.';

  @override
  String get retrySync => 'Riprova sincronizzazione';

  @override
  String get keepLocalVersion => 'Mantieni la versione su questo dispositivo';

  @override
  String get useCloudVersion => 'Usa la versione cloud';

  @override
  String get resolveSyncConflict => 'Scegli quale versione mantenere';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get signInWithGoogle => 'Continua con Google';

  @override
  String get signInWithApple => 'Continua con Apple';

  @override
  String get createAccount => 'Crea account';

  @override
  String get books => 'Libri';

  @override
  String get translationVersion => 'Versione biblica';

  @override
  String get searchBible => 'Cerca nella Bibbia';

  @override
  String get savedVerses => 'Versetti salvati';

  @override
  String get highlights => 'Evidenziazioni';

  @override
  String get notes => 'Note';

  @override
  String get noVerses =>
      'Nessun versetto trovato. Controlla la configurazione dei contenuti.';

  @override
  String get noTranslations =>
      'Nessuna edizione biblica è installata per la lettura offline.';

  @override
  String get sendQuestion => 'Invia la domanda';

  @override
  String get questionHint => 'Cosa vorresti comprendere?';

  @override
  String get readingPlans => 'Piani di lettura';

  @override
  String get noOfflinePlans =>
      'Nessun piano di lettura offline è disponibile su questo dispositivo.';

  @override
  String days(int count) {
    return '$count giorni';
  }

  @override
  String get startPlan => 'Inizia il piano';

  @override
  String completeDay(int day) {
    return 'Completa il giorno $day';
  }

  @override
  String get profileStats => 'Il tuo percorso di lettura';

  @override
  String get streak => 'Giorni consecutivi';

  @override
  String get language => 'Lingua';

  @override
  String get signOut => 'Esci';

  @override
  String get enableNotifications => 'Attiva le notifiche';

  @override
  String get setupTitle => 'Configurazione Firebase necessaria';

  @override
  String get setupDescription =>
      'Aggiungi i file di configurazione Firebase per Android e iOS, poi riavvia l\'app.';

  @override
  String get retry => 'Riprova';

  @override
  String get error => 'Si è verificato un errore';

  @override
  String get noteHint => 'Aggiungi una nota personale';

  @override
  String get readerSettings => 'Impostazioni di lettura';

  @override
  String get compareTranslations => 'Confronta le traduzioni';

  @override
  String get comparisonTranslation => 'Seconda traduzione';

  @override
  String get readerFontSize => 'Dimensione del testo biblico';

  @override
  String get readerLineHeight => 'Interlinea';

  @override
  String get readerMargins => 'Margini della pagina';

  @override
  String get readerNightMode => 'Lettura notturna';

  @override
  String get darkMode => 'Modalità scura';

  @override
  String get selectVerses => 'Seleziona versetti';

  @override
  String get bookmark => 'Segnalibro';

  @override
  String get highlightColor => 'Colore evidenziazione';

  @override
  String get copy => 'Copia';

  @override
  String get share => 'Condividi';

  @override
  String get edit => 'Modifica';

  @override
  String get delete => 'Elimina';

  @override
  String get changeColor => 'Cambia colore';

  @override
  String get noComparisonTranslation =>
      'Installa un\'altra edizione biblica per confrontare le traduzioni.';

  @override
  String get verseCopied => 'Passo copiato negli appunti.';
}
