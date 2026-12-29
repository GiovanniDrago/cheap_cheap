import 'dart:async';

import 'package:cheapcheap/l10n/generated/app_localizations.dart';
import 'package:cheapcheap/models/budget.dart';
import 'package:cheapcheap/models/widget_models.dart';
import 'package:cheapcheap/services/widget_bridge.dart';
import 'package:cheapcheap/state/app_state.dart';
import 'package:cheapcheap/ui/budgets_screen.dart';
import 'package:cheapcheap/ui/widgets/budget_widget_config_form.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class WidgetsScreen extends StatefulWidget {
  const WidgetsScreen({super.key, this.bridge});

  final WidgetBridge? bridge;

  @override
  State<WidgetsScreen> createState() => _WidgetsScreenState();
}

class _InstalledBudgetWidget {
  const _InstalledBudgetWidget({
    required this.info,
    required this.configuration,
  });

  final InstalledWidgetInfo info;
  final BudgetWidgetConfiguration? configuration;

  int? get widgetId => info.widgetId;
}

class _WidgetsScreenState extends State<WidgetsScreen>
    with WidgetsBindingObserver {
  late WidgetBridge _bridge;
  bool _initialized = false;
  bool _loadingInstalled = true;
  bool _pinSupported = false;
  List<_InstalledBudgetWidget> _installed = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _bridge = widget.bridge ?? context.read<WidgetBridge>();
    unawaited(_load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    if (!mounted) return;
    if (!_loadingInstalled) {
      setState(() => _loadingInstalled = true);
    }
    try {
      final pinSupported = await _bridge.isPinWidgetSupported();
      final installed = await _bridge.getInstalledWidgets();
      final entries = <_InstalledBudgetWidget>[];
      for (final info in installed) {
        final widgetId = info.widgetId;
        if (!info.isBudgetWidget || widgetId == null) continue;
        final configuration = await _bridge.readBudgetConfig(widgetId);
        entries.add(
          _InstalledBudgetWidget(info: info, configuration: configuration),
        );
      }
      final pendingConfiguration = await _bridge.readPendingBudgetConfig();
      if (pendingConfiguration != null) {
        final targetIndex = entries.indexWhere(
          (entry) => entry.widgetId != null && entry.configuration == null,
        );
        if (targetIndex >= 0) {
          final target = entries[targetIndex];
          await _bridge.saveBudgetConfig(
            target.widgetId!,
            pendingConfiguration,
          );
          await _bridge.updateBudgetWidget();
          entries[targetIndex] = _InstalledBudgetWidget(
            info: target.info,
            configuration: pendingConfiguration,
          );
        }
        await _bridge.clearPendingBudgetConfig();
      }
      if (!mounted) return;
      setState(() {
        _pinSupported = pinSupported;
        _installed = entries;
        _loadingInstalled = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _pinSupported = false;
        _installed = [];
        _loadingInstalled = false;
      });
    }
  }

  Future<void> _pinBalanceWidget() async {
    if (!_pinSupported) return;
    try {
      await _bridge.pinBalanceWidget();
      await _load();
    } on Object {
      if (mounted) {
        final strings = AppLocalizations.of(context)!;
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(strings.widgetSaveError)));
      }
    }
  }

  Future<void> _pinBalanceQuickAddWidget() async {
    if (!_pinSupported) return;
    try {
      await _bridge.pinBalanceQuickAddWidget();
      await _load();
    } on Object {
      if (mounted) {
        final strings = AppLocalizations.of(context)!;
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(strings.widgetSaveError)));
      }
    }
  }

  Future<void> _pinQuickAddWidget() async {
    if (!_pinSupported) return;
    try {
      await _bridge.pinQuickAddWidget();
      await _load();
    } on Object {
      if (mounted) {
        final strings = AppLocalizations.of(context)!;
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(strings.widgetSaveError)));
      }
    }
  }

  Future<void> _addBudgetWidget() async {
    if (!_pinSupported) return;
    BudgetWidgetConfiguration? selected;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (routeContext) => BudgetWidgetConfigForm(
          onSave: (configuration) async {
            selected = configuration;
            Navigator.of(routeContext).pop();
          },
          onCancel: () => Navigator.of(routeContext).pop(),
        ),
      ),
    );
    if (selected == null) return;
    try {
      await _bridge.pinBudgetWidget(selected!);
      // The pending configuration is applied on the next resume after the
      // launcher pin dialog closes.
    } on Object {
      if (mounted) {
        final strings = AppLocalizations.of(context)!;
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(strings.widgetSaveError)));
      }
    }
  }

  Future<void> _editBudgetWidget(_InstalledBudgetWidget entry) async {
    final widgetId = entry.widgetId;
    if (widgetId == null) return;
    final strings = AppLocalizations.of(context)!;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (routeContext) => BudgetWidgetConfigForm(
          initialConfiguration: entry.configuration,
          title: strings.widgetEditConfigTitle,
          onSave: (configuration) async {
            await _bridge.saveBudgetConfig(widgetId, configuration);
            await _bridge.updateBudgetWidget();
            if (routeContext.mounted) {
              Navigator.of(routeContext).pop();
            }
          },
          onCancel: () {
            if (routeContext.mounted) {
              Navigator.of(routeContext).pop();
            }
          },
        ),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final enabledBudgets = state.budgets
        .where((budget) => budget.isEnabled)
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text(strings.widgets)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(strings.widgetsDescription, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            if (!_pinSupported) ...[
              Card(
                elevation: 0,
                color: theme.colorScheme.surfaceContainerHighest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(strings.widgetPinningUnsupported)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            _WidgetTypeCard(
              title: strings.widgetMonthBalanceName,
              description: strings.widgetMonthBalanceDescription,
              icon: Icons.account_balance_wallet_outlined,
              buttonKey: const ValueKey('add-balance-widget'),
              buttonLabel: strings.widgetAddMonthBalance,
              buttonEnabled: _pinSupported,
              onPressed: _pinSupported ? _pinBalanceWidget : null,
            ),
            const SizedBox(height: 12),
            _WidgetTypeCard(
              title: strings.widgetMonthBalanceQuickAddName,
              description: strings.widgetMonthBalanceQuickAddDescription,
              icon: Icons.add_circle_outline,
              buttonKey: const ValueKey('add-balance-quick-add-widget'),
              buttonLabel: strings.widgetAddMonthBalanceQuickAdd,
              buttonEnabled: _pinSupported,
              onPressed: _pinSupported ? _pinBalanceQuickAddWidget : null,
            ),
            const SizedBox(height: 12),
            _WidgetTypeCard(
              title: strings.widgetQuickAddName,
              description: strings.widgetQuickAddDescription,
              icon: Icons.add_box_outlined,
              buttonKey: const ValueKey('add-quick-add-widget'),
              buttonLabel: strings.widgetAddQuickAdd,
              buttonEnabled: _pinSupported,
              onPressed: _pinSupported ? _pinQuickAddWidget : null,
            ),
            const SizedBox(height: 12),
            _WidgetTypeCard(
              title: strings.widgetBudgetName,
              description: strings.widgetBudgetDescription,
              icon: Icons.speed_outlined,
              buttonKey: const ValueKey('add-budget-widget'),
              buttonLabel: strings.widgetAddBudget,
              buttonEnabled: _pinSupported,
              onPressed: _pinSupported ? _addBudgetWidget : null,
              footer: enabledBudgets.isEmpty
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 8),
                        Text(
                          strings.widgetNoEnabledBudgets,
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          key: const ValueKey('widgets-open-budgets'),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const BudgetsScreen(),
                            ),
                          ),
                          icon: const Icon(
                            Icons.account_balance_wallet_outlined,
                          ),
                          label: Text(strings.widgetGoToBudgets),
                        ),
                      ],
                    )
                  : null,
            ),
            const SizedBox(height: 24),
            Text(
              strings.widgetInstalledTitle,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            if (_loadingInstalled)
              const Center(child: CircularProgressIndicator())
            else if (_installed.isEmpty)
              Text(strings.widgetInstalledEmpty)
            else
              ..._installed.map(
                (entry) => _InstalledBudgetWidgetCard(
                  entry: entry,
                  state: state,
                  strings: strings,
                  onEdit: () => _editBudgetWidget(entry),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WidgetTypeCard extends StatelessWidget {
  const _WidgetTypeCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.buttonKey,
    required this.buttonLabel,
    required this.buttonEnabled,
    required this.onPressed,
    this.footer,
  });

  final String title;
  final String description;
  final IconData icon;
  final Key buttonKey;
  final String buttonLabel;
  final bool buttonEnabled;
  final VoidCallback? onPressed;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(description, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              key: buttonKey,
              onPressed: buttonEnabled ? onPressed : null,
              icon: const Icon(Icons.add_to_home_screen),
              label: Text(buttonLabel),
            ),
            ?footer,
          ],
        ),
      ),
    );
  }
}

