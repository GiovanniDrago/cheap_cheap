import 'package:cheapcheap/models/budget.dart';
import 'package:cheapcheap/services/widget_bridge.dart';

enum WidgetLaunchKind { balance, budget, addExpense }

class WidgetLaunch {
  const WidgetLaunch.balance()
    : kind = WidgetLaunchKind.balance,
      widgetId = null;

  const WidgetLaunch.budget(int this.widgetId)
    : kind = WidgetLaunchKind.budget;

  const WidgetLaunch.addExpense()
    : kind = WidgetLaunchKind.addExpense,
      widgetId = null;

  final WidgetLaunchKind kind;
  final int? widgetId;

  static WidgetLaunch? decode(Uri? uri) {
    if (uri == null) return null;
    if (uri.scheme.toLowerCase() != 'cheapcheap') return null;
    if (uri.host != 'widget') return null;
    if (uri.pathSegments.isEmpty) return null;
    final action = uri.pathSegments.first;
    if (action == 'balance') {
      return const WidgetLaunch.balance();
    }
    if (action == 'add-expense') {
      return const WidgetLaunch.addExpense();
    }
    if (action == 'budget') {
      final id = int.tryParse(uri.queryParameters['widgetId'] ?? '');
      if (id == null) return null;
      return WidgetLaunch.budget(id);
    }
    return null;
  }
}

enum WidgetLaunchDestination { none, home, budget, addExpense }

class WidgetLaunchResult {
  const WidgetLaunchResult.none()
    : destination = WidgetLaunchDestination.none,
      budget = null;

  const WidgetLaunchResult.home()
    : destination = WidgetLaunchDestination.home,
      budget = null;

  const WidgetLaunchResult.budget(this.budget)
    : destination = WidgetLaunchDestination.budget;

  const WidgetLaunchResult.addExpense()
    : destination = WidgetLaunchDestination.addExpense,
      budget = null;

  final WidgetLaunchDestination destination;
  final Budget? budget;
}

Future<WidgetLaunchResult> resolveWidgetLaunch({
  required Uri? uri,
  required WidgetBridge bridge,
  required List<Budget> budgets,
}) async {
  final launch = WidgetLaunch.decode(uri);
  if (launch == null) {
    return const WidgetLaunchResult.none();
  }
  if (launch.kind == WidgetLaunchKind.balance) {
    return const WidgetLaunchResult.home();
  }
  if (launch.kind == WidgetLaunchKind.addExpense) {
    return const WidgetLaunchResult.addExpense();
  }
  final widgetId = launch.widgetId;
  if (widgetId == null) {
    return const WidgetLaunchResult.home();
  }
  final configuration = await bridge.readBudgetConfig(widgetId);
  if (configuration == null) {
    return const WidgetLaunchResult.home();
  }
  for (final budget in budgets) {
    if (budget.id == configuration.budgetId && budget.isEnabled) {
      return WidgetLaunchResult.budget(budget);
    }
  }
  return const WidgetLaunchResult.home();
}
