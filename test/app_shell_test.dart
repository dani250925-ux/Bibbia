import 'package:bible_ai/core/router/app_shell.dart';
import 'package:bible_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('shows five destinations and selects the search route',
      (tester) async {
    const screens = {
      '/': 'Home view',
      '/bible': 'Bible view',
      '/plans': 'Plans view',
      '/search': 'Search view',
      '/profile': 'Profile view',
    };
    final router = GoRouter(
      routes: [
        ShellRoute(
          builder: (context, state, child) => AppShell(child: child),
          routes: [
            for (final entry in screens.entries)
              GoRoute(
                path: entry.key,
                builder: (context, state) => Scaffold(body: Text(entry.value)),
              ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MaterialApp.router(
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();

    for (final label in ['Home', 'Bible', 'Plans', 'Search', 'Profile']) {
      expect(find.text(label), findsOneWidget);
    }

    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();

    expect(find.text('Search view'), findsOneWidget);
    expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        3);
  });

  testWidgets('shows five destinations in Arabic RTL', (tester) async {
    final router = GoRouter(
      routes: [
        ShellRoute(
          builder: (context, state, child) => AppShell(child: child),
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) =>
                  const Scaffold(body: Text('Home view')),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MaterialApp.router(
        locale: const Locale('ar'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      Directionality.of(tester.element(find.byType(NavigationBar))),
      TextDirection.rtl,
    );
    for (final label in [
      'الرئيسية',
      'الكتاب المقدس',
      'الخطط',
      'بحث',
      'الملف الشخصي',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
  });
}
