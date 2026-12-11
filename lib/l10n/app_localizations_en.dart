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
  String get addTransaction => 'Add transaction';

  @override
  String get editTransaction => 'Edit transaction';

  @override
  String get expense => 'Expense';

  @override
  String get income => 'Income';

  @override
  String get amountEgp => 'Amount (EGP)';

  @override
  String get wallet => 'Wallet';

  @override
  String get category => 'Category';

  @override
  String get pickCategory => 'Pick a category';

  @override
  String get chooseWallet => 'Choose a wallet';

  @override
  String get noteHint => 'Note, e.g. Uber to campus';

  @override
  String get merchantOptional => 'Merchant (optional)';

  @override
  String get dateLabel => 'Date';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get cancel => 'Cancel';

  @override
  String get deleteTransactionConfirm =>
      'Delete this transaction? Its amount goes back to the wallet.';

  @override
  String get transactionNotFound => 'This transaction no longer exists.';

  @override
  String get notEnoughMoney => 'Not enough money in this wallet';

  @override
  String get noTransactionsYet =>
      'No transactions this month yet. Tap + to add one.';

  @override
  String get thisMonth => 'This month';

  @override
  String get wallets => 'Wallets';

  @override
  String get totalBalance => 'Total balance';

  @override
  String get addWallet => 'Add wallet';

  @override
  String get editWallet => 'Edit wallet';

  @override
  String get openingBalance => 'Opening balance (EGP)';

  @override
  String get allowNegativeBalance => 'Allow negative balance';

  @override
  String get deleteWalletConfirm => 'Delete this wallet?';

  @override
  String get walletInUse =>
      'This wallet has transactions, so it can\'t be deleted';

  @override
  String get noWalletsYet => 'Add a wallet first';

  @override
  String get transfer => 'Transfer';

  @override
  String get fromWallet => 'From';

  @override
  String get toWallet => 'To';

  @override
  String get sameWalletError => 'Choose two different wallets';

  @override
  String get transferSaved => 'Transfer saved';

  @override
  String get seeAll => 'See all';

  @override
  String get searchTransactions => 'Search transactions';

  @override
  String get searchHint => 'Search notes and merchants';

  @override
  String get filters => 'Filters';

  @override
  String get applyFilters => 'Apply';

  @override
  String get clearAll => 'Clear all';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get filterAll => 'All';

  @override
  String get anyDate => 'Any date';

  @override
  String get minAmount => 'Min (EGP)';

  @override
  String get maxAmount => 'Max (EGP)';

  @override
  String get minAboveMax => 'Min must not be more than max';

  @override
  String get noMatchingTransactions => 'No transactions match your search.';

  @override
  String resultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '1 result',
    );
    return '$_temp0';
  }

  @override
  String get recurring => 'Recurring';

  @override
  String get addRecurring => 'Add recurring';

  @override
  String get editRecurring => 'Edit recurring';

  @override
  String get noRecurringRules =>
      'No recurring transactions yet. Add your rent, transport or subscriptions.';

  @override
  String get repeats => 'Repeats';

  @override
  String get freqDaily => 'Daily';

  @override
  String get freqWeekly => 'Weekly';

  @override
  String get freqMonthly => 'Monthly';

  @override
  String get freqYearly => 'Yearly';

  @override
  String get nextDate => 'Next date';

  @override
  String get nextDateHint =>
      'The transaction is added automatically on this date.';

  @override
  String nextOn(String date) {
    return 'Next: $date';
  }

  @override
  String get paused => 'Paused';

  @override
  String get ruleOverdue => 'Overdue: check the wallet balance';

  @override
  String get deleteRecurringConfirm =>
      'Delete this recurring transaction? Past transactions are kept.';

  @override
  String get ruleNotFound => 'This recurring transaction no longer exists.';

  @override
  String get scanReceipt => 'Scan receipt';

  @override
  String get takePhoto => 'Take a photo';

  @override
  String get chooseFromGallery => 'Choose from gallery';

  @override
  String get receiptConfirmTitle => 'Check the receipt details';

  @override
  String get receiptCheckHint => 'Please check each field before using it.';

  @override
  String get receiptNoAmount =>
      'We couldn\'t find the amount. Please type it from the receipt.';

  @override
  String get receiptScanFailed =>
      'Couldn\'t read the receipt. Try a clearer photo, or enter the details by hand.';

  @override
  String get useDetails => 'Use these details';
}
