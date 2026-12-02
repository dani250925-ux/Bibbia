// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'Bible AI';

  @override
  String get home => 'Início';

  @override
  String get bible => 'Bíblia';

  @override
  String get assistant => 'Perguntar à IA';

  @override
  String get plans => 'Planos';

  @override
  String get search => 'Pesquisar';

  @override
  String get searchHint => 'Pesquise palavras ou frases';

  @override
  String get searchInstructions =>
      'Pesquise palavras ou frases na versão bíblica selecionada.';

  @override
  String get searchNoResults =>
      'Nenhum versículo correspondente foi encontrado.';

  @override
  String get profile => 'Perfil';

  @override
  String get verseOfTheDay => 'Versículo do dia';

  @override
  String get continueReading => 'Continuar a leitura';

  @override
  String get askAnything => 'Pergunte qualquer coisa sobre a Bíblia';

  @override
  String get welcome =>
      'Um pouco de tempo na Palavra pode transformar o seu dia.';

  @override
  String get loading => 'Carregando…';

  @override
  String get signIn => 'Entrar';

  @override
  String get linkLocalData =>
      'Vincular os dados locais deste dispositivo a esta conta (sem mesclá-los)';

  @override
  String get cloudAccountUnavailable =>
      'As contas na nuvem estão indisponíveis. Os recursos locais continuam funcionando neste dispositivo.';

  @override
  String get exportData => 'Exportar meus dados';

  @override
  String get exportCopied =>
      'A exportação privada foi copiada para a área de transferência.';

  @override
  String get deleteData => 'Excluir meus dados';

  @override
  String get deleteDataConfirm =>
      'Os dados privados deste dispositivo serão excluídos imediatamente. Se houver vínculo, a exclusão na nuvem ficará pendente até confirmação do servidor.';

  @override
  String get localDataDeleted => 'Os dados privados locais foram excluídos.';

  @override
  String get cloudDeletionPending =>
      'Os dados locais foram excluídos; a exclusão na nuvem aguarda confirmação do servidor.';

  @override
  String get cloudDeletionConfirmed =>
      'O servidor confirmou a exclusão da conta na nuvem.';

  @override
  String get cloudSync => 'Sincronização na nuvem';

  @override
  String get cloudSyncLocalOnly =>
      'Somente local. A nuvem é opcional; seus dados ficam neste dispositivo.';

  @override
  String syncSummary(int count, int conflicts) {
    return '$count pendentes · $conflicts conflitos precisam de escolha';
  }

  @override
  String get syncFailed =>
      'A última tentativa de sincronização precisa ser repetida.';

  @override
  String get retrySync => 'Tentar sincronizar novamente';

  @override
  String get keepLocalVersion => 'Manter a versão deste dispositivo';

  @override
  String get useCloudVersion => 'Usar a versão da nuvem';

  @override
  String get resolveSyncConflict => 'Escolha qual versão manter';

  @override
  String get email => 'E-mail';

  @override
  String get password => 'Senha';

  @override
  String get signInWithGoogle => 'Continuar com Google';

  @override
  String get signInWithApple => 'Continuar com Apple';

  @override
  String get createAccount => 'Criar conta';

  @override
  String get books => 'Livros';

  @override
  String get translationVersion => 'Versão bíblica';

  @override
  String get searchBible => 'Pesquisar na Bíblia';

  @override
  String get savedVerses => 'Versículos salvos';

  @override
  String get highlights => 'Destaques';

  @override
  String get notes => 'Anotações';

  @override
  String get noVerses =>
      'Nenhum versículo encontrado. Verifique a configuração do conteúdo.';

  @override
  String get noTranslations =>
      'Nenhuma edição bíblica está instalada para leitura offline.';

  @override
  String get sendQuestion => 'Enviar pergunta';

  @override
  String get questionHint => 'O que você gostaria de compreender?';

  @override
  String get readingPlans => 'Planos de leitura';

  @override
  String get noOfflinePlans =>
      'Nenhum plano de leitura offline está disponível neste dispositivo.';

  @override
  String days(int count) {
    return '$count dias';
  }

  @override
  String get startPlan => 'Iniciar plano';

  @override
  String completeDay(int day) {
    return 'Concluir o dia $day';
  }

  @override
  String get profileStats => 'Sua jornada de leitura';

  @override
  String get streak => 'Dias consecutivos';

  @override
  String get language => 'Idioma';

  @override
  String get signOut => 'Sair';

  @override
  String get enableNotifications => 'Ativar notificações';

  @override
  String get setupTitle => 'Configuração do Firebase necessária';

  @override
  String get setupDescription =>
      'Adicione os arquivos de configuração do Firebase para Android e iOS e reinicie o aplicativo.';

  @override
  String get retry => 'Tentar novamente';

  @override
  String get error => 'Algo deu errado';

  @override
  String get noteHint => 'Adicionar uma nota pessoal';

  @override
  String get readerSettings => 'Configurações de leitura';

  @override
  String get compareTranslations => 'Comparar traduções';

  @override
  String get comparisonTranslation => 'Segunda tradução';

  @override
  String get readerFontSize => 'Tamanho do texto bíblico';

  @override
  String get readerLineHeight => 'Espaçamento entre linhas';

  @override
  String get readerMargins => 'Margens da página';

  @override
  String get readerNightMode => 'Leitura noturna';

  @override
  String get darkMode => 'Modo escuro';

  @override
  String get selectVerses => 'Selecionar versículos';

  @override
  String get bookmark => 'Marcador';

  @override
  String get highlightColor => 'Cor do destaque';

  @override
  String get copy => 'Copiar';

  @override
  String get share => 'Compartilhar';

  @override
  String get edit => 'Editar';

  @override
  String get delete => 'Excluir';

  @override
  String get changeColor => 'Alterar cor';

  @override
  String get noComparisonTranslation =>
      'Instale outra edição bíblica para comparar traduções.';

  @override
  String get verseCopied => 'Trecho copiado para a área de transferência.';
}
