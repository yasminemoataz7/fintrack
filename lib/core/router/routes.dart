class Routes {
  Routes._();
//strings ashan mghltsh fel ktaba we adkhl aaltol klmat de
  static const splash = '/splash';
  static const welcome = '/welcome';
  static const login = '/login';
  static const signUp = '/signup';
  static const forgotPassword = '/forgot-password';
  static const onboarding = '/onboarding';
  static const resetPassword = '/reset-password';

  // Bottom navigation tabs
  static const home = '/home';
  static const addTransaction = '/home/add';
  static String editTransaction(String id) => '/home/transaction/$id'; //dol keda ashan bykhdo id fa amlto function
  static const searchTransactions = '/home/search';
  static const recurring = '/home/recurring';
  static const addRecurring = '/home/recurring/add';
  static String editRecurring(String id) => '/home/recurring/rule/$id';
  static const wallets = '/home/wallets';
  static const transfer = '/home/wallets/transfer';
  static const budgets = '/budgets';
  static String budgetDetail(String budgetId) => '$budgets/$budgetId';
  static const goals = '/budgets/goals'; // savings goals list (M3)
  static String goalDetail(String goalId) => '$goals/$goalId';
  static String addContribution(String goalId) => '$goals/$goalId/contribute';
  static const notificationSettings = '/budgets/notifications'; // M3
  static const groups = '/groups';
  static String groupDetail(String groupId) => '$groups/$groupId'; // M4
  static String addSharedExpense(String groupId) => '$groups/$groupId/add-expense'; // M4
  static const reports = '/reports';
  static const profile = '/profile';
  static const settings = '/profile/settings'; // M4
  static const editProfile = '/profile/edit'; // M4
  static const categoriesManager = '/profile/categories'; // M4

  static const authPaths = {welcome, login, signUp, forgotPassword};
}
