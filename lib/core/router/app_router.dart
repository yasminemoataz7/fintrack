
import 'package:flutter_riverpod/flutter_riverpod.dart'; // Provider, ref.listen, ref.read
import 'package:go_router/go_router.dart'; // GoRouter, GoRoute, StatefulShellRoute

import '../../features/auth/logic/auth_providers.dart';
import '../../features/auth/ui/forgot_password_screen.dart';
import '../../features/auth/ui/login_screen.dart';
import '../../features/auth/ui/onboarding_screen.dart';
import '../../features/auth/ui/reset_password_screen.dart';
import '../../features/auth/ui/sign_up_screen.dart';
import '../../features/auth/ui/splash_screen.dart';
import '../../features/auth/ui/welcome_screen.dart';
import '../../features/budgets/ui/budget_detail_screen.dart';
import '../../features/budgets/ui/budgets_screen.dart';
import '../../features/goals/ui/add_contribution_screen.dart';
import '../../features/goals/ui/goal_detail_screen.dart';
import '../../features/goals/ui/goals_screen.dart';
import '../../features/groups/ui/add_shared_expense_screen.dart';
import '../../features/groups/ui/group_detail_screen.dart';
import '../../features/groups/ui/groups_screen.dart';
import '../../features/notifications/ui/notification_settings_screen.dart';
import '../../features/profile/ui/categories_manager_screen.dart';
import '../../features/profile/ui/edit_profile_screen.dart';
import '../../features/profile/ui/profile_screen.dart';
import '../../features/profile/ui/settings_screen.dart';
import '../../features/recurring/ui/recurring_rule_form_screen.dart';
import '../../features/recurring/ui/recurring_rules_screen.dart';
import '../../features/reports/ui/reports_screen.dart';
import '../../features/transactions/ui/add_transaction_screen.dart';
import '../../features/transactions/ui/home_screen.dart';
import '../../features/transactions/ui/search_transactions_screen.dart';
import '../../features/wallets/ui/transfer_screen.dart';
import '../../features/wallets/ui/wallets_screen.dart';
import '../widgets/main_shell.dart'; // al bottom bar bta3 al 5 tabs (bta3y)
import 'routes.dart'; // asamy al paths: Routes.splash, Routes.home...
import 'package:flutter/foundation.dart'; // 3shan ValueNotifier
/// Decides where a user may go, based on sign-in and onboarding state.
/// Kept as a pure function so it is easy to unit-test.
//hena baa al rules: al user msmoo7lo yb2a fen. btrg3 null = 5aleek mkanak, aw path = ro7 hena
String? authRedirect({   //String? = path aw null
  required String location, //al mkan al user 3ayz yro7o
  required bool loading, //lesa waiting for answers
  required bool signedIn, //fe 7d 3aml sign in?
  required bool onboardingDone, //5alas al onboarding?
  bool recoveringPassword = false, //ft7 reset pass link wla la
}) {
  //al rules btt3ml bel tarteeb, awel wa7da tenfa3 heya al bt2rr

  //1. lw lesa byload aft7 al splash. lw howa aslun 3la al splash null (5aleeh)
  if (loading) return location == Routes.splash ? null : Routes.splash;


//check lw al page de whda mn al auth pages (welcome, login, sign up, forgot)
  final onAuthPage = Routes.authPaths.contains(location);

//2. lw not signed in: msmoo7lo bel auth pages bs, ay 7aga tanya ro7 welcome
  if (!signedIn) return onAuthPage ? null : Routes.welcome;
  //3. lw ft7 reset pass link keep him on reset password l7d ama y5alas
  if (recoveringPassword) {
    return location == Routes.resetPassword ? null : Routes.resetPassword;
  }
//4. signed in bs lesa m5alasash onboarding: lazem y5alaso abl home
  if (!onboardingDone) return location == Routes.onboarding ? null : Routes.onboarding;

//5. kol haga tmam: lw howa 3la page msh mhtagha (login, splash, onboarding, reset) ro7 home
  if (onAuthPage ||
      location == Routes.splash ||
      location == Routes.onboarding ||
      location == Routes.resetPassword) {
    return Routes.home;
  }
  return null; //6. msmoo7lo, 5aleeh mkano
}

