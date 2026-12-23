
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
import '../widgets/main_shell.dart';
import 'routes.dart';
import 'package:flutter/foundation.dart';
/// Decides where a user may go, based on sign-in and onboarding state.
/// Kept as a pure function so it is easy to unit-test.
String? authRedirect({
  required String location,
  required bool loading,
  required bool signedIn,
  required bool onboardingDone,
  bool recoveringPassword = false,
}) {

  //lw lesa byload aft7 al splash,if condtion lw true:lw false
  if (loading) return location == Routes.splash ? null : Routes.splash;
//check lw pages de whda mn authpaths
  final onAuthPage = Routes.authPaths.contains(location);

//lw not signed in send to welcome page
  if (!signedIn) return onAuthPage ? null : Routes.welcome;
  //in reset password thing
  if (recoveringPassword) {
    return location == Routes.resetPassword ? null : Routes.resetPassword;
  }
//you have to finish onboarding ashan afth home
  if (!onboardingDone) return location == Routes.onboarding ? null : Routes.onboarding;


  if (onAuthPage ||
      location == Routes.splash ||
      location == Routes.onboarding ||
      location == Routes.resetPassword) {
    return Routes.home;
  }
  return null;
}

final routerProvider = Provider<GoRouter>((ref) {//gorouter de package al feha routes of my app
  final refresh = ValueNotifier<int>(0);
  ref.listen(authStateProvider, (_, __) => refresh.value++);//lama state bta3t ay hd ttghyr fel auth inc the val
  ref.listen(myProfileProvider, (_, __) => refresh.value++);
  ref.listen(passwordRecoveryProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);//close it and free its space

  return GoRouter(
    initialLocation: Routes.splash,//first screen
    refreshListenable: refresh,//listenn y3ny akhly baly mn lw refresh atghyr

    redirect: (context, state) {
      final auth = ref.read(authStateProvider); //bshof current sigin state
      final profile = ref.read(myProfileProvider);//khls onboarding aw la?
      final signedIn = auth.valueOrNull != null;//user wla no
      return authRedirect(
        location: state.matchedLocation,//state de al hwa awez yro7ha fa hyro7

        loading: auth.isLoading || (signedIn && profile.isLoading && !profile.hasValue),
        signedIn: signedIn,
        onboardingDone: profile.valueOrNull?.onboardingDone ?? false,
        recoveringPassword: ref.read(passwordRecoveryProvider),//lw dost ala reset password
      );
    },
    routes: [//hena baa khlas user hyro7 al mkan al hwa awzo
      GoRoute(path: Routes.splash, builder: (_, __) => const SplashScreen()),
      GoRoute(path: Routes.welcome, builder: (_, __) => const WelcomeScreen()),
      GoRoute(path: Routes.login, builder: (_, __) => const LoginScreen()),
      GoRoute(path: Routes.signUp, builder: (_, __) => const SignUpScreen()),
      GoRoute(path: Routes.forgotPassword, builder: (_, __) => const ForgotPasswordScreen()),
      GoRoute(path: Routes.resetPassword, builder: (_, __) => const ResetPasswordScreen()),
      GoRoute(path: Routes.onboarding, builder: (_, __) => const OnboardingScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(shell: shell),
        branches: [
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
