// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Bible AI';

  @override
  String get home => 'Accueil';

  @override
  String get bible => 'Bible';

  @override
  String get assistant => 'Demander à l’IA';

  @override
  String get plans => 'Parcours';

  @override
  String get search => 'Rechercher';

  @override
  String get searchHint => 'Rechercher des mots ou des phrases';

  @override
  String get searchInstructions =>
      'Recherchez des mots ou des phrases dans la version biblique sélectionnée.';

  @override
  String get searchNoResults => 'Aucun verset correspondant.';

  @override
  String get profile => 'Profil';

  @override
  String get verseOfTheDay => 'Verset du jour';

  @override
  String get continueReading => 'Reprendre la lecture';

  @override
  String get askAnything => 'Posez une question sur la Bible';

  @override
  String get welcome =>
      'Un peu de temps dans la Parole peut changer toute votre journée.';

  @override
  String get loading => 'Chargement…';

  @override
  String get signIn => 'Connexion';

  @override
  String get linkLocalData =>
      'Lier les données locales de cet appareil à ce compte (sans les fusionner)';

  @override
  String get cloudAccountUnavailable =>
      'Les comptes cloud sont indisponibles. Les fonctions locales restent disponibles sur cet appareil.';

  @override
  String get exportData => 'Exporter mes données';

  @override
  String get exportCopied =>
      'L\'exportation privée a été copiée dans le presse-papiers.';

  @override
  String get deleteData => 'Supprimer mes données';

  @override
  String get deleteDataConfirm =>
      'Les données privées de cet appareil seront supprimées immédiatement. La suppression cloud, si le compte est lié, reste en attente de confirmation du serveur.';

  @override
  String get localDataDeleted =>
      'Les données privées locales ont été supprimées.';

  @override
  String get cloudDeletionPending =>
      'Les données locales sont supprimées ; la suppression cloud attend la confirmation du serveur.';

  @override
  String get cloudDeletionConfirmed =>
      'Le serveur a confirmé la suppression du compte cloud.';

  @override
  String get cloudSync => 'Synchronisation cloud';

  @override
  String get cloudSyncLocalOnly =>
      'Local uniquement. Le cloud est facultatif ; vos données restent sur cet appareil.';

  @override
  String syncSummary(int count, int conflicts) {
    return '$count en attente · $conflicts conflits à résoudre';
  }

  @override
  String get syncFailed => 'La dernière synchronisation doit être réessayée.';

  @override
  String get retrySync => 'Réessayer la synchronisation';

  @override
  String get keepLocalVersion => 'Garder la version de cet appareil';

  @override
  String get useCloudVersion => 'Utiliser la version cloud';

  @override
  String get resolveSyncConflict => 'Choisissez la version à conserver';

  @override
  String get email => 'E-mail';

  @override
  String get password => 'Mot de passe';

  @override
  String get signInWithGoogle => 'Continuer avec Google';

  @override
  String get signInWithApple => 'Continuer avec Apple';

  @override
  String get createAccount => 'Créer un compte';

  @override
  String get books => 'Livres';

  @override
  String get translationVersion => 'Version biblique';

  @override
  String get searchBible => 'Rechercher dans la Bible';

  @override
  String get savedVerses => 'Versets enregistrés';

  @override
  String get highlights => 'Surlignages';

  @override
  String get notes => 'Notes';

  @override
  String get noVerses =>
      'Aucun verset trouvé. Vérifiez la configuration du contenu biblique.';

  @override
  String get noTranslations =>
      'Aucune édition biblique n’est installée pour la lecture hors ligne.';

  @override
  String get sendQuestion => 'Envoyer la question';

  @override
  String get questionHint => 'Que souhaitez-vous comprendre ?';

  @override
  String get readingPlans => 'Parcours de lecture';

  @override
  String get noOfflinePlans =>
      'Aucun parcours hors ligne n’est disponible sur cet appareil.';

  @override
  String days(int count) {
    return '$count jours';
  }

  @override
  String get startPlan => 'Commencer';

  @override
  String completeDay(int day) {
    return 'Terminer le jour $day';
  }

  @override
  String get profileStats => 'Votre parcours de lecture';

  @override
  String get streak => 'Jours consécutifs';

  @override
  String get language => 'Langue';

  @override
  String get signOut => 'Déconnexion';

  @override
  String get enableNotifications => 'Activer les notifications';

  @override
  String get setupTitle => 'Configuration Firebase requise';

  @override
  String get setupDescription =>
      'Ajoutez les fichiers de configuration Firebase pour Android et iOS, puis redémarrez l’application.';

  @override
  String get retry => 'Réessayer';

  @override
  String get error => 'Une erreur est survenue';

  @override
  String get noteHint => 'Ajouter une note personnelle';

  @override
  String get readerSettings => 'Réglages de lecture';

  @override
  String get compareTranslations => 'Comparer les traductions';

  @override
  String get comparisonTranslation => 'Deuxième traduction';

  @override
  String get readerFontSize => 'Taille du texte biblique';

  @override
  String get readerLineHeight => 'Interligne';

  @override
  String get readerMargins => 'Marges de page';

  @override
  String get readerNightMode => 'Lecture nocturne';

  @override
  String get darkMode => 'Mode sombre';

  @override
  String get selectVerses => 'Sélectionner des versets';

  @override
  String get bookmark => 'Signet';

  @override
  String get highlightColor => 'Couleur de surlignage';

  @override
  String get copy => 'Copier';

  @override
  String get share => 'Partager';

  @override
  String get edit => 'Modifier';

  @override
  String get delete => 'Supprimer';

  @override
  String get changeColor => 'Changer la couleur';

  @override
  String get noComparisonTranslation =>
      'Installez une autre édition biblique pour comparer les traductions.';

  @override
  String get verseCopied => 'Passage copié dans le presse-papiers.';
}
