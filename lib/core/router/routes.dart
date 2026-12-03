/// All route paths in one place. Add yours here, never hard-code strings.
class Routes {
  Routes._();

  static const splash = '/splash';
  static const welcome = '/welcome';
  static const login = '/login';
  static const signUp = '/signup';
  static const forgotPassword = '/forgot-password';
  static const onboarding = '/onboarding';
  static const resetPassword = '/reset-password';

  // Bottom navigation tabs
  static const home = '/home';
  static const budgets = '/budgets';
  static const groups = '/groups';
  static const reports = '/reports';
  static const profile = '/profile';

  static const authPaths = {welcome, login, signUp, forgotPassword};
}
