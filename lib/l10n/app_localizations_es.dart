// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Bible AI';

  @override
  String get home => 'Inicio';

  @override
  String get bible => 'Biblia';

  @override
  String get assistant => 'Preguntar a la IA';

  @override
  String get plans => 'Planes';

  @override
  String get search => 'Buscar';

  @override
  String get searchHint => 'Busca palabras o frases';

  @override
  String get searchInstructions =>
      'Busca palabras o frases en la versión bíblica seleccionada.';

  @override
  String get searchNoResults => 'No se encontraron versículos coincidentes.';

  @override
  String get profile => 'Perfil';

  @override
  String get verseOfTheDay => 'Versículo del día';

  @override
  String get continueReading => 'Seguir leyendo';

  @override
  String get askAnything => 'Pregunta lo que quieras sobre la Biblia';

  @override
  String get welcome =>
      'Un poco de tiempo en la Palabra puede cambiar todo tu día.';

  @override
  String get loading => 'Cargando…';

  @override
  String get signIn => 'Iniciar sesión';

  @override
  String get linkLocalData =>
      'Vincular los datos locales de este dispositivo a esta cuenta (sin fusionarlos)';

  @override
  String get cloudAccountUnavailable =>
      'Las cuentas en la nube no están disponibles. Las funciones locales siguen disponibles en este dispositivo.';

  @override
  String get exportData => 'Exportar mis datos';

  @override
  String get exportCopied => 'La exportación privada se copió al portapapeles.';

  @override
  String get deleteData => 'Eliminar mis datos';

  @override
  String get deleteDataConfirm =>
      'Los datos privados de este dispositivo se eliminarán ahora. La eliminación en la nube, si está vinculada, queda pendiente de confirmación del servidor.';

  @override
  String get localDataDeleted => 'Se eliminaron los datos privados locales.';

  @override
  String get cloudDeletionPending =>
      'Los datos locales se eliminaron; la eliminación en la nube espera la confirmación del servidor.';

  @override
  String get cloudDeletionConfirmed =>
      'El servidor confirmó la eliminación de la cuenta en la nube.';

  @override
  String get cloudSync => 'Sincronización en la nube';

  @override
  String get cloudSyncLocalOnly =>
      'Solo local. La nube es opcional; tus datos permanecen en este dispositivo.';

  @override
  String syncSummary(int count, int conflicts) {
    return '$count pendientes · $conflicts conflictos por resolver';
  }

  @override
  String get syncFailed =>
      'El último intento de sincronización necesita reintentarse.';

  @override
  String get retrySync => 'Reintentar sincronización';

  @override
  String get keepLocalVersion => 'Conservar la versión de este dispositivo';

  @override
  String get useCloudVersion => 'Usar la versión de la nube';

  @override
  String get resolveSyncConflict => 'Elige qué versión conservar';

  @override
  String get email => 'Correo electrónico';

  @override
  String get password => 'Contraseña';

  @override
  String get signInWithGoogle => 'Continuar con Google';

  @override
  String get signInWithApple => 'Continuar con Apple';

  @override
  String get createAccount => 'Crear cuenta';

  @override
  String get books => 'Libros';

  @override
  String get translationVersion => 'Versión bíblica';

  @override
  String get searchBible => 'Buscar en la Biblia';

  @override
  String get savedVerses => 'Versículos guardados';

  @override
  String get highlights => 'Resaltados';

  @override
  String get notes => 'Notas';

  @override
  String get noVerses =>
      'No se encontraron versículos. Revisa la configuración del contenido.';

  @override
  String get noTranslations =>
      'No hay ninguna edición bíblica instalada para leer sin conexión.';

  @override
  String get sendQuestion => 'Enviar pregunta';

  @override
  String get questionHint => '¿Qué te gustaría comprender?';

  @override
  String get readingPlans => 'Planes de lectura';

  @override
  String get noOfflinePlans =>
      'No hay planes de lectura sin conexión disponibles en este dispositivo.';

  @override
  String days(int count) {
    return '$count días';
  }

  @override
  String get startPlan => 'Empezar plan';

  @override
  String completeDay(int day) {
    return 'Completar el día $day';
  }

  @override
  String get profileStats => 'Tu recorrido de lectura';

  @override
  String get streak => 'Días seguidos';

  @override
  String get language => 'Idioma';

  @override
  String get signOut => 'Cerrar sesión';

  @override
  String get enableNotifications => 'Activar notificaciones';

  @override
  String get setupTitle => 'Se necesita configurar Firebase';

  @override
  String get setupDescription =>
      'Añade los archivos de configuración de Firebase para Android e iOS y reinicia la aplicación.';

  @override
  String get retry => 'Reintentar';

  @override
  String get error => 'Algo salió mal';

  @override
  String get noteHint => 'Añade una nota personal';

  @override
  String get readerSettings => 'Ajustes de lectura';

  @override
  String get compareTranslations => 'Comparar traducciones';

  @override
  String get comparisonTranslation => 'Segunda traducción';

  @override
  String get readerFontSize => 'Tamaño del texto bíblico';

  @override
  String get readerLineHeight => 'Espaciado entre líneas';

  @override
  String get readerMargins => 'Márgenes de página';

  @override
  String get readerNightMode => 'Lectura nocturna';

  @override
  String get darkMode => 'Modo oscuro';

  @override
  String get selectVerses => 'Seleccionar versículos';

  @override
  String get bookmark => 'Marcador';

  @override
  String get highlightColor => 'Color de resaltado';

  @override
  String get copy => 'Copiar';

  @override
  String get share => 'Compartir';

  @override
  String get edit => 'Editar';

  @override
  String get delete => 'Eliminar';

  @override
  String get changeColor => 'Cambiar color';

  @override
  String get noComparisonTranslation =>
      'Instala otra edición bíblica para comparar traducciones.';

  @override
  String get verseCopied => 'Pasaje copiado al portapapeles.';
}