final routerProvider = Provider<GoRouter>((ref) {
  //provider by3ml al GoRouter mara whda. gorouter = al package al feha routes of my app
  final refresh = ValueNotifier<int>(0);
  //"garas": rakam yebda2 0, kol ama yet8yr al router y3eed y-check al rules
  ref.listen(authStateProvider, (_, __) => refresh.value++);
  //lama 7d y3ml sign in aw out: zawed al rakam (yedrab al garas)
  ref.listen(myProfileProvider, (_, __) => refresh.value++);
  //lama al profile yetload aw yet8yr (onboardingDone): yedrab al garas
  ref.listen(passwordRecoveryProvider, (_, __) => refresh.value++); //lama al reset link yetfta7 aw y5alas: yedrab al garas
  ref.onDispose(refresh.dispose);//close it and free its space

  return GoRouter(
    initialLocation: Routes.splash,//first screen lama al app yefta7
    refreshListenable: refresh,//listen 3la al garas: kol ama yedrab, run al redirect tany

    redirect: (context, state) {  //btt3ml abl kol ta8yeer screen, we kol ama al garas yedrab
      final auth = ref.read(authStateProvider); //bshof current sign in state
      final profile = ref.read(myProfileProvider);//al profile: 5alas onboarding aw la?
      final signedIn = auth.valueOrNull != null;//fe user = true, mfesh = false
      return authRedirect( //as2al al rules
        location: state.matchedLocation,//al mkan al howa 3ayz yro7o (yro7o bs lw al rules msm7t)

        loading: auth.isLoading || (signedIn && profile.isLoading && !profile.hasValue),
        //loading lw lesa msh 3arfeen meen signed in, aw signed in we al profile awel mara byetload (lw 3ndy nos5a adema msh hrg3 splash)
        signedIn: signedIn,
        onboardingDone: profile.valueOrNull?.onboardingDone ?? false, //lw feh profile a2ra onboardingDone, lw la false
        recoveringPassword: ref.read(passwordRecoveryProvider),//true lw ft7 al reset link mn al email
      );
    },
    routes: [//list al addresses: kol path byfta7 anhy screen (al redirect howa al bey2rr msh hena)
      GoRoute(path: Routes.splash, builder: (_, __) => const SplashScreen()), // /splash -> splash screen
      GoRoute(path: Routes.welcome, builder: (_, __) => const WelcomeScreen()), // /welcome
      GoRoute(path: Routes.login, builder: (_, __) => const LoginScreen()), // /login
      GoRoute(path: Routes.signUp, builder: (_, __) => const SignUpScreen()), // /sign-up
      GoRoute(path: Routes.forgotPassword, builder: (_, __) => const ForgotPasswordScreen()), // forgot password
      GoRoute(path: Routes.resetPassword, builder: (_, __) => const ResetPasswordScreen()), // reset password (mn al link)
      GoRoute(path: Routes.onboarding, builder: (_, __) => const OnboardingScreen()), // onboarding
      StatefulShellRoute.indexedStack( //al 5 tabs. indexedStack = kol tab yefdal 3ayesh we y5aly mkano lama a8yr tab
        builder: (context, state, shell) => MainShell(shell: shell), //MainShell bta3y: al bottom bar 7wl al tab al maftoo7
        branches: [ //kol branch = tab, kol teammate 7at al pages bto3o ta7t al tab bta3o
          // Each module adds its sub-routes (details, add/edit…) under its tab.
          StatefulShellBranch(routes: [
            GoRoute(
              path: Routes.home,
              builder: (_, __) => const HomeScreen(),
              routes: [
                GoRoute(path: 'add', builder: (_, __) => const AddTransactionScreen()),
                GoRoute(
                  path: 'transaction/:id',
                  builder: (_, state) =>
                      AddTransactionScreen(transactionId: state.pathParameters['id']),
                ),
                GoRoute(path: 'search', builder: (_, __) => const SearchTransactionsScreen()),
                GoRoute(
                  path: 'recurring',
                  builder: (_, __) => const RecurringRulesScreen(),
                  routes: [
                    GoRoute(path: 'add', builder: (_, __) => const RecurringRuleFormScreen()),
                    GoRoute(
                      path: 'rule/:id',
                      builder: (_, state) =>
                          RecurringRuleFormScreen(ruleId: state.pathParameters['id']),
                    ),
                  ],
                ),
                GoRoute(
                  path: 'wallets',
                  builder: (_, __) => const WalletsScreen(),
                  routes: [
                    GoRoute(path: 'transfer', builder: (_, __) => const TransferScreen()),
                  ],
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: Routes.budgets,
              builder: (_, __) => const BudgetsScreen(),
              routes: [
                // Before ':budgetId' so "goals" isn't read as a budget id.
                GoRoute(
                  path: 'notifications',
                  builder: (_, __) => const NotificationSettingsScreen(),
                ),
                GoRoute(
                  path: 'goals',
                  builder: (_, __) => const GoalsScreen(),
                  routes: [
                    GoRoute(
                      path: ':goalId',
                      builder: (_, state) =>
                          GoalDetailScreen(goalId: state.pathParameters['goalId']!),
                      routes: [
                        GoRoute(
                          path: 'contribute',
                          builder: (_, state) =>
                              AddContributionScreen(goalId: state.pathParameters['goalId']!),
                        ),
                      ],
                    ),
                  ],
                ),
                GoRoute(
                  path: ':budgetId',
                  builder: (_, state) =>
                      BudgetDetailScreen(budgetId: state.pathParameters['budgetId']!),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: Routes.groups,
              builder: (_, __) => const GroupsScreen(),
              routes: [
                GoRoute(
                  path: ':groupId',
                  builder: (_, state) => GroupDetailScreen(groupId: state.pathParameters['groupId']!),
                  routes: [
                    GoRoute(
                      path: 'add-expense',
                      builder: (_, state) =>
                          AddSharedExpenseScreen(groupId: state.pathParameters['groupId']!),
                    ),
                  ],
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.reports, builder: (_, __) => const ReportsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: Routes.profile,
              builder: (_, __) => const ProfileScreen(),
              routes: [
                GoRoute(path: 'settings', builder: (_, __) => const SettingsScreen()),
                GoRoute(path: 'edit', builder: (_, __) => const EditProfileScreen()),
                GoRoute(path: 'categories', builder: (_, __) => const CategoriesManagerScreen())
              ],
            ),
          ]),
        ],
      ),
    ],
  );
});
