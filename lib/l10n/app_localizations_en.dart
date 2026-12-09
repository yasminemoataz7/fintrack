// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'FinTrack';

  @override
  String get tagline => 'Make your allowance last.';

  @override
  String get login => 'Log in';

  @override
  String get signUp => 'Sign up';

  @override
  String get createAccount => 'Create Account';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get fullName => 'Full name';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get resetPassword => 'Reset password';

  @override
  String get sendResetLink => 'Send reset link';

  @override
  String get resetLinkSent => 'Check your email for a reset link.';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get noAccount => 'Don\'t have an account? Sign up';

  @override
  String get haveAccount => 'Already have an account? Log in';

  @override
  String get onboardingTitle => 'Let\'s set up your allowance';

  @override
  String get university => 'University';

  @override
  String get monthlyAllowance => 'Monthly allowance (EGP)';

  @override
  String get allowanceDay => 'Allowance arrives on day';

  @override
  String get allowanceDayHint => 'Day of the month, 1–31';

  @override
  String get finish => 'Finish';

  @override
  String get home => 'Home';

  @override
  String get budgets => 'Budgets';

  @override
  String get groups => 'Groups';

  @override
  String get reports => 'Reports';

  @override
  String get profile => 'Profile';

  @override
  String get signOut => 'Sign out';

  @override
  String comingSoon(String owner) {
    return 'Coming soon — owned by $owner';
  }

  @override
  String hello(String name) {
    return 'Hello, $name';
  }

  @override
  String get welcomeTitleStart => 'Your Personal';

  @override
  String get welcomeTitleHighlight => 'Finance';

  @override
  String get welcomeTitleEnd => 'Assistant';

  @override
  String get signUpSubtitle =>
      'Start your saving journey with a free FinTrack account.';

  @override
  String get phoneNumber => 'Phone number';

  @override
  String get createStrongPassword => 'Create a strong password';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get passwordsDontMatch => 'Passwords don\'t match';

  @override
  String get welcomeBack => 'Welcome Back';

  @override
  String get loginSubtitle => 'Log in to keep your allowance on track.';

  @override
  String get orDivider => 'or';

  @override
  String get checkEmailTitle => 'Check your email';

  @override
  String checkEmailBody(String email) {
    return 'We sent a confirmation link to $email. Open it, then log in.';
  }

  @override
  String get goToLogin => 'Go to Log in';

  @override
  String get forgotPasswordTitle => 'Forgot Password?';

  @override
  String get forgotPasswordSubtitle =>
      'Enter your email and we\'ll send you a link to reset your password.';

  @override
  String get backToLogin => 'Back to Log in';

  @override
  String get setNewPasswordTitle => 'Set New Password';

  @override
  String get setNewPasswordSubtitle =>
      'Choose a new password for your account.';

  @override
  String get newPassword => 'New password';

  @override
  String get savePassword => 'Save password';

  @override
  String get passwordUpdated => 'Your password has been updated.';

  @override
  String stepOf(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get onbUniTitle => 'Where do you study?';

  @override
  String get onbUniSubtitle =>
      'We\'ll use this to personalise FinTrack for you.';

  @override
  String get universityName => 'University name';

  @override
  String get popular => 'Popular';

  @override
  String get onbAllowanceTitle => 'Your monthly allowance';

  @override
  String get onbAllowanceSubtitle => 'How much do you usually get each month?';

  @override
  String get onbAllowanceTip =>
      'Freelance or tutoring money can be added later as income.';

  @override
  String get onbDayTitle => 'When does it arrive?';

  @override
  String get onbDaySubtitle =>
      'Pick the day of the month you get your allowance.';

  @override
  String nextAllowanceInfo(String date, int days) {
    return 'Next allowance: $date · $days days left';
  }

  @override
  String get onbWalletTitle => 'Add your first wallet';

  @override
  String get onbWalletSubtitle => 'Where do you keep most of your money?';

  @override
  String get walletCash => 'Cash';

  @override
  String get walletCashDesc => 'Money in your pocket';

  @override
  String get walletBank => 'Bank card';

  @override
  String get walletBankDesc => 'Debit or prepaid card';

  @override
  String get walletMobile => 'Mobile wallet';

  @override
  String get walletMobileDesc => 'Vodafone Cash, InstaPay…';

  @override
  String get walletName => 'Wallet name';

  @override
  String get currentBalance => 'Current balance';

  @override
  String get continueLabel => 'Continue';

  @override
  String get finishSetup => 'Finish setup';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncSyncing => 'Syncing…';

  @override
  String get syncOffline =>
      'Offline: changes are saved on your phone and will sync later';

  @override
  String get syncError => 'Sync problem: tap to try again';

  @override
  String get syncAllSaved => 'All changes are saved to the cloud';

  @override
  String syncPending(int count) {
    return '$count changes waiting to upload';
  }

  @override
  String suggestedCategory(String name) {
    return 'Suggested: $name';
  }

  @override
  String get tapToUse => 'tap to use';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get safeToSpendTitle => 'Safe to spend today';

  @override
  String safeToSpendDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days until your allowance',
      one: '1 day until your allowance',
    );
    return '$_temp0';
  }

  @override
  String safeToSpendOver(String amount) {
    return 'You\'re over your allowance by $amount';
  }

  @override
  String get safeToSpendNoAllowance =>
      'Add your allowance in Profile to see how much you can spend each day.';

  @override
  String budgetsAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count budgets need attention',
      one: '1 budget needs attention',
    );
    return '$_temp0';
  }

  @override
  String get overallBudget => 'Overall budget';

  @override
  String get categoryBudgets => 'Category budgets';

  @override
  String budgetSpentOf(String spent, String limit) {
    return '$spent of $limit';
  }

  @override
  String budgetLeft(String amount) {
    return '$amount left';
  }

  @override
  String budgetWarning(int percent, String amount) {
    return '$percent% used · $amount left';
  }

  @override
  String budgetOver(String amount) {
    return 'Over by $amount';
  }

  @override
  String get budgetsEmptyTitle => 'No budgets for this month yet';

  @override
  String get budgetsEmptyBody =>
      'Set a monthly limit and we\'ll warn you at 80% and 100%.';

  @override
  String get setBudget => 'Set a budget';

  @override
  String get addBudget => 'Add budget';

  @override
  String get budgetsLoadError => 'Couldn\'t load your budgets.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get newBudget => 'New budget';

  @override
  String get editBudget => 'Edit budget';

  @override
  String get budgetCategory => 'Category';

  @override
  String get budgetLimit => 'Monthly limit (EGP)';

  @override
  String get pickCategory => 'Pick a category';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get budgetDuplicate =>
      'This category already has a budget this month.';

  @override
  String get deletedCategory => 'Deleted category';

  @override
  String get allCategoriesBudgeted =>
      'Every category already has a budget this month.';

  @override
  String get cancel => 'Cancel';

  @override
  String get deleteBudgetTitle => 'Delete this budget?';

  @override
  String get deleteBudgetBody =>
      'Your transactions stay; only the limit is removed.';

  @override
  String get budgetSaveError => 'Couldn\'t save. Please try again.';

  @override
  String get extraIncomeTitle => 'Extra income';

  @override
  String get extraIncomePending => 'Not used yet · tap to choose';

  @override
  String get extraIncomeCounted => 'Counted in safe-to-spend';

  @override
  String extraIncomeToBudget(String category) {
    return 'Added to the $category budget';
  }

  @override
  String get incomeFallbackName => 'Income';

  @override
  String incomeDecisionTitle(String amount) {
    return 'How should we use $amount?';
  }

  @override
  String get incomeDecisionBody =>
      'Extra income isn\'t counted anywhere until you choose.';

  @override
  String get incomeUseLabel => 'Use this money for';

  @override
  String get incomeUseSafe => 'Safe-to-spend (anything)';

  @override
  String incomeUseBudget(String category) {
    return '$category budget';
  }

  @override
  String get incomeUsePick => 'Choose how to use it';

  @override
  String get incomeOnlySafeEarlier =>
      'This came in last month, so it can only go to safe-to-spend.';

  @override
  String get incomeNoBudgetsHint =>
      'Set a category budget to put money toward it.';

  @override
  String safeToSpendIncludesExtra(String amount) {
    return 'Includes $amount extra income';
  }

  @override
  String safeToSpendPendingIncome(String amount) {
    return '$amount extra income not counted yet';
  }

  @override
  String budgetIncludesExtra(String amount) {
    return '+$amount extra income';
  }

  @override
  String budgetDetailOf(String limit) {
    return 'of $limit';
  }

  @override
  String budgetDetailWarning(int percent) {
    return 'You\'ve used $percent% of this budget.';
  }

  @override
  String budgetDetailOver(String amount) {
    return 'You\'re over this budget by $amount.';
  }

  @override
  String budgetPacePerDay(String amount, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'for the next $days days',
      one: 'for today',
    );
    return '$amount a day $_temp0';
  }

  @override
  String get budgetPaceNone => 'Nothing left to spend here this month.';

  @override
  String get budgetPaceWillExceed =>
      'At this pace you\'ll go over by the end of the month.';

  @override
  String get budgetTransactions => 'Transactions';

  @override
  String get budgetNoTransactions => 'No spending in this budget yet.';

  @override
  String get budgetNotFound => 'This budget doesn\'t exist anymore.';

  @override
  String get backToBudgets => 'Back to budgets';
}
