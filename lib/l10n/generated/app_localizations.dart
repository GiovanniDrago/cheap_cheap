import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('en'),
    Locale('it'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'CheapCheap'**
  String get appName;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @addExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get addExpense;

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get addCategory;

  /// No description provided for @editCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get editCategory;

  /// No description provided for @cloneCategory.
  ///
  /// In en, this message translates to:
  /// **'Clone category'**
  String get cloneCategory;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @income.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get income;

  /// No description provided for @expense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get expense;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @icon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get icon;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @importCsv.
  ///
  /// In en, this message translates to:
  /// **'Import CSV'**
  String get importCsv;

  /// No description provided for @exportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get exportCsv;

  /// No description provided for @recurrence.
  ///
  /// In en, this message translates to:
  /// **'Recurrence'**
  String get recurrence;

  /// No description provided for @recurrenceNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get recurrenceNone;

  /// No description provided for @recurrenceDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get recurrenceDaily;

  /// No description provided for @recurrenceMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get recurrenceMonthly;

  /// No description provided for @recurrenceYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get recurrenceYearly;

  /// No description provided for @recurrencePreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get recurrencePreview;

  /// Accessibility label for a recurring transaction preview
  ///
  /// In en, this message translates to:
  /// **'Preview of {name} on {date}: {amount}'**
  String recurrencePreviewA11y(String name, String date, String amount);

  /// No description provided for @recurrenceDisableFuturePayments.
  ///
  /// In en, this message translates to:
  /// **'Disable future payments'**
  String get recurrenceDisableFuturePayments;

  /// No description provided for @reminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get reminder;

  /// No description provided for @daysBefore.
  ///
  /// In en, this message translates to:
  /// **'Days before'**
  String get daysBefore;

  /// No description provided for @message.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get message;

  /// No description provided for @defaultType.
  ///
  /// In en, this message translates to:
  /// **'Default type'**
  String get defaultType;

  /// No description provided for @statFocus.
  ///
  /// In en, this message translates to:
  /// **'Stat focus'**
  String get statFocus;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeMode.
  ///
  /// In en, this message translates to:
  /// **'Theme mode'**
  String get themeMode;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeMandyRed.
  ///
  /// In en, this message translates to:
  /// **'Mandy Red'**
  String get themeMandyRed;

  /// No description provided for @themeDeepBlue.
  ///
  /// In en, this message translates to:
  /// **'Deep Blue'**
  String get themeDeepBlue;

  /// No description provided for @themeMango.
  ///
  /// In en, this message translates to:
  /// **'Mango'**
  String get themeMango;

  /// No description provided for @themeHippieBlue.
  ///
  /// In en, this message translates to:
  /// **'Hippie Blue'**
  String get themeHippieBlue;

  /// No description provided for @themeWasabi.
  ///
  /// In en, this message translates to:
  /// **'Wasabi'**
  String get themeWasabi;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageItalian.
  ///
  /// In en, this message translates to:
  /// **'Italian'**
  String get languageItalian;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// No description provided for @data.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get data;

  /// No description provided for @quests.
  ///
  /// In en, this message translates to:
  /// **'Quests'**
  String get quests;

  /// No description provided for @level.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get level;

  /// No description provided for @exp.
  ///
  /// In en, this message translates to:
  /// **'EXP'**
  String get exp;

  /// No description provided for @openCategories.
  ///
  /// In en, this message translates to:
  /// **'Open categories'**
  String get openCategories;

  /// No description provided for @addProfilePicture.
  ///
  /// In en, this message translates to:
  /// **'Add profile picture'**
  String get addProfilePicture;

  /// No description provided for @noExpenses.
  ///
  /// In en, this message translates to:
  /// **'No expenses for this month.'**
  String get noExpenses;

  /// No description provided for @defaultLabel.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get defaultLabel;

  /// No description provided for @custom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get custom;

  /// No description provided for @stats.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get stats;

  /// No description provided for @available.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get available;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @dayOfMonth.
  ///
  /// In en, this message translates to:
  /// **'Day of month'**
  String get dayOfMonth;

  /// No description provided for @month.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get month;

  /// No description provided for @day.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get day;

  /// No description provided for @pickIcon.
  ///
  /// In en, this message translates to:
  /// **'Pick an icon'**
  String get pickIcon;

  /// No description provided for @searchIcons.
  ///
  /// In en, this message translates to:
  /// **'Search icons'**
  String get searchIcons;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @noCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get noCategory;

  /// No description provided for @csvExported.
  ///
  /// In en, this message translates to:
  /// **'CSV exported to'**
  String get csvExported;

  /// No description provided for @csvExportedToDownloads.
  ///
  /// In en, this message translates to:
  /// **'CSV exported to Downloads'**
  String get csvExportedToDownloads;

  /// No description provided for @exportToDownloads.
  ///
  /// In en, this message translates to:
  /// **'Export to Downloads'**
  String get exportToDownloads;

  /// No description provided for @exportShare.
  ///
  /// In en, this message translates to:
  /// **'Share export'**
  String get exportShare;

  /// No description provided for @csvImported.
  ///
  /// In en, this message translates to:
  /// **'Imported expenses'**
  String get csvImported;

  /// No description provided for @statStrength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get statStrength;

  /// No description provided for @statBelly.
  ///
  /// In en, this message translates to:
  /// **'Belly'**
  String get statBelly;

  /// No description provided for @statSpirit.
  ///
  /// In en, this message translates to:
  /// **'Spirit'**
  String get statSpirit;

  /// No description provided for @statAdulthood.
  ///
  /// In en, this message translates to:
  /// **'Adulthood'**
  String get statAdulthood;

  /// No description provided for @statEasygoing.
  ///
  /// In en, this message translates to:
  /// **'Easygoing'**
  String get statEasygoing;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @addReminder.
  ///
  /// In en, this message translates to:
  /// **'Add reminder'**
  String get addReminder;

  /// No description provided for @editReminder.
  ///
  /// In en, this message translates to:
  /// **'Edit reminder'**
  String get editReminder;

  /// No description provided for @reminderFrequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get reminderFrequency;

  /// No description provided for @reminderDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get reminderDaily;

  /// No description provided for @reminderWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get reminderWeekly;

  /// No description provided for @reminderTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get reminderTime;

  /// No description provided for @reminderMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get reminderMessage;

  /// No description provided for @weekday.
  ///
  /// In en, this message translates to:
  /// **'Weekday'**
  String get weekday;

  /// No description provided for @notificationToggle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationToggle;

  /// No description provided for @notificationPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications?'**
  String get notificationPermissionTitle;

  /// No description provided for @notificationPermissionMessage.
  ///
  /// In en, this message translates to:
  /// **'CheapCheap needs notification permission to show reminder alerts.'**
  String get notificationPermissionMessage;

  /// No description provided for @exactAlarmPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow exact alarms?'**
  String get exactAlarmPermissionTitle;

  /// No description provided for @exactAlarmPermissionMessage.
  ///
  /// In en, this message translates to:
  /// **'CheapCheap needs exact alarm access to deliver reminder notifications on time. Android will open the app settings.'**
  String get exactAlarmPermissionMessage;

  /// No description provided for @reminderSavedWithoutNotifications.
  ///
  /// In en, this message translates to:
  /// **'Reminder saved without notifications. Allow notification access to turn alerts on.'**
  String get reminderSavedWithoutNotifications;

  /// No description provided for @reminderSavedWithoutExactAlarm.
  ///
  /// In en, this message translates to:
  /// **'Reminder saved without notifications. Allow exact alarm access to turn reminder alerts on.'**
  String get reminderSavedWithoutExactAlarm;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @split.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get split;

  /// No description provided for @splitEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enable split'**
  String get splitEnabled;

  /// No description provided for @splitPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get splitPayments;

  /// No description provided for @splitFrequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get splitFrequency;

  /// No description provided for @splitSchedule.
  ///
  /// In en, this message translates to:
  /// **'Split schedule'**
  String get splitSchedule;

  /// No description provided for @splitMessageDefault.
  ///
  /// In en, this message translates to:
  /// **'Split payment for'**
  String get splitMessageDefault;

  /// No description provided for @refund.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get refund;

  /// No description provided for @refundDate.
  ///
  /// In en, this message translates to:
  /// **'Refund date'**
  String get refundDate;

  /// No description provided for @refundNote.
  ///
  /// In en, this message translates to:
  /// **'Refund note'**
  String get refundNote;

  /// No description provided for @confirmDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete this expense?'**
  String get confirmDelete;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @monthlyStats.
  ///
  /// In en, this message translates to:
  /// **'Monthly stats'**
  String get monthlyStats;

  /// No description provided for @currentStats.
  ///
  /// In en, this message translates to:
  /// **'Current expense stats'**
  String get currentStats;

  /// No description provided for @yearOverview.
  ///
  /// In en, this message translates to:
  /// **'Year overview'**
  String get yearOverview;

  /// No description provided for @categoryBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Category breakdown'**
  String get categoryBreakdown;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @net.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get net;

  /// No description provided for @percentage.
  ///
  /// In en, this message translates to:
  /// **'Percent'**
  String get percentage;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @questCompleted.
  ///
  /// In en, this message translates to:
  /// **'Quest completed'**
  String get questCompleted;

  /// No description provided for @welcomeIntro.
  ///
  /// In en, this message translates to:
  /// **'Welcome to CheapCheap! Track your expenses and earn quests to level up. Each expense affects your stats and helps shape your progress.'**
  String get welcomeIntro;

  /// No description provided for @welcomeProfile.
  ///
  /// In en, this message translates to:
  /// **'Add your name to start progressing with quests. Quests will not advance until your profile has a name.'**
  String get welcomeProfile;

  /// No description provided for @nextQuestsIn.
  ///
  /// In en, this message translates to:
  /// **'Next quests in'**
  String get nextQuestsIn;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @budgetStats.
  ///
  /// In en, this message translates to:
  /// **'Budget stats'**
  String get budgetStats;

  /// No description provided for @budgets.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get budgets;

  /// No description provided for @monthlyBudgets.
  ///
  /// In en, this message translates to:
  /// **'Monthly budgets'**
  String get monthlyBudgets;

  /// No description provided for @annualBudgets.
  ///
  /// In en, this message translates to:
  /// **'Annual budgets'**
  String get annualBudgets;

  /// No description provided for @addBudget.
  ///
  /// In en, this message translates to:
  /// **'Add budget'**
  String get addBudget;

  /// No description provided for @editBudget.
  ///
  /// In en, this message translates to:
  /// **'Edit budget'**
  String get editBudget;

  /// No description provided for @budgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get budgetTitle;

  /// No description provided for @budgetDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get budgetDescription;

  /// No description provided for @budgetAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get budgetAmount;

  /// No description provided for @budgetEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get budgetEnabled;

  /// No description provided for @defaultBudgetSortOrder.
  ///
  /// In en, this message translates to:
  /// **'Default budget sort order'**
  String get defaultBudgetSortOrder;

  /// No description provided for @sortAscending.
  ///
  /// In en, this message translates to:
  /// **'Ascending'**
  String get sortAscending;

  /// No description provided for @sortDescending.
  ///
  /// In en, this message translates to:
  /// **'Descending'**
  String get sortDescending;

  /// No description provided for @expenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expenses;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @allCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get allCategories;

  /// No description provided for @selectCategories.
  ///
  /// In en, this message translates to:
  /// **'Select categories'**
  String get selectCategories;

  /// No description provided for @spent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get spent;

  /// No description provided for @remaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get remaining;

  /// No description provided for @overBudget.
  ///
  /// In en, this message translates to:
  /// **'Over budget'**
  String get overBudget;

  /// No description provided for @confirmDeleteBudget.
  ///
  /// In en, this message translates to:
  /// **'Delete this budget?'**
  String get confirmDeleteBudget;

  /// No description provided for @dateFormat.
  ///
  /// In en, this message translates to:
  /// **'Date format'**
  String get dateFormat;

  /// No description provided for @dateFormatDayMonthYear.
  ///
  /// In en, this message translates to:
  /// **'Day/Month/Year'**
  String get dateFormatDayMonthYear;

  /// No description provided for @dateFormatMonthDayYear.
  ///
  /// In en, this message translates to:
  /// **'Month/Day/Year'**
  String get dateFormatMonthDayYear;

  /// No description provided for @weekStart.
  ///
  /// In en, this message translates to:
  /// **'Week start'**
  String get weekStart;

  /// No description provided for @weekStartMonday.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get weekStartMonday;

  /// No description provided for @weekStartSunday.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get weekStartSunday;

  /// No description provided for @checkForUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get checkForUpdates;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateAvailable;

  /// No description provided for @noUpdates.
  ///
  /// In en, this message translates to:
  /// **'No updates available'**
  String get noUpdates;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @updateError.
  ///
  /// In en, this message translates to:
  /// **'Could not check for updates'**
  String get updateError;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @noBudgets.
  ///
  /// In en, this message translates to:
  /// **'No budgets yet.'**
  String get noBudgets;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @cloudSync.
  ///
  /// In en, this message translates to:
  /// **'Cloud Sync'**
  String get cloudSync;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signIn;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signUp;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOut;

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

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync Now'**
  String get syncNow;

  /// No description provided for @lastSynced.
  ///
  /// In en, this message translates to:
  /// **'Last synced'**
  String get lastSynced;

  /// No description provided for @syncSuccess.
  ///
  /// In en, this message translates to:
  /// **'Data synced successfully'**
  String get syncSuccess;

  /// No description provided for @syncError.
  ///
  /// In en, this message translates to:
  /// **'Sync failed. Check your connection.'**
  String get syncError;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'Not configured'**
  String get noAccount;

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get never;

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get justNow;

  /// No description provided for @signedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as'**
  String get signedInAs;

  /// No description provided for @syncData.
  ///
  /// In en, this message translates to:
  /// **'Sync data'**
  String get syncData;

  /// No description provided for @signInToSync.
  ///
  /// In en, this message translates to:
  /// **'Sign in to back up your data to the cloud. Your data is automatically saved once a week.'**
  String get signInToSync;

  /// No description provided for @restoreDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore data'**
  String get restoreDataTitle;

  /// No description provided for @restoreDataMessage.
  ///
  /// In en, this message translates to:
  /// **'Your saved data was found on the server. Do you want to restore it? This will replace your current local data.'**
  String get restoreDataMessage;

  /// No description provided for @pushDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Upload data'**
  String get pushDataTitle;

  /// No description provided for @pushDataMessage.
  ///
  /// In en, this message translates to:
  /// **'No data found on the server. Do you want to upload your current data?'**
  String get pushDataMessage;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @fillAllFields.
  ///
  /// In en, this message translates to:
  /// **'Please fill in all fields.'**
  String get fillAllFields;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters.'**
  String get passwordTooShort;

  /// No description provided for @accountNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Not configured'**
  String get accountNotConfigured;

  /// No description provided for @syncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing...'**
  String get syncing;

  /// No description provided for @confirmationSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm your email'**
  String get confirmationSentTitle;

  /// No description provided for @confirmationSentMessage.
  ///
  /// In en, this message translates to:
  /// **'A confirmation email has been sent. Please check your inbox and confirm your email address, then sign in.'**
  String get confirmationSentMessage;

  /// No description provided for @widgetMonthBalanceName.
  ///
  /// In en, this message translates to:
  /// **'Month balance'**
  String get widgetMonthBalanceName;

  /// No description provided for @widgetMonthBalanceQuickAddName.
  ///
  /// In en, this message translates to:
  /// **'Month balance with +'**
  String get widgetMonthBalanceQuickAddName;

  /// No description provided for @widgetQuickAddName.
  ///
  /// In en, this message translates to:
  /// **'Add expense shortcut'**
  String get widgetQuickAddName;

  /// No description provided for @widgetBudgetName.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get widgetBudgetName;

  /// No description provided for @widgetMonthBalanceDescription.
  ///
  /// In en, this message translates to:
  /// **'Shows the current month\'s balance'**
  String get widgetMonthBalanceDescription;

  /// No description provided for @widgetMonthBalanceQuickAddDescription.
  ///
  /// In en, this message translates to:
  /// **'Shows the current month\'s balance with an add expense button'**
  String get widgetMonthBalanceQuickAddDescription;

  /// No description provided for @widgetQuickAddDescription.
  ///
  /// In en, this message translates to:
  /// **'Opens the Add expense form with one tap'**
  String get widgetQuickAddDescription;

  /// No description provided for @widgetBudgetDescription.
  ///
  /// In en, this message translates to:
  /// **'Shows spending against one selected budget'**
  String get widgetBudgetDescription;

  /// No description provided for @widgets.
  ///
  /// In en, this message translates to:
  /// **'Widgets'**
  String get widgets;

  /// No description provided for @widgetsDescription.
  ///
  /// In en, this message translates to:
  /// **'Add home screen widgets for your balance and budgets.'**
  String get widgetsDescription;

  /// No description provided for @widgetAddToHomeScreen.
  ///
  /// In en, this message translates to:
  /// **'Add to home screen'**
  String get widgetAddToHomeScreen;

  /// No description provided for @widgetAddMonthBalance.
  ///
  /// In en, this message translates to:
  /// **'Add month balance widget'**
  String get widgetAddMonthBalance;

  /// No description provided for @widgetAddMonthBalanceQuickAdd.
  ///
  /// In en, this message translates to:
  /// **'Add month balance with + widget'**
  String get widgetAddMonthBalanceQuickAdd;

  /// No description provided for @widgetAddQuickAdd.
  ///
  /// In en, this message translates to:
  /// **'Add expense shortcut widget'**
  String get widgetAddQuickAdd;

  /// No description provided for @widgetAddBudget.
  ///
  /// In en, this message translates to:
  /// **'Add budget widget'**
  String get widgetAddBudget;

  /// No description provided for @widgetPinningUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This launcher does not support adding widgets from the app. Long-press an empty area of the home screen, choose Widgets, then CheapCheap.'**
  String get widgetPinningUnsupported;

  /// No description provided for @widgetInstalledTitle.
  ///
  /// In en, this message translates to:
  /// **'Placed widgets'**
  String get widgetInstalledTitle;

  /// No description provided for @widgetInstalledEmpty.
  ///
  /// In en, this message translates to:
  /// **'No budget widgets are placed on the home screen yet.'**
  String get widgetInstalledEmpty;

  /// No description provided for @widgetEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit widget'**
  String get widgetEdit;

  /// No description provided for @widgetBudgetUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Budget unavailable'**
  String get widgetBudgetUnavailable;

  /// No description provided for @widgetBudgetUnavailableDescription.
  ///
  /// In en, this message translates to:
  /// **'The selected budget was disabled or deleted. Edit the widget to choose another budget.'**
  String get widgetBudgetUnavailableDescription;

  /// No description provided for @widgetNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Not configured'**
  String get widgetNotConfigured;

  /// No description provided for @widgetNotConfiguredDescription.
  ///
  /// In en, this message translates to:
  /// **'Open the widget settings to choose a budget.'**
  String get widgetNotConfiguredDescription;

  /// No description provided for @widgetSelectBudget.
  ///
  /// In en, this message translates to:
  /// **'Select budget'**
  String get widgetSelectBudget;

  /// No description provided for @widgetRepresentation.
  ///
  /// In en, this message translates to:
  /// **'Representation'**
  String get widgetRepresentation;

  /// No description provided for @widgetStyleBar.
  ///
  /// In en, this message translates to:
  /// **'Percentage bar'**
  String get widgetStyleBar;

  /// No description provided for @widgetStyleGauge.
  ///
  /// In en, this message translates to:
  /// **'Fuel gauge'**
  String get widgetStyleGauge;

  /// No description provided for @widgetConfigTitle.
  ///
  /// In en, this message translates to:
  /// **'Configure budget widget'**
  String get widgetConfigTitle;

  /// No description provided for @widgetEditConfigTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit budget widget'**
  String get widgetEditConfigTitle;

  /// No description provided for @widgetConfigDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose one enabled budget and how to display it.'**
  String get widgetConfigDescription;

  /// No description provided for @widgetNoEnabledBudgets.
  ///
  /// In en, this message translates to:
  /// **'No enabled budget is available. Create or enable a budget to use this widget.'**
  String get widgetNoEnabledBudgets;

  /// No description provided for @widgetGoToBudgets.
  ///
  /// In en, this message translates to:
  /// **'Open budgets'**
  String get widgetGoToBudgets;

  /// No description provided for @widgetRefreshNeeded.
  ///
  /// In en, this message translates to:
  /// **'Open CheapCheap to refresh this widget'**
  String get widgetRefreshNeeded;

  /// No description provided for @widgetNoLimit.
  ///
  /// In en, this message translates to:
  /// **'No limit set'**
  String get widgetNoLimit;

  /// No description provided for @widgetOverBudget.
  ///
  /// In en, this message translates to:
  /// **'Over budget'**
  String get widgetOverBudget;

  /// No description provided for @widgetLimit.
  ///
  /// In en, this message translates to:
  /// **'Limit'**
  String get widgetLimit;

  /// No description provided for @widgetPeriodMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get widgetPeriodMonthly;

  /// No description provided for @widgetPeriodAnnual.
  ///
  /// In en, this message translates to:
  /// **'Annual'**
  String get widgetPeriodAnnual;

  /// No description provided for @widgetPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get widgetPlaceholder;

  /// No description provided for @widgetAddExpenseA11y.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get widgetAddExpenseA11y;

  /// No description provided for @widgetPreviewSampleMonth.
  ///
  /// In en, this message translates to:
  /// **'December 2026'**
  String get widgetPreviewSampleMonth;

  /// No description provided for @widgetPreviewSamplePositiveAmount.
  ///
  /// In en, this message translates to:
  /// **'+€1,250.00'**
  String get widgetPreviewSamplePositiveAmount;

  /// No description provided for @widgetPreviewSampleBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get widgetPreviewSampleBudgetTitle;

  /// No description provided for @widgetPreviewSampleBudgetSpent.
  ///
  /// In en, this message translates to:
  /// **'Spent: €120.00'**
  String get widgetPreviewSampleBudgetSpent;

  /// No description provided for @widgetPreviewSampleBudgetLimit.
  ///
  /// In en, this message translates to:
  /// **'Limit: €300.00'**
  String get widgetPreviewSampleBudgetLimit;

  /// No description provided for @widgetPreviewSampleBudgetPercent.
  ///
  /// In en, this message translates to:
  /// **'40%'**
  String get widgetPreviewSampleBudgetPercent;

  /// No description provided for @widgetSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save the widget configuration. Please try again.'**
  String get widgetSaveError;

  /// No description provided for @widgetConfigLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not open the widget configuration. Please try again.'**
  String get widgetConfigLoadError;

  /// Accessibility label for the month balance widget
  ///
  /// In en, this message translates to:
  /// **'Month balance for {month}: {amount}'**
  String widgetBalanceA11y(String month, String amount);

  /// Accessibility label for a positive month balance widget
  ///
  /// In en, this message translates to:
  /// **'Month balance for {month}: positive, {amount}'**
  String widgetBalancePositiveA11y(String month, String amount);

  /// Accessibility label for a negative month balance widget
  ///
  /// In en, this message translates to:
  /// **'Month balance for {month}: negative, {amount}'**
  String widgetBalanceNegativeA11y(String month, String amount);

  /// Accessibility label for a zero month balance widget
  ///
  /// In en, this message translates to:
  /// **'Month balance for {month}: zero, {amount}'**
  String widgetBalanceZeroA11y(String month, String amount);

  /// Accessibility label for a budget widget
  ///
  /// In en, this message translates to:
  /// **'{title}: {spent} spent of {limit}, {percent} used'**
  String widgetBudgetA11y(
    String title,
    String spent,
    String limit,
    String percent,
  );

  /// Accessibility label for an over-budget widget
  ///
  /// In en, this message translates to:
  /// **'{title}: over budget, {spent} spent of {limit}, {percent} used'**
  String widgetBudgetOverA11y(
    String title,
    String spent,
    String limit,
    String percent,
  );

  /// Accessibility label for a budget widget without a limit
  ///
  /// In en, this message translates to:
  /// **'{title}: no spending limit set'**
  String widgetBudgetNoLimitA11y(String title);

  /// No description provided for @trophies.
  ///
  /// In en, this message translates to:
  /// **'Trophies'**
  String get trophies;

  /// No description provided for @trophyTopExpenseCategoryCurrentMonth.
  ///
  /// In en, this message translates to:
  /// **'Top category this month'**
  String get trophyTopExpenseCategoryCurrentMonth;

  /// No description provided for @trophyHighestExpenseCurrentMonth.
  ///
  /// In en, this message translates to:
  /// **'Highest expense this month'**
  String get trophyHighestExpenseCurrentMonth;

  /// No description provided for @trophyHighestIncomeAllTime.
  ///
  /// In en, this message translates to:
  /// **'Highest income'**
  String get trophyHighestIncomeAllTime;

  /// No description provided for @trophyTopExpenseCategoryAllTime.
  ///
  /// In en, this message translates to:
  /// **'Top category of all time'**
  String get trophyTopExpenseCategoryAllTime;

  /// No description provided for @trophyHighestExpenseAllTime.
  ///
  /// In en, this message translates to:
  /// **'Highest expense of all time'**
  String get trophyHighestExpenseAllTime;

  /// No description provided for @trophyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No records yet'**
  String get trophyEmpty;

  /// No description provided for @trophyRanking.
  ///
  /// In en, this message translates to:
  /// **'Ranking'**
  String get trophyRanking;

  /// No description provided for @currentMonth.
  ///
  /// In en, this message translates to:
  /// **'Current month'**
  String get currentMonth;

  /// No description provided for @allTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get allTime;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
