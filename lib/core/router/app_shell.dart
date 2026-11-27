import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';

class AppShell extends StatelessWidget {
  const AppShell({required this.child, super.key});

  final Widget child;

  static const _locations = ['/', '/bible', '/assistant', '/plans', '/profile'];

  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;
    final selectedIndex =
        _locations.indexOf(path).clamp(0, _locations.length - 1).toInt();
    final l10n = AppLocalizations.of(context);
    final labels = [
      l10n.home,
      l10n.bible,
      l10n.assistant,
      l10n.plans,
      l10n.profile,
    ];
    const icons = [
      Icons.home_outlined,
      Icons.menu_book_outlined,
      Icons.auto_awesome_outlined,
      Icons.calendar_month_outlined,
      Icons.person_outline,
    ];
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) => context.go(_locations[index]),
        destinations: [
          for (var index = 0; index < labels.length; index++)
            NavigationDestination(
              icon: Icon(icons[index]),
              label: labels[index],
            ),
        ],
      ),
    );
  }
}
