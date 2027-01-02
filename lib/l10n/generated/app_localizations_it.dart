// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get appName => 'CheapCheap';

  @override
  String get home => 'Home';

  @override
  String get categories => 'Categorie';

  @override
  String get profile => 'Profilo';

  @override
  String get settings => 'Impostazioni';

  @override
  String get addExpense => 'Aggiungi spesa';

  @override
  String get addCategory => 'Aggiungi categoria';

  @override
  String get editCategory => 'Modifica categoria';

  @override
  String get cloneCategory => 'Clona categoria';

  @override
  String get date => 'Data';

  @override
  String get category => 'Categoria';

  @override
  String get name => 'Nome';

  @override
  String get amount => 'Importo';

  @override
  String get income => 'Entrata';

  @override
  String get expense => 'Spesa';

  @override
  String get note => 'Nota';

  @override
  String get icon => 'Icona';

  @override
  String get reset => 'Reset';

  @override
  String get save => 'Salva';

  @override
  String get cancel => 'Annulla';

  @override
  String get importCsv => 'Importa CSV';

  @override
  String get exportCsv => 'Esporta CSV';

  @override
  String get recurrence => 'Ricorrenza';

  @override
  String get recurrenceNone => 'Nessuna';

  @override
  String get recurrenceDaily => 'Giornaliera';

  @override
  String get recurrenceMonthly => 'Mensile';

  @override
  String get recurrenceYearly => 'Annuale';

  @override
  String get recurrencePreview => 'Anteprima';

  @override
  String recurrencePreviewA11y(String name, String date, String amount) {
    return 'Anteprima di $name del $date: $amount';
  }

  @override
  String get recurrenceDisableFuturePayments => 'Disattiva pagamenti futuri';

  @override
  String get reminder => 'Promemoria';

  @override
  String get daysBefore => 'Giorni prima';

  @override
  String get message => 'Messaggio';

  @override
  String get defaultType => 'Tipo predefinito';

  @override
  String get statFocus => 'Stat principale';

  @override
  String get theme => 'Tema';

  @override
  String get themeMode => 'Modalita tema';

  @override
  String get themeLight => 'Chiaro';

  @override
  String get themeDark => 'Scuro';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeMandyRed => 'Mandy Red';

  @override
  String get themeDeepBlue => 'Deep Blue';

  @override
  String get themeMango => 'Mango';

  @override
  String get themeHippieBlue => 'Hippie Blue';

  @override
  String get themeWasabi => 'Wasabi';

  @override
  String get language => 'Lingua';

  @override
  String get languageEnglish => 'Inglese';

  @override
  String get languageItalian => 'Italiano';

  @override
  String get currency => 'Valuta';

  @override
  String get data => 'Dati';

  @override
  String get quests => 'Quest';

  @override
  String get level => 'Livello';

  @override
  String get exp => 'ESP';

  @override
  String get openCategories => 'Apri categorie';

  @override
  String get addProfilePicture => 'Aggiungi immagine profilo';

  @override
  String get noExpenses => 'Nessuna spesa per questo mese.';

  @override
  String get defaultLabel => 'Predefinita';

  @override
  String get custom => 'Personalizzata';

  @override
  String get stats => 'Statistiche';

  @override
  String get available => 'Disponibile';

  @override
  String get done => 'Completata';

  @override
  String get dayOfMonth => 'Giorno del mese';

  @override
  String get month => 'Mese';

  @override
  String get day => 'Giorno';

  @override
  String get pickIcon => 'Scegli un icona';

  @override
  String get searchIcons => 'Cerca icone';

  @override
  String get close => 'Chiudi';

  @override
  String get noCategory => 'Nessuna categoria';

  @override
  String get csvExported => 'CSV esportato in';

  @override
  String get csvExportedToDownloads => 'CSV esportato in Download';

  @override
  String get exportToDownloads => 'Esporta in Download';

  @override
  String get exportShare => 'Condividi esportazione';

  @override
  String get csvImported => 'Spese importate';

  @override
  String get statStrength => 'Forza';

  @override
  String get statBelly => 'Pancia';

  @override
  String get statSpirit => 'Spirito';

  @override
  String get statAdulthood => 'Maturita';

  @override
  String get statEasygoing => 'Serenita';

  @override
  String get reminders => 'Promemoria';

  @override
  String get addReminder => 'Aggiungi promemoria';

  @override
  String get editReminder => 'Modifica promemoria';

  @override
  String get reminderFrequency => 'Frequenza';

  @override
  String get reminderDaily => 'Giornaliero';

  @override
  String get reminderWeekly => 'Settimanale';

  @override
  String get reminderTime => 'Orario';

  @override
  String get reminderMessage => 'Messaggio';

  @override
  String get weekday => 'Giorno della settimana';

  @override
  String get notificationToggle => 'Notifiche';

  @override
  String get notificationPermissionTitle => 'Consentire le notifiche?';

  @override
  String get notificationPermissionMessage =>
      'CheapCheap ha bisogno del permesso per le notifiche per mostrare gli avvisi dei promemoria.';

  @override
  String get exactAlarmPermissionTitle => 'Consentire gli allarmi precisi?';

  @override
  String get exactAlarmPermissionMessage =>
      'CheapCheap ha bisogno dell\'accesso agli allarmi precisi per consegnare i promemoria all\'orario corretto. Android aprira le impostazioni dell\'app.';

  @override
  String get reminderSavedWithoutNotifications =>
      'Promemoria salvato senza notifiche. Consenti l\'accesso alle notifiche per attivare gli avvisi.';

  @override
  String get reminderSavedWithoutExactAlarm =>
      'Promemoria salvato senza notifiche. Consenti l\'accesso agli allarmi precisi per attivare gli avvisi dei promemoria.';

  @override
  String get details => 'Dettagli';

  @override
  String get split => 'Rateizzazione';

  @override
  String get splitEnabled => 'Abilita rate';

  @override
  String get splitPayments => 'Numero rate';

  @override
  String get splitFrequency => 'Frequenza';

  @override
  String get splitSchedule => 'Piano rate';

  @override
  String get splitMessageDefault => 'Rata per';

  @override
  String get refund => 'Rimborso';

  @override
  String get refundDate => 'Data rimborso';

  @override
  String get refundNote => 'Nota rimborso';

  @override
  String get confirmDelete => 'Eliminare questa spesa?';

  @override
  String get yes => 'Si';

  @override
  String get no => 'No';

  @override
  String get monthlyStats => 'Statistiche mensili';

  @override
  String get currentStats => 'Statistiche spese correnti';

  @override
  String get yearOverview => 'Panoramica annuale';

  @override
  String get categoryBreakdown => 'Ripartizione categorie';

  @override
  String get total => 'Totale';

  @override
  String get net => 'Netto';

  @override
  String get percentage => 'Percentuale';

  @override
  String get delete => 'Elimina';

  @override
  String get next => 'Avanti';

  @override
  String get ok => 'OK';

  @override
  String get questCompleted => 'Quest completata';

  @override
  String get welcomeIntro =>
      'Benvenuto in CheapCheap! Traccia le spese e completa le quest per salire di livello. Ogni spesa influisce sulle statistiche e ti aiuta a progredire.';

  @override
  String get welcomeProfile =>
      'Aggiungi il tuo nome per iniziare a progredire con le quest. Le quest non avanzano finche il profilo non ha un nome.';

  @override
  String get nextQuestsIn => 'Prossime quest tra';

  @override
  String get refresh => 'Aggiorna';

  @override
  String get budgetStats => 'Statistiche budget';

  @override
  String get budgets => 'Budget';

  @override
  String get monthlyBudgets => 'Budget mensili';

  @override
  String get annualBudgets => 'Budget annuali';

  @override
  String get addBudget => 'Aggiungi budget';

  @override
  String get editBudget => 'Modifica budget';

  @override
  String get budgetTitle => 'Titolo';

  @override
  String get budgetDescription => 'Descrizione';

  @override
  String get budgetAmount => 'Importo';

  @override
  String get budgetEnabled => 'Abilitato';

  @override
  String get defaultBudgetSortOrder => 'Ordinamento budget predefinito';

  @override
  String get sortAscending => 'Crescente';

  @override
  String get sortDescending => 'Decrescente';

  @override
  String get expenses => 'Spese';

  @override
  String get back => 'Indietro';

  @override
  String get allCategories => 'Tutte le categorie';

  @override
  String get selectCategories => 'Seleziona categorie';

  @override
  String get spent => 'Speso';

  @override
  String get remaining => 'Rimanente';

  @override
  String get overBudget => 'Over budget';

  @override
  String get confirmDeleteBudget => 'Eliminare questo budget?';

  @override
  String get dateFormat => 'Formato data';

  @override
  String get dateFormatDayMonthYear => 'Giorno/Mese/Anno';

  @override
  String get dateFormatMonthDayYear => 'Mese/Giorno/Anno';

  @override
  String get weekStart => 'Inizio settimana';

  @override
  String get weekStartMonday => 'Lunedi';

  @override
  String get weekStartSunday => 'Domenica';

  @override
  String get checkForUpdates => 'Controlla aggiornamenti';

  @override
  String get updateAvailable => 'Aggiornamento disponibile';

  @override
  String get noUpdates => 'Nessun aggiornamento disponibile';

  @override
  String get download => 'Scarica';

  @override
  String get later => 'Piu tardi';

  @override
  String get updateError => 'Impossibile controllare gli aggiornamenti';

  @override
  String get version => 'Versione';

  @override
  String get noBudgets => 'Nessun budget.';

  @override
  String get account => 'Account';

  @override
  String get cloudSync => 'Cloud Sync';

  @override
  String get signIn => 'Accedi';

  @override
  String get signUp => 'Registrati';

  @override
  String get signOut => 'Esci';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get syncNow => 'Sincronizza ora';

  @override
  String get lastSynced => 'Ultima sincronizzazione';

  @override
  String get syncSuccess => 'Dati sincronizzati con successo';

  @override
  String get syncError => 'Sincronizzazione fallita. Controlla la connessione.';

  @override
  String get noAccount => 'Non configurato';

  @override
  String get never => 'Mai';

  @override
  String get justNow => 'Adesso';

  @override
  String get signedInAs => 'Accesso come';

  @override
  String get syncData => 'Sincronizza dati';

  @override
  String get signInToSync =>
      'Accedi per salvare i tuoi dati sul cloud. I dati vengono salvati automaticamente una volta a settimana.';

  @override
  String get restoreDataTitle => 'Ripristina dati';

  @override
  String get restoreDataMessage =>
      'I tuoi dati salvati sono stati trovati sul server. Vuoi ripristinarli? Questo sostituirà i tuoi dati locali attuali.';

  @override
  String get pushDataTitle => 'Carica dati';

  @override
  String get pushDataMessage =>
      'Nessun dato trovato sul server. Vuoi caricare i tuoi dati attuali?';

  @override
  String get restore => 'Ripristina';

  @override
  String get skip => 'Salta';

  @override
  String get fillAllFields => 'Compila tutti i campi.';

  @override
  String get passwordTooShort =>
      'La password deve essere di almeno 6 caratteri.';

  @override
  String get accountNotConfigured => 'Non configurato';

  @override
  String get syncing => 'Sincronizzazione...';

  @override
  String get confirmationSentTitle => 'Conferma la tua email';

  @override
  String get confirmationSentMessage =>
      'Una email di conferma è stata inviata. Controlla la tua casella di posta e conferma il tuo indirizzo email, poi accedi.';

  @override
  String get widgetMonthBalanceName => 'Saldo del mese';

  @override
  String get widgetMonthBalanceQuickAddName => 'Saldo del mese con +';

  @override
  String get widgetQuickAddName => 'Scorciatoia aggiungi spesa';

  @override
  String get widgetBudgetName => 'Budget';

  @override
  String get widgetMonthBalanceDescription =>
      'Mostra il saldo del mese corrente';

  @override
  String get widgetMonthBalanceQuickAddDescription =>
      'Mostra il saldo del mese corrente con un pulsante per aggiungere una spesa';

  @override
  String get widgetQuickAddDescription =>
      'Apre il modulo Aggiungi spesa con un tocco';

  @override
  String get widgetBudgetDescription =>
      'Mostra la spesa rispetto a un budget selezionato';

  @override
  String get widgets => 'Widget';

  @override
  String get widgetsDescription =>
      'Aggiungi widget per la schermata Home per saldo e budget.';

  @override
  String get widgetAddToHomeScreen => 'Aggiungi alla schermata Home';

  @override
  String get widgetAddMonthBalance => 'Aggiungi widget saldo mese';

  @override
  String get widgetAddMonthBalanceQuickAdd =>
      'Aggiungi widget saldo mese con +';

  @override
  String get widgetAddQuickAdd => 'Aggiungi scorciatoia aggiungi spesa';

  @override
  String get widgetAddBudget => 'Aggiungi widget budget';

  @override
  String get widgetPinningUnsupported =>
      'Questo launcher non supporta l\'aggiunta di widget dall\'app. Tieni premuto uno spazio vuoto della schermata Home, scegli Widget, poi CheapCheap.';

  @override
  String get widgetInstalledTitle => 'Widget aggiunti';

  @override
  String get widgetInstalledEmpty =>
      'Nessun widget budget è ancora aggiunto alla schermata Home.';

  @override
  String get widgetEdit => 'Modifica widget';

  @override
  String get widgetBudgetUnavailable => 'Budget non disponibile';

  @override
  String get widgetBudgetUnavailableDescription =>
      'Il budget selezionato è stato disabilitato o eliminato. Modifica il widget per scegliere un altro budget.';

  @override
  String get widgetNotConfigured => 'Non configurato';

  @override
  String get widgetNotConfiguredDescription =>
      'Apri le impostazioni del widget per scegliere un budget.';

  @override
  String get widgetSelectBudget => 'Seleziona budget';

  @override
  String get widgetRepresentation => 'Rappresentazione';

  @override
  String get widgetStyleBar => 'Barra percentuale';

  @override
  String get widgetStyleGauge => 'Indicatore carburante';

  @override
  String get widgetConfigTitle => 'Configura widget budget';

  @override
  String get widgetEditConfigTitle => 'Modifica widget budget';

  @override
  String get widgetConfigDescription =>
      'Scegli un budget abilitato e come visualizzarlo.';

  @override
  String get widgetNoEnabledBudgets =>
      'Nessun budget abilitato disponibile. Crea o abilita un budget per usare questo widget.';

  @override
  String get widgetGoToBudgets => 'Apri budget';

  @override
  String get widgetRefreshNeeded =>
      'Apri CheapCheap per aggiornare questo widget';

  @override
  String get widgetNoLimit => 'Nessun limite impostato';

  @override
  String get widgetOverBudget => 'Budget superato';

  @override
  String get widgetLimit => 'Limite';

  @override
  String get widgetPeriodMonthly => 'Mensile';

  @override
  String get widgetPeriodAnnual => 'Annuale';

  @override
  String get widgetPlaceholder => '—';

  @override
  String get widgetAddExpenseA11y => 'Aggiungi spesa';

  @override
  String get widgetPreviewSampleMonth => 'Dicembre 2026';

  @override
  String get widgetPreviewSamplePositiveAmount => '+1.250,00 €';

  @override
  String get widgetPreviewSampleBudgetTitle => 'Spesa';

  @override
  String get widgetPreviewSampleBudgetSpent => 'Spesi: 120,00 €';

  @override
  String get widgetPreviewSampleBudgetLimit => 'Limite: 300,00 €';

  @override
  String get widgetPreviewSampleBudgetPercent => '40%';

  @override
  String get widgetSaveError =>
      'Impossibile salvare la configurazione del widget. Riprova.';

  @override
  String get widgetConfigLoadError =>
      'Impossibile aprire la configurazione del widget. Riprova.';

  @override
  String widgetBalanceA11y(String month, String amount) {
    return 'Saldo del mese per $month: $amount';
  }

  @override
  String widgetBalancePositiveA11y(String month, String amount) {
    return 'Saldo del mese per $month: positivo, $amount';
  }

  @override
  String widgetBalanceNegativeA11y(String month, String amount) {
    return 'Saldo del mese per $month: negativo, $amount';
  }

  @override
  String widgetBalanceZeroA11y(String month, String amount) {
    return 'Saldo del mese per $month: zero, $amount';
  }

  @override
  String widgetBudgetA11y(
    String title,
    String spent,
    String limit,
    String percent,
  ) {
    return '$title: $spent spesi su $limit, $percent utilizzato';
  }

  @override
  String widgetBudgetOverA11y(
    String title,
    String spent,
    String limit,
    String percent,
  ) {
    return '$title: budget superato, $spent spesi su $limit, $percent utilizzato';
  }

  @override
  String widgetBudgetNoLimitA11y(String title) {
    return '$title: nessun limite di spesa impostato';
  }

  @override
  String get trophies => 'Trofei';

  @override
  String get trophyTopExpenseCategoryCurrentMonth => 'Categoria top del mese';

  @override
  String get trophyHighestExpenseCurrentMonth => 'Spesa più alta del mese';

  @override
  String get trophyHighestIncomeAllTime => 'Entrata più alta';

  @override
  String get trophyTopExpenseCategoryAllTime => 'Categoria top di sempre';

  @override
  String get trophyHighestExpenseAllTime => 'Spesa più alta di sempre';

  @override
  String get trophyEmpty => 'Nessun record';

  @override
  String get trophyRanking => 'Classifica';

  @override
  String get currentMonth => 'Mese corrente';

  @override
  String get allTime => 'Tutti i mesi';
}
