final class AppConfig {
  AppConfig._();

  // Supabase
  static const supabaseUrl = 'https://riikpjuqkgpbdarodiek.supabase.co';
  static const supabaseAnonKey =
      'sb_publishable_0WSUZ1RXR9zIzQkh4N6NhA_VJg_iMgl';
  static const emailRedirectUrl =
      'https://quiet-sunshine-c7bf57.netlify.app/?app=CheapCheap';

  // Application identity (used for Supabase app lookup and data scoping)
  static const appKey = 'cheap_cheap';
  static const packageName = 'com.takasu.cheapcheap';

  // GitHub (update checker)
  static const githubOwner = 'GiovanniDrago';
  static const githubRepo = 'cheap_cheap';

  // Storage keys (SharedPreferences)
  static const keyCategories = 'categories';
  static const keyExpenses = 'expenses';
  static const keyBudgets = 'budgets';
  static const keyProfile = 'profile';
  static const keySettings = 'settings';
  static const keyQuestProgress = 'questProgress';
  static const keyDailyExpenseCounts = 'dailyExpenseCounts';
  static const keyDailyQuestCounts = 'dailyQuestCounts';
  static const keySyncEmail = 'sync_email';
  static const keyLastSyncTime = 'sync_last_sync_time';

  // Home screen widgets (stored in HomeWidgetPreferences via home_widget)
  static const keyWidgetSnapshot = 'widget.snapshot.v1';
  static const keyWidgetPendingBudgetConfig = 'widget.budget.pendingConfig';
  static const widgetBudgetConfigPrefix = 'widget.budget.config.';
  static const widgetBalanceProvider =
      'com.takasu.cheapcheap.widget.BalanceWidgetProvider';
  static const widgetBalanceQuickAddProvider =
      'com.takasu.cheapcheap.widget.BalanceQuickAddWidgetProvider';
  static const widgetQuickAddProvider =
      'com.takasu.cheapcheap.widget.QuickAddWidgetProvider';
  static const widgetBudgetProvider =
      'com.takasu.cheapcheap.widget.BudgetWidgetProvider';
  static const widgetConfigureEntrypoint = 'configureMain';
  static const widgetLaunchBalance = 'cheapcheap://widget/balance';
  static const widgetLaunchBudget = 'cheapcheap://widget/budget';
  static const widgetLaunchAddExpense = 'cheapcheap://widget/add-expense';
}
