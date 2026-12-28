import 'package:flutter/material.dart'; // Scaffold, NavigationBar, Icon
import 'package:go_router/go_router.dart'; // StatefulNavigationShell (al router bta3 al tabs)

import '../../l10n/app_localizations.dart'; // asamy al tabs english aw arabic

/// Bottom navigation that wraps the five main tabs.
//da al bottom bar bta3 al 5 tabs, al router (StatefulShellRoute.indexedStack) by7oto 7wl al tab al maftoo7
class MainShell extends StatelessWidget { //stateless 3shan msh shayla state, al router howa al fakr anhy tab maftoo7
  const MainShell({super.key, required this.shell}); //bakhod al shell mn al router

  final StatefulNavigationShell shell; //al shell: 3arf anhy tab maftoo7 we shayel al screen bta3to

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context); //al translations 3shan asamy al tabs
    return Scaffold(
      body: shell, //al body = screen al tab al maftoo7 delw2ty (home, budgets...)
      bottomNavigationBar: NavigationBar( //al bar al ta7t
        selectedIndex: shell.currentIndex, //anhy tab highlighted (0 home, 1 budgets...) al router by2oly
        onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        //lama ados 3la tab i: ro7lo. lw dost 3la nfs al tab al ana feh yrg3ny awel page fe
        destinations: [ //al 5 tabs bel tarteeb, kol wahed: icon 3ady, icon lama ykon selected, we al esm
          NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: t.home),
          //0 home (M2)
          NavigationDestination(icon: const Icon(Icons.pie_chart_outline), selectedIcon: const Icon(Icons.pie_chart), label: t.budgets),
          //1 budgets (M3)
          NavigationDestination(icon: const Icon(Icons.group_outlined), selectedIcon: const Icon(Icons.group), label: t.groups),
          //2 groups (M4)
          NavigationDestination(icon: const Icon(Icons.bar_chart_outlined), selectedIcon: const Icon(Icons.bar_chart), label: t.reports),
          //3 reports (M5)
          NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: t.profile),
          //4 profile (M4)
        ],
      ),
    );
  }
}
