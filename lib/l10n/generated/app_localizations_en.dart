// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'CheapCheap';

  @override
  String get home => 'Home';

  @override
  String get categories => 'Categories';

  @override
  String get profile => 'Profile';

  @override
  String get settings => 'Settings';

  @override
  String get addExpense => 'Add expense';

  @override
  String get addCategory => 'Add category';

  @override
  String get editCategory => 'Edit category';

  @override
  String get cloneCategory => 'Clone category';

  @override
  String get date => 'Date';

  @override
  String get category => 'Category';

  @override
  String get name => 'Name';

  @override
  String get amount => 'Amount';

  @override
  String get income => 'Income';

  @override
  String get expense => 'Expense';

  @override
  String get note => 'Note';

  @override
  String get icon => 'Icon';

  @override
  String get reset => 'Reset';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get importCsv => 'Import CSV';

  @override
  String get exportCsv => 'Export CSV';

  @override
  String get recurrence => 'Recurrence';

  @override
  String get recurrenceNone => 'None';

  @override
  String get recurrenceDaily => 'Daily';

  @override
  String get recurrenceMonthly => 'Monthly';

  @override
  String get recurrenceYearly => 'Yearly';

  @override
  String get recurrencePreview => 'Preview';

  @override
  String recurrencePreviewA11y(String name, String date, String amount) {
    return 'Preview of $name on $date: $amount';
  }

  @override
  String get recurrenceDisableFuturePayments => 'Disable future payments';

  @override
  String get reminder => 'Reminder';

  @override
  String get daysBefore => 'Days before';

  @override
  String get message => 'Message';

  @override
  String get defaultType => 'Default type';

  @override
  String get statFocus => 'Stat focus';

  @override
  String get theme => 'Theme';

  @override
  String get themeMode => 'Theme mode';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeSystem => 'System';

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
  String get language => 'Language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageItalian => 'Italian';

  @override
  String get currency => 'Currency';

  @override
  String get data => 'Data';

  @override
  String get quests => 'Quests';

  @override
  String get level => 'Level';

  @override
  String get exp => 'EXP';

  @override
  String get openCategories => 'Open categories';

  @override
  String get addProfilePicture => 'Add profile picture';

  @override
  String get noExpenses => 'No expenses for this month.';

  @override
  String get defaultLabel => 'Default';

  @override
  String get custom => 'Custom';

  @override
  String get stats => 'Stats';

  @override
  String get available => 'Available';

  @override
  String get done => 'Done';

  @override
  String get dayOfMonth => 'Day of month';

  @override
  String get month => 'Month';

  @override
  String get day => 'Day';

  @override
  String get pickIcon => 'Pick an icon';

  @override
  String get searchIcons => 'Search icons';

  @override
  String get close => 'Close';

  @override
  String get noCategory => 'No category';

  @override
  String get csvExported => 'CSV exported to';

  @override
  String get csvExportedToDownloads => 'CSV exported to Downloads';

  @override
  String get exportToDownloads => 'Export to Downloads';

  @override
  String get exportShare => 'Share export';

  @override
  String get csvImported => 'Imported expenses';

  @override
  String get statStrength => 'Strength';

  @override
  String get statBelly => 'Belly';

  @override
  String get statSpirit => 'Spirit';

  @override
  String get statAdulthood => 'Adulthood';

  @override
  String get statEasygoing => 'Easygoing';

  @override
  String get reminders => 'Reminders';

  @override
  String get addReminder => 'Add reminder';

  @override
  String get editReminder => 'Edit reminder';

  @override
  String get reminderFrequency => 'Frequency';

  @override
  String get reminderDaily => 'Daily';

  @override
  String get reminderWeekly => 'Weekly';

  @override
  String get reminderTime => 'Time';

  @override
  String get reminderMessage => 'Message';

  @override
  String get weekday => 'Weekday';

  @override
  String get notificationToggle => 'Notifications';

  @override
  String get notificationPermissionTitle => 'Allow notifications?';

  @override
  String get notificationPermissionMessage =>
      'CheapCheap needs notification permission to show reminder alerts.';

  @override
  String get exactAlarmPermissionTitle => 'Allow exact alarms?';

  @override
  String get exactAlarmPermissionMessage =>
      'CheapCheap needs exact alarm access to deliver reminder notifications on time. Android will open the app settings.';

  @override
  String get reminderSavedWithoutNotifications =>
      'Reminder saved without notifications. Allow notification access to turn alerts on.';

  @override
  String get reminderSavedWithoutExactAlarm =>
      'Reminder saved without notifications. Allow exact alarm access to turn reminder alerts on.';

  @override
  String get details => 'Details';

  @override
  String get split => 'Split';

  @override
  String get splitEnabled => 'Enable split';

  @override
  String get splitPayments => 'Payments';

  @override
  String get splitFrequency => 'Frequency';

  @override
  String get splitSchedule => 'Split schedule';

  @override
  String get splitMessageDefault => 'Split payment for';

  @override
  String get refund => 'Refund';

  @override
  String get refundDate => 'Refund date';

  @override
  String get refundNote => 'Refund note';

  @override
  String get confirmDelete => 'Delete this expense?';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get monthlyStats => 'Monthly stats';

  @override
  String get currentStats => 'Current expense stats';

  @override
  String get yearOverview => 'Year overview';

  @override
  String get categoryBreakdown => 'Category breakdown';

  @override
  String get total => 'Total';

  @override
  String get net => 'Net';

  @override
  String get percentage => 'Percent';

  @override
  String get delete => 'Delete';

  @override
  String get next => 'Next';

  @override
  String get ok => 'OK';

  @override
  String get questCompleted => 'Quest completed';

  @override
  String get welcomeIntro =>
      'Welcome to CheapCheap! Track your expenses and earn quests to level up. Each expense affects your stats and helps shape your progress.';

  @override
  String get welcomeProfile =>
      'Add your name to start progressing with quests. Quests will not advance until your profile has a name.';

  @override
  String get nextQuestsIn => 'Next quests in';

  @override
  String get refresh => 'Refresh';

  @override
  String get budgetStats => 'Budget stats';

  @override
  String get budgets => 'Budgets';

  @override
  String get monthlyBudgets => 'Monthly budgets';

  @override
  String get annualBudgets => 'Annual budgets';

  @override
  String get addBudget => 'Add budget';

  @override
  String get editBudget => 'Edit budget';

  @override
  String get budgetTitle => 'Title';

  @override
  String get budgetDescription => 'Description';

  @override
  String get budgetAmount => 'Amount';

  @override
  String get budgetEnabled => 'Enabled';

  @override
  String get defaultBudgetSortOrder => 'Default budget sort order';

  @override
  String get sortAscending => 'Ascending';

  @override
  String get sortDescending => 'Descending';

  @override
  String get expenses => 'Expenses';

  @override
  String get back => 'Back';

  @override
  String get allCategories => 'All categories';

  @override
  String get selectCategories => 'Select categories';

  @override
  String get spent => 'Spent';

  @override
  String get remaining => 'Remaining';

  @override
  String get overBudget => 'Over budget';

  @override
  String get confirmDeleteBudget => 'Delete this budget?';

  @override
  String get dateFormat => 'Date format';

  @override
  String get dateFormatDayMonthYear => 'Day/Month/Year';

  @override
  String get dateFormatMonthDayYear => 'Month/Day/Year';

  @override
  String get weekStart => 'Week start';

  @override
  String get weekStartMonday => 'Monday';

  @override
  String get weekStartSunday => 'Sunday';

  @override
  String get checkForUpdates => 'Check for updates';

  @override
  String get updateAvailable => 'Update available';

  @override
  String get noUpdates => 'No updates available';

  @override
  String get download => 'Download';

  @override
  String get later => 'Later';

  @override
  String get updateError => 'Could not check for updates';

  @override
  String get version => 'Version';

  @override
  String get noBudgets => 'No budgets yet.';

  @override
  String get account => 'Account';

  @override
  String get cloudSync => 'Cloud Sync';

  @override
  String get signIn => 'Sign In';

  @override
  String get signUp => 'Sign Up';

  @override
  String get signOut => 'Sign Out';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get syncNow => 'Sync Now';

  @override
  String get lastSynced => 'Last synced';

  @override
  String get syncSuccess => 'Data synced successfully';

  @override
  String get syncError => 'Sync failed. Check your connection.';

  @override
  String get noAccount => 'Not configured';

  @override
  String get never => 'Never';

  @override
  String get justNow => 'Just now';

  @override
  String get signedInAs => 'Signed in as';

  @override
  String get syncData => 'Sync data';

  @override
  String get signInToSync =>
      'Sign in to back up your data to the cloud. Your data is automatically saved once a week.';

  @override
  String get restoreDataTitle => 'Restore data';

  @override
  String get restoreDataMessage =>
      'Your saved data was found on the server. Do you want to restore it? This will replace your current local data.';

  @override
  String get pushDataTitle => 'Upload data';

  @override
  String get pushDataMessage =>
      'No data found on the server. Do you want to upload your current data?';

  @override
  String get restore => 'Restore';

  @override
  String get skip => 'Skip';

  @override
  String get fillAllFields => 'Please fill in all fields.';

  @override
  String get passwordTooShort => 'Password must be at least 6 characters.';

  @override
  String get accountNotConfigured => 'Not configured';

  @override
  String get syncing => 'Syncing...';

  @override
  String get confirmationSentTitle => 'Confirm your email';

  @override
  String get confirmationSentMessage =>
      'A confirmation email has been sent. Please check your inbox and confirm your email address, then sign in.';

  @override
  String get widgetMonthBalanceName => 'Month balance';

  @override
  String get widgetMonthBalanceQuickAddName => 'Month balance with +';

  @override
  String get widgetQuickAddName => 'Add expense shortcut';

  @override
  String get widgetBudgetName => 'Budget';

  @override
  String get widgetMonthBalanceDescription =>
      'Shows the current month\'s balance';

  @override
  String get widgetMonthBalanceQuickAddDescription =>
      'Shows the current month\'s balance with an add expense button';

  @override
  String get widgetQuickAddDescription =>
      'Opens the Add expense form with one tap';

  @override
  String get widgetBudgetDescription =>
      'Shows spending against one selected budget';

  @override
  String get widgets => 'Widgets';

  @override
  String get widgetsDescription =>
      'Add home screen widgets for your balance and budgets.';

  @override
  String get widgetAddToHomeScreen => 'Add to home screen';

  @override
  String get widgetAddMonthBalance => 'Add month balance widget';

  @override
  String get widgetAddMonthBalanceQuickAdd => 'Add month balance with + widget';

  @override
  String get widgetAddQuickAdd => 'Add expense shortcut widget';

  @override
  String get widgetAddBudget => 'Add budget widget';

  @override
  String get widgetPinningUnsupported =>
      'This launcher does not support adding widgets from the app. Long-press an empty area of the home screen, choose Widgets, then CheapCheap.';

  @override
  String get widgetInstalledTitle => 'Placed widgets';

  @override
  String get widgetInstalledEmpty =>
      'No budget widgets are placed on the home screen yet.';

  @override
  String get widgetEdit => 'Edit widget';

  @override
  String get widgetBudgetUnavailable => 'Budget unavailable';

  @override
  String get widgetBudgetUnavailableDescription =>
      'The selected budget was disabled or deleted. Edit the widget to choose another budget.';

  @override
  String get widgetNotConfigured => 'Not configured';

  @override
  String get widgetNotConfiguredDescription =>
      'Open the widget settings to choose a budget.';

  @override
  String get widgetSelectBudget => 'Select budget';

  @override
  String get widgetRepresentation => 'Representation';

  @override
  String get widgetStyleBar => 'Percentage bar';

  @override
  String get widgetStyleGauge => 'Fuel gauge';

  @override
  String get widgetConfigTitle => 'Configure budget widget';

  @override
  String get widgetEditConfigTitle => 'Edit budget widget';

  @override
  String get widgetConfigDescription =>
      'Choose one enabled budget and how to display it.';

  @override
  String get widgetNoEnabledBudgets =>
      'No enabled budget is available. Create or enable a budget to use this widget.';

  @override
  String get widgetGoToBudgets => 'Open budgets';

  @override
  String get widgetRefreshNeeded => 'Open CheapCheap to refresh this widget';

  @override
  String get widgetNoLimit => 'No limit set';

  @override
  String get widgetOverBudget => 'Over budget';

  @override
  String get widgetLimit => 'Limit';

  @override
  String get widgetPeriodMonthly => 'Monthly';

  @override
  String get widgetPeriodAnnual => 'Annual';

  @override
  String get widgetPlaceholder => '—';

  @override
  String get widgetAddExpenseA11y => 'Add expense';

  @override
  String get widgetPreviewSampleMonth => 'December 2026';

  @override
  String get widgetPreviewSamplePositiveAmount => '+€1,250.00';

  @override
  String get widgetPreviewSampleBudgetTitle => 'Groceries';

  @override
  String get widgetPreviewSampleBudgetSpent => 'Spent: €120.00';

  @override
  String get widgetPreviewSampleBudgetLimit => 'Limit: €300.00';

  @override
  String get widgetPreviewSampleBudgetPercent => '40%';

  @override
  String get widgetSaveError =>
      'Could not save the widget configuration. Please try again.';

  @override
  String get widgetConfigLoadError =>
      'Could not open the widget configuration. Please try again.';

  @override
  String widgetBalanceA11y(String month, String amount) {
    return 'Month balance for $month: $amount';
  }

  @override
  String widgetBalancePositiveA11y(String month, String amount) {
    return 'Month balance for $month: positive, $amount';
  }

  @override
  String widgetBalanceNegativeA11y(String month, String amount) {
    return 'Month balance for $month: negative, $amount';
  }

  @override
  String widgetBalanceZeroA11y(String month, String amount) {
    return 'Month balance for $month: zero, $amount';
  }

  @override
  String widgetBudgetA11y(
    String title,
    String spent,
    String limit,
    String percent,
  ) {
    return '$title: $spent spent of $limit, $percent used';
  }

  @override
  String widgetBudgetOverA11y(
    String title,
    String spent,
    String limit,
    String percent,
  ) {
    return '$title: over budget, $spent spent of $limit, $percent used';
  }

  @override
  String widgetBudgetNoLimitA11y(String title) {
    return '$title: no spending limit set';
  }

  @override
  String get trophies => 'Trophies';

  @override
  String get trophyTopExpenseCategoryCurrentMonth => 'Top category this month';

  @override
  String get trophyHighestExpenseCurrentMonth => 'Highest expense this month';

  @override
  String get trophyHighestIncomeAllTime => 'Highest income';

  @override
  String get trophyTopExpenseCategoryAllTime => 'Top category of all time';

  @override
  String get trophyHighestExpenseAllTime => 'Highest expense of all time';

  @override
  String get trophyEmpty => 'No records yet';

  @override
  String get trophyRanking => 'Ranking';

  @override
  String get currentMonth => 'Current month';

  @override
  String get allTime => 'All time';
}
