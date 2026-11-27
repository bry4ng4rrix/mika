import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'ecrans/accueil.dart';
import 'ecrans/reserver.dart';
import 'ecrans/soirees.dart';
import 'state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr');
  Intl.defaultLocale = 'fr';
  runApp(const AppliBar());
}

class AppliBar extends StatelessWidget {
  const AppliBar({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Mika',
    debugShowCheckedModeBanner: false,
    theme: theme,
    locale: const Locale('fr'),
    supportedLocales: const [Locale('fr')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: const Coque(),
  );
}

/// Les onglets : accueil, soirées, réservation.
class Coque extends StatelessWidget {
  const Coque({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: onglet,
      builder: (context, actif, _) => PopScope(
        // Retour système hors de l'accueil : revient à l'accueil.
        canPop: actif == ongletAccueil,
        onPopInvokedWithResult: (fait, _) {
          if (!fait) onglet.value = ongletAccueil;
        },
        child: Scaffold(
          extendBody: true,
          body: IndexedStack(
            index: actif,
            children: [
              // Une même soirée figure dans deux onglets : seules les affiches de l'onglet visible s'animent.
              for (final (i, ecran) in const [AccueilEcran(), SoireesEcran(), ReserverEcran()].indexed)
                HeroMode(enabled: i == actif, child: ecran),
            ],
          ),
          bottomNavigationBar: SafeArea(
            minimum: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Verre(
              child: NavigationBar(
                height: 66,
                backgroundColor: Colors.transparent,
                indicatorColor: accent,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                labelTextStyle: WidgetStateProperty.resolveWith(
                  (etats) => TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: etats.contains(WidgetState.selected) ? vanille : fumee,
                  ),
                ),
                selectedIndex: actif,
                onDestinationSelected: (i) => onglet.value = i,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.local_bar_outlined),
                    selectedIcon: Icon(Icons.local_bar),
                    label: 'Le bar',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.nightlife_outlined),
                    selectedIcon: Icon(Icons.nightlife),
                    label: 'Soirées',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.event_seat_outlined),
                    selectedIcon: Icon(Icons.event_seat),
                    label: 'Réserver',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
