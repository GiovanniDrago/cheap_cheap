import 'package:cheapcheap/l10n/generated/app_localizations.dart';
import 'package:cheapcheap/models/budget.dart';
import 'package:cheapcheap/models/widget_models.dart';
import 'package:cheapcheap/state/app_state.dart';
import 'package:cheapcheap/ui/budgets_screen.dart';
import 'package:cheapcheap/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class BudgetWidgetConfigForm extends StatefulWidget {
  const BudgetWidgetConfigForm({
    super.key,
    this.initialConfiguration,
    this.title,
    required this.onSave,
    required this.onCancel,
    this.onOpenBudgets,
  });

  final BudgetWidgetConfiguration? initialConfiguration;
  final String? title;
  final Future<void> Function(BudgetWidgetConfiguration configuration) onSave;
  final VoidCallback onCancel;
  final VoidCallback? onOpenBudgets;

  @override
  State<BudgetWidgetConfigForm> createState() => _BudgetWidgetConfigFormState();
}

class _BudgetWidgetConfigFormState extends State<BudgetWidgetConfigForm> {
  String? _selectedBudgetId;
  BudgetWidgetRepresentation _representation = BudgetWidgetRepresentation.bar;
  bool _initialized = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final state = context.read<AppState>();
    final enabled = state.budgets.where((budget) => budget.isEnabled).toList();
    final initial = widget.initialConfiguration;
    _representation = initial?.representation ?? BudgetWidgetRepresentation.bar;
    if (initial != null) {
      final hasBudget = enabled.any((budget) => budget.id == initial.budgetId);
      _selectedBudgetId = hasBudget ? initial.budgetId : null;
    } else {
      _selectedBudgetId = enabled.isEmpty ? null : enabled.first.id;
    }
  }

  Future<void> _save() async {
    final budgetId = _selectedBudgetId;
    if (budgetId == null || _saving) return;
    final configuration = BudgetWidgetConfiguration(
      budgetId: budgetId,
      representation: _representation,
    );
    setState(() => _saving = true);
    try {
      await widget.onSave(configuration);
    } on Object {
      if (mounted) {
        final strings = AppLocalizations.of(context)!;
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(strings.widgetSaveError)));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _openBudgets() {
    final callback = widget.onOpenBudgets;
    if (callback != null) {
      callback();
      return;
    }
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const BudgetsScreen()));
  }

  String _periodLabel(AppLocalizations strings, BudgetPeriod period) {
    switch (period) {
      case BudgetPeriod.monthly:
        return strings.widgetPeriodMonthly;
      case BudgetPeriod.annual:
        return strings.widgetPeriodAnnual;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final state = context.watch<AppState>();
    final locale = state.locale.toString();
    final currency = state.settings.currency;
    final theme = Theme.of(context);
    final enabledBudgets = state.budgets
        .where((budget) => budget.isEnabled)
        .toList();
    final initial = widget.initialConfiguration;
    final selectedStillEnabled =
        _selectedBudgetId != null &&
        enabledBudgets.any((budget) => budget.id == _selectedBudgetId);
    final initialBudgetMissing =
        initial != null &&
        (!selectedStillEnabled || _selectedBudgetId == null) &&
        !state.budgets.any(
          (budget) => budget.id == initial.budgetId && budget.isEnabled,
        );

    return Scaffold(
      appBar: AppBar(title: Text(widget.title ?? strings.widgetConfigTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              strings.widgetConfigDescription,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Text(
              strings.widgetSelectBudget,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (enabledBudgets.isEmpty)
              Card(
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
                      Text(
                        strings.widgetNoEnabledBudgets,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        key: const ValueKey('open-budgets-button'),
                        onPressed: _openBudgets,
                        icon: const Icon(Icons.account_balance_wallet_outlined),
                        label: Text(strings.widgetGoToBudgets),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...enabledBudgets.map((budget) {
                final selected = budget.id == _selectedBudgetId;
                final subtitle =
                    '${formatCurrency(budget.amount, currency, locale)} · '
                    '${_periodLabel(strings, budget.period)}';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: selected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      key: ValueKey('budget-option-${budget.id}'),
                      selected: selected,
                      onTap: () =>
                          setState(() => _selectedBudgetId = budget.id),
                      title: Text(budget.title),
                      subtitle: Text(subtitle),
                      trailing: Icon(
                        selected
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: selected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                );
              }),
            if (initialBudgetMissing) ...[
              const SizedBox(height: 8),
              Text(
                strings.widgetBudgetUnavailableDescription,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              strings.widgetRepresentation,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            SegmentedButton<BudgetWidgetRepresentation>(
              segments: [
                ButtonSegment<BudgetWidgetRepresentation>(
                  value: BudgetWidgetRepresentation.bar,
                  icon: const Icon(Icons.linear_scale),
                  label: Text(
                    strings.widgetStyleBar,
                    key: const ValueKey('representation-bar'),
                  ),
                ),
                ButtonSegment<BudgetWidgetRepresentation>(
                  value: BudgetWidgetRepresentation.gauge,
                  icon: const Icon(Icons.speed),
                  label: Text(
                    strings.widgetStyleGauge,
                    key: const ValueKey('representation-gauge'),
                  ),
                ),
              ],
              selected: {_representation},
              onSelectionChanged: (selection) {
                if (selection.isEmpty) return;
                setState(() => _representation = selection.first);
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey('widget-config-cancel'),
                  onPressed: _saving ? null : widget.onCancel,
                  child: Text(strings.cancel),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  key: const ValueKey('widget-config-save'),
                  onPressed: (!selectedStillEnabled || _saving) ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(strings.save),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