class _InstalledBudgetWidgetCard extends StatelessWidget {
  const _InstalledBudgetWidgetCard({
    required this.entry,
    required this.state,
    required this.strings,
    required this.onEdit,
  });

  final _InstalledBudgetWidget entry;
  final AppState state;
  final AppLocalizations strings;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final configuration = entry.configuration;
    final widgetId = entry.widgetId;
    final styleLabel =
        configuration?.representation == BudgetWidgetRepresentation.gauge
        ? strings.widgetStyleGauge
        : strings.widgetStyleBar;

    String title;
    String subtitle;
    if (configuration == null) {
      title = strings.widgetNotConfigured;
      subtitle = '${strings.widgetNotConfiguredDescription} · $styleLabel';
    } else {
      Budget? budget;
      for (final candidate in state.budgets) {
        if (candidate.id == configuration.budgetId) {
          budget = candidate;
          break;
        }
      }
      if (budget == null || !budget.isEnabled) {
        title = strings.widgetBudgetUnavailable;
        subtitle =
            '${strings.widgetBudgetUnavailableDescription} · $styleLabel';
      } else {
        title = budget.title;
        subtitle = styleLabel;
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
        child: ListTile(
          key: ValueKey('installed-widget-$widgetId'),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: IconButton(
            key: ValueKey('edit-widget-$widgetId'),
            icon: const Icon(Icons.edit_outlined),
            tooltip: strings.widgetEdit,
            onPressed: onEdit,
          ),
        ),
      ),
    );
  }
}
