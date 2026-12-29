import 'package:cheapcheap/l10n/generated/app_localizations.dart';
import 'package:cheapcheap/ui/budgets_screen.dart';
import 'package:cheapcheap/ui/categories_screen.dart';
import 'package:cheapcheap/ui/home_screen.dart';
import 'package:cheapcheap/ui/profile_screen.dart';
import 'package:cheapcheap/ui/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cheapcheap/state/app_state.dart';

class MainShellController extends ChangeNotifier {
  int _index = 0;

  int get index => _index;

  void select(int index) {
    if (_index == index) return;
    _index = index;
    notifyListeners();
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key, this.controller});

  final MainShellController? controller;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late final MainShellController _controller;
  late final bool _ownsController;
  int _lastQuestTick = 0;
  bool _welcomeInProgress = false;
  bool _snackQueued = false;

  int get _index => _controller.index;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? MainShellController();
    _controller.addListener(_handleControllerChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_handleControllerChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _handleControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final state = context.watch<AppState>();
    if (!state.settings.hasSeenWelcome && !_welcomeInProgress) {
      _welcomeInProgress = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showWelcome(context);
      });
    }

    if (state.questCompletionTick != _lastQuestTick) {
      _lastQuestTick = state.questCompletionTick;
      if (state.lastQuestCompletedName != null) {
        if (!_snackQueued) {
          _snackQueued = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final messenger = ScaffoldMessenger.maybeOf(context);
            if (messenger == null) return;
            messenger.clearSnackBars();
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  '${strings.questCompleted}: ${state.lastQuestCompletedName}',
                ),
              ),
            );
            _snackQueued = false;
          });
        }
      }
    }
    final screens = [
      const HomeScreen(),
      const BudgetsScreen(),
      const CategoriesScreen(),
      const ProfileScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _controller.select,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: strings.home,
          ),
          NavigationDestination(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: const Icon(Icons.account_balance_wallet),
            label: strings.budgets,
          ),
          NavigationDestination(
            icon: const Icon(Icons.category_outlined),
            selectedIcon: const Icon(Icons.category),
            label: strings.categories,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: strings.profile,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: strings.settings,
          ),
        ],
      ),
    );
  }

  Future<void> _showWelcome(BuildContext context) async {
    if (!mounted) return;
    final state = context.read<AppState>();
    await showDialog<void>(
      context: context,
      builder: (context) {
        final strings = AppLocalizations.of(context)!;
        return AlertDialog(
          title: Text(strings.appName),
          content: Text(strings.welcomeIntro),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(strings.next),
            ),
          ],
        );
      },
    );

    if (!context.mounted) return;
    _controller.select(3);

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) {
        final strings = AppLocalizations.of(context)!;
        return AlertDialog(
          title: Text(strings.profile),
          content: Text(strings.welcomeProfile),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(strings.ok),
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    state.markWelcomeSeen();
    _welcomeInProgress = false;
  }
}
