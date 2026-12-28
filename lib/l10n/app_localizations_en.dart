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
  String get allowanceHelp =>
      'Used to work out how much you can safely spend each day. It isn\'t added to a wallet.';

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
  String safeToSpendUpcomingBills(String amount) {
    return 'Upcoming bills: $amount';
  }

  @override
  String get safeToSpendExplained =>
      'Your allowance minus what you spent and upcoming bills, split over the days left. It isn\'t your wallet balance.';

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
  String get budgetForecastTitle => 'Month-end forecast';

  @override
  String get budgetTransactions => 'Transactions';

  @override
  String get budgetNoTransactions => 'No spending in this budget yet.';

  @override
  String get budgetNotFound => 'This budget doesn\'t exist anymore.';

  @override
  String get backToBudgets => 'Back to budgets';

  @override
  String get goals => 'Savings goals';

  @override
  String get goalsEmptyTitle => 'No savings goals yet';

  @override
  String get goalsEmptyBody =>
      'Pick something to save for and we\'ll tell you how much to put aside each month.';

  @override
  String get addGoal => 'Add goal';

  @override
  String get newGoal => 'New goal';

  @override
  String get editGoal => 'Edit goal';

  @override
  String get goalName => 'Goal name (e.g. Laptop)';

  @override
  String get goalTarget => 'Target amount (EGP)';

  @override
  String get goalDeadline => 'Deadline (optional)';

  @override
  String get goalNoDeadline => 'No deadline';

  @override
  String get goalClearDeadline => 'Remove deadline';

  @override
  String get goalNameRequired => 'Enter a name';

  @override
  String goalSavedOf(String saved, String target) {
    return '$saved of $target';
  }

  @override
  String goalDue(String date) {
    return 'Due $date';
  }

  @override
  String get goalReached => 'Goal reached';

  @override
  String goalOnTrack(String amount) {
    return 'On track · save $amount a month';
  }

  @override
  String goalBehind(String shortfall, String amount) {
    return 'Behind by $shortfall · save $amount a month';
  }

  @override
  String goalOverdue(String amount) {
    return 'Deadline passed · $amount to go';
  }

  @override
  String goalToGo(String amount) {
    return '$amount to go';
  }

  @override
  String get goalsLoadError => 'Couldn\'t load your goals.';

  @override
  String get deleteGoalTitle => 'Delete this goal?';

  @override
  String get deleteGoalBody => 'The money you saved in it is deleted too.';

  @override
  String goalDetailOf(String target) {
    return 'of $target';
  }

  @override
  String get goalRowDeadline => 'Deadline';

  @override
  String get goalRowPerMonth => 'Needed per month';

  @override
  String get goalRowExpected => 'Should have saved by today';

  @override
  String get addContribution => 'Add contribution';

  @override
  String get contributionsTitle => 'Contributions';

  @override
  String get goalNoContributions =>
      'Nothing saved for this goal yet. Add your first contribution.';

  @override
  String get goalNotFound => 'This goal doesn\'t exist anymore.';

  @override
  String get backToGoals => 'Back to goals';

  @override
  String contributionTo(String goal) {
    return 'Adding to $goal';
  }

  @override
  String get contributionAmount => 'Amount (EGP)';

  @override
  String get contributionDate => 'Date';

  @override
  String get contributionAmountTooBig =>
      'That\'s too much for one contribution. Check the amount.';

  @override
  String get contributionSaveError =>
      'Couldn\'t save your contribution. Please try again.';

  @override
  String get notificationSettings => 'Notifications';

  @override
  String get notifBudgetAlertsHeader => 'Budget alerts';

  @override
  String get notifRemindersHeader => 'Reminders';

  @override
  String get notifBudget80 => 'At 80% of a budget';

  @override
  String get notifBudget80Sub => 'A heads-up while there\'s still some left.';

  @override
  String get notifBudget100 => 'When a budget is used up';

  @override
  String get notifBudget100Sub => 'At 100% of the limit.';

  @override
  String get notifAllowance => 'Allowance day';

  @override
  String notifAllowanceOn(int day) {
    return 'A reminder on day $day of every month, in the morning.';
  }

  @override
  String get notifAllowanceNoDay =>
      'Add your allowance day in your profile to use this.';

  @override
  String get notifBills => 'Bill reminders';

  @override
  String get notifBillsSub => 'A day before a recurring bill is due.';

  @override
  String get notifSettleUp => 'Settle-up reminders';

  @override
  String get notifSettleUpSub =>
      'Every Saturday evening while you owe money in a group.';

  @override
  String get notifSettleUpTitle => 'Time to settle up';

  @override
  String notifSettleUpBodyOne(String amount, String group) {
    return 'You owe $amount in $group.';
  }

  @override
  String notifSettleUpBodyMany(String amount) {
    return 'You owe $amount in your groups.';
  }

  @override
  String get notifPermissionDenied =>
      'Notifications are turned off for FinTrack. Turn them on in your phone\'s settings.';

  @override
  String get notifSaveError => 'Couldn\'t save that. Please try again.';

  @override
  String get notifLoadError => 'Couldn\'t load your notification settings.';

  @override
  String notifBudgetWarningTitle(String name, int percent) {
    return '$name is at $percent%';
  }

  @override
  String notifBudgetWarningBody(String remaining) {
    return '$remaining left in this budget.';
  }

  @override
  String notifBudgetExceededTitle(String name) {
    return '$name budget used up';
  }

  @override
  String notifBudgetExceededBody(String over) {
    return 'You\'re $over over this month.';
  }

  @override
  String get notifAllowanceTitle => 'It\'s allowance day';

  @override
  String get notifAllowanceBody =>
      'Log your allowance so your budget stays accurate.';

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
  String get chooseWallet => 'Choose a wallet';

  @override
  String get noteHint => 'Note, e.g. Uber to campus';

  @override
  String get merchantOptional => 'Merchant (optional)';

  @override
  String get dateLabel => 'Date';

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
  String get openingBalanceEntry => 'Opening balance';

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
  String transferBetween(String from, String to) {
    return '$from → $to';
  }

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

  @override
  String get newGroup => 'New group';

  @override
  String get groupNameHint => 'e.g. Flat 12, Dahab trip';

  @override
  String get groupNameRequired => 'Enter a group name';

  @override
  String nameTooLong(int max) {
    return 'Use $max characters or fewer';
  }

  @override
  String get renameGroup => 'Rename group';

  @override
  String get noGroups =>
      'No groups yet. Create one to split rent, food orders or trips with friends.';

  @override
  String get groupsLoadError =>
      'Couldn\'t load your groups. Groups need an internet connection.';

  @override
  String get groupNotFound => 'This group no longer exists.';

  @override
  String youAreOwed(String amount) {
    return 'You are owed $amount';
  }

  @override
  String youOwe(String amount) {
    return 'You owe $amount';
  }

  @override
  String get settledUp => 'Settled up';

  @override
  String getsBack(String amount) {
    return 'gets back $amount';
  }

  @override
  String owes(String amount) {
    return 'owes $amount';
  }

  @override
  String get you => 'You';

  @override
  String get groupExpenses => 'Expenses';

  @override
  String get groupBalances => 'Balances';

  @override
  String get groupMembers => 'Members';

  @override
  String get groupCreator => 'Creator';

  @override
  String get addExpense => 'Add expense';

  @override
  String get noGroupExpenses => 'No expenses yet. Add the first shared cost.';

  @override
  String paidByOn(String name, String date) {
    return '$name paid · $date';
  }

  @override
  String yourShare(String amount) {
    return 'Your share: $amount';
  }

  @override
  String get deleteExpenseTitle => 'Delete this expense?';

  @override
  String get deleteExpenseBody => 'Balances are worked out again without it.';

  @override
  String get addMember => 'Add member';

  @override
  String get memberEmail => 'Friend\'s email';

  @override
  String get memberEmailHint => 'They need a FinTrack account with this email.';

  @override
  String memberAdded(String name) {
    return '$name was added';
  }

  @override
  String get invalidEmail => 'Enter a valid email';

  @override
  String get leaveGroup => 'Leave group';

  @override
  String get leaveGroupTitle => 'Leave this group?';

  @override
  String get leaveGroupBody => 'You won\'t see its expenses any more.';

  @override
  String get leaveGroupUnsettled => 'Settle your balance before leaving.';

  @override
  String get deleteGroup => 'Delete group';

  @override
  String get deleteGroupTitle => 'Delete this group?';

  @override
  String get deleteGroupBody =>
      'Its expenses and payments are deleted for everyone.';

  @override
  String get errUserNotFound => 'No FinTrack user has this email.';

  @override
  String get errAlreadyMember => 'This person is already in the group.';

  @override
  String get errNotAllowed => 'Only the group creator can do this.';

  @override
  String get errOffline => 'No internet connection. Groups need to be online.';

  @override
  String get errGeneric => 'Something went wrong. Please try again.';

  @override
  String get expenseDescription => 'What was it for? e.g. Rent';

  @override
  String get expenseDescriptionRequired => 'Enter a description';

  @override
  String get invalidAmount => 'Enter an amount above 0 with up to 2 decimals';

  @override
  String get paidBy => 'Paid by';

  @override
  String get splitType => 'Split';

  @override
  String get splitEqual => 'Equally';

  @override
  String get splitExact => 'Amounts';

  @override
  String get splitPercent => 'Percent';

  @override
  String splitEachPays(String amount) {
    return '$amount each';
  }

  @override
  String splitLeft(String amount) {
    return '$amount left to assign';
  }

  @override
  String splitOver(String amount) {
    return '$amount too much';
  }

  @override
  String percentLeft(String percent) {
    return '$percent% left to assign';
  }

  @override
  String percentOver(String percent) {
    return '$percent% too much';
  }

  @override
  String get splitAllAssigned => 'Everything is assigned';

  @override
  String get errNoParticipants => 'Choose at least one person to split with.';

  @override
  String get errExactMismatch => 'The amounts must add up to the total.';

  @override
  String get errPercentMismatch => 'The percentages must add up to 100%.';

  @override
  String get settleUp => 'Settle up';

  @override
  String simplifiedHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count payments settle everything',
      one: '1 payment settles everything',
    );
    return '$_temp0';
  }

  @override
  String get allSettled => 'Everyone is settled up 🎉';

  @override
  String youPay(String name) {
    return 'You pay $name';
  }

  @override
  String paysYou(String name) {
    return '$name pays you';
  }

  @override
  String youPaid(String name) {
    return 'You paid $name';
  }

  @override
  String paidYou(String name) {
    return '$name paid you';
  }

  @override
  String youPaidOn(String date) {
    return 'You paid · $date';
  }

  @override
  String youGetBack(String amount) {
    return 'get back $amount';
  }

  @override
  String youOweShort(String amount) {
    return 'owe $amount';
  }

  @override
  String get deletePaymentTitle => 'Delete this payment?';

  @override
  String get deletePaymentBody => 'The debt comes back as it was before.';

  @override
  String get deleteGroupUnsettledBody =>
      'Some members still owe money. The group, its expenses and its debts are deleted for everyone.';

  @override
  String get expenseAdded => 'Expense added';

  @override
  String get expenseLabel => 'Description';

  @override
  String get currencyShort => 'EGP';

  @override
  String get groupAddFriendsFirst =>
      'Add your friends first, then share costs with them.';

  @override
  String get groupsWalletNote =>
      'This only updates the group, not your wallet. If you paid, add it to your wallet too.';

  @override
  String get signOutPendingTitle => 'Changes not uploaded yet';

  @override
  String signOutPendingBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes are',
      one: '1 change is',
    );
    return '$_temp0 only on this phone and will be lost if you sign out now. Connect to the internet and try again.';
  }

  @override
  String get staySignedIn => 'Stay signed in';

  @override
  String get signOutAnyway => 'Sign out anyway';

  @override
  String defaultCategoryName(String slug, String name) {
    String _temp0 = intl.Intl.selectLogic(slug, {
      'cat_food_drinks': 'Food & Drinks',
      'cat_groceries': 'Groceries',
      'cat_transport': 'Transport',
      'cat_rent_housing': 'Rent & Housing',
      'cat_mobile_internet': 'Mobile & Internet',
      'cat_education': 'Education',
      'cat_entertainment': 'Entertainment',
      'cat_shopping': 'Shopping',
      'cat_health': 'Health',
      'cat_subscriptions': 'Subscriptions',
      'cat_other': 'Other',
      'cat_allowance': 'Allowance',
      'cat_freelance': 'Freelance',
      'cat_tutoring': 'Tutoring',
      'cat_gift': 'Gift',
      'cat_other_income': 'Other income',
      'other': '$name',
    });
    return '$_temp0';
  }

  @override
  String categoryIconName(String icon) {
    String _temp0 = intl.Intl.selectLogic(icon, {
      'restaurant': 'Restaurant',
      'local_grocery_store': 'Shopping cart',
      'directions_bus': 'Bus',
      'home': 'Home',
      'phone_android': 'Phone',
      'school': 'Education',
      'movie': 'Movies',
      'shopping_bag': 'Shopping bag',
      'local_hospital': 'Health',
      'subscriptions': 'Subscriptions',
      'more_horiz': 'Other',
      'account_balance_wallet': 'Wallet',
      'laptop': 'Laptop',
      'menu_book': 'Book',
      'card_giftcard': 'Gift',
      'attach_money': 'Money',
      'local_cafe': 'Coffee',
      'fastfood': 'Fast food',
      'local_taxi': 'Taxi',
      'local_gas_station': 'Fuel',
      'flight': 'Travel',
      'sports_esports': 'Games',
      'fitness_center': 'Sports',
      'checkroom': 'Clothes',
      'spa': 'Beauty',
      'pets': 'Pets',
      'celebration': 'Party',
      'volunteer_activism': 'Charity',
      'work': 'Work',
      'savings': 'Savings',
      'music_note': 'Music',
      'build': 'Repairs',
      'local_laundry_service': 'Laundry',
      'print': 'Printing',
      'other': 'Icon',
    });
    return '$_temp0';
  }

  @override
  String paysTo(String from, String to) {
    return '$from pays $to';
  }

  @override
  String get markPaid => 'Mark paid';

  @override
  String get settleUpTitle => 'Record a payment';

  @override
  String get settleHint => 'Lower the amount for a partial payment.';

  @override
  String get settleConfirm => 'Save payment';

  @override
  String settleTooMuch(String amount) {
    return 'Can\'t be more than $amount';
  }

  @override
  String get paymentRecorded => 'Payment saved';

  @override
  String get takeFromWallet => 'Take it from my wallet';

  @override
  String get settleAddToWallet => 'Add to my wallet';

  @override
  String get settleWalletPay =>
      'Takes the amount out of the wallet you choose.';

  @override
  String get settleWalletReceive => 'Adds the amount to the wallet you choose.';

  @override
  String get walletUpdated => 'Your wallet is updated';

  @override
  String get walletNotRestored =>
      'Deleted from the group, but it is still in your wallet. Delete it on Home.';

  @override
  String waitingForPayer(String name) {
    return '$name marks it when they pay';
  }

  @override
  String get walletNotUpdated =>
      'Saved in the group, but your wallet wasn\'t updated. Add it on Home.';

  @override
  String get paymentsHistory => 'Payments';

  @override
  String paidBack(String from, String to) {
    return '$from paid $to';
  }

  @override
  String get account => 'Account';

  @override
  String get preferences => 'Preferences';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get profileSaved => 'Profile saved';

  @override
  String get fieldRequired => 'This field is required';

  @override
  String allowanceOnDay(int day) {
    return 'Monthly allowance · arrives on day $day';
  }

  @override
  String get settings => 'Settings';

  @override
  String get settingsSubtitle => 'Theme and language';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'Same as phone';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'Phone language';

  @override
  String get signOutTitle => 'Sign out?';

  @override
  String get signOutBody => 'Your data is saved to the cloud first.';

  @override
  String get categoriesManager => 'Categories';

  @override
  String get myCategories => 'Your categories';

  @override
  String get defaultCategories => 'Default categories';

  @override
  String get noCustomCategories =>
      'No categories of your own yet. Tap Add category.';

  @override
  String get addCategory => 'Add category';

  @override
  String get editCategory => 'Edit category';

  @override
  String get categoryName => 'Category name';

  @override
  String get categoryNameRequired => 'Enter a name';

  @override
  String get categoryNameTaken => 'You already have a category with this name.';

  @override
  String get categoryIcon => 'Icon';

  @override
  String get defaultCategoryLocked => 'Default categories can\'t be changed';

  @override
  String get deleteCategoryTitle => 'Delete this category?';

  @override
  String get deleteCategoryBody =>
      'Transactions in it are kept and show as a deleted category.';

  @override
  String get reportNetIncome => 'Net income';

  @override
  String get reportTotalIncome => 'Total income';

  @override
  String get reportTotalExpenses => 'Total expenses';

  @override
  String get reportSavingsRate => 'Savings rate';

  @override
  String get reportSpendingBreakdown => 'Spending breakdown';

  @override
  String get reportMonthlyStatistics => 'Monthly statistics';

  @override
  String get reportTransactionCount => 'Transactions';

  @override
  String get reportAverageExpense => 'Average expense';

  @override
  String get reportTopCategory => 'Highest spending category';

  @override
  String get reportUncategorized => 'Uncategorized';

  @override
  String get reportUnknownCategory => 'Unknown category';

  @override
  String get reportNoTransactions => 'No transactions this month';

  @override
  String get reportNoExpenses => 'No expenses this month';

  @override
  String get reportLoadError => 'Couldn\'t load reports';

  @override
  String get reportNotAvailable => 'N/A';

  @override
  String get reportCharts => 'Financial charts';

  @override
  String get reportCategoryChart => 'Spending by category';

  @override
  String get reportDailySpending => 'Daily spending';

  @override
  String get reportMonthlyComparison => 'Monthly comparison';

  @override
  String get reportIncomeVsExpenses => 'Income vs expenses';

  @override
  String get reportNoChartData => 'No data to display';

  @override
  String get reportChartDay => 'Day';

  @override
  String get reportLastSixMonths => 'Last 6 months';

  @override
  String get reportForecastTitle => 'Spending forecast';

  @override
  String get reportForecastThisMonth => 'This month';

  @override
  String get reportForecastEstimated => 'Estimated month-end spending';

  @override
  String reportForecastSpentSoFar(String amount) {
    return 'Spent so far: $amount';
  }

  @override
  String reportForecastDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
      zero: 'Last day of the month',
    );
    return '$_temp0';
  }

  @override
  String reportForecastBasis(String amount, int days) {
    return 'Based on an average of $amount a day over the last $days days';
  }

  @override
  String reportForecastOverBudget(String amount) {
    return '$amount over budget';
  }

  @override
  String reportForecastUnderBudget(String amount) {
    return '$amount under budget';
  }

  @override
  String get reportForecastOnBudget => 'Exactly on budget';

  @override
  String reportForecastNotEnoughDays(int count) {
    return 'Not enough data yet. The forecast needs at least $count days of history.';
  }

  @override
  String reportForecastNextMonth(String month) {
    return 'Next month: $month';
  }

  @override
  String reportForecastNextMonthBasis(String months) {
    return 'Average of $months';
  }

  @override
  String reportForecastNotEnoughMonths(int count) {
    return 'Not enough data yet. Next month\'s forecast needs at least $count full months of history.';
  }

  @override
  String get reportForecastDisclaimer =>
      'Estimates from your past spending, not a guarantee.';

  @override
  String get reportForecastExpectedDaily => 'Expected';

  @override
  String get reportAnomalyTitle => 'Unusual spending days';

  @override
  String get reportAnomalyNone => 'No unusual spending days this month.';

  @override
  String reportAnomalyNotEnoughData(int count) {
    return 'Not enough data yet. Days are checked once there are $count days of history.';
  }

  @override
  String reportAnomalyTimesUsual(String times, String usual) {
    return 'About $times× your usual $usual a day';
  }

  @override
  String reportAnomalyAboveUsual(String usual) {
    return 'More than your usual $usual a day';
  }

  @override
  String reportAnomalyLimit(String limit) {
    return 'Your usual range goes up to $limit a day';
  }

  @override
  String get reportAnomalyExplanation =>
      'A day is unusual when its spending is more than 2 standard deviations above your average of the 30 days before it. Unusual doesn\'t mean wrong.';

  @override
  String get reportAnomalyLegend => 'Unusual day';

  @override
  String get reportExportMenu => 'Export report';

  @override
  String get reportExportPdf => 'Export PDF';

  @override
  String get reportExportCsv => 'Export CSV';

  @override
  String get reportExportEmpty =>
      'There are no transactions to export this month.';

  @override
  String get reportExportFailed =>
      'Couldn\'t create the file. Please try again.';

  @override
  String get reportPdfTitle => 'Monthly report';

  @override
  String reportPdfGenerated(String date) {
    return 'Created on $date';
  }

  @override
  String get reportPdfSummary => 'Summary';

  @override
  String get reportPdfAmount => 'Amount';

  @override
  String get reportPdfShare => 'Share';

  @override
  String get reportPdfCount => 'Count';

  @override
  String get reportPdfTransactions => 'Transactions';

  @override
  String get reportPdfType => 'Type';

  @override
  String get reportPdfUnknownWallet => 'Unknown wallet';

  @override
  String reportPdfPage(int current, int total) {
    return 'Page $current of $total';
  }

  @override
  String get receiptAttached => 'Receipt photo attached';

  @override
  String get removeReceiptPhoto => 'Remove photo';

  @override
  String get receiptSaved => 'Receipt photo saved';

  @override
  String get receiptNotSaved =>
      'Saved, but the receipt photo could not be kept.';

  @override
  String notifBillTomorrowTitle(String name) {
    return '$name is due tomorrow';
  }

  @override
  String notifBillTodayTitle(String name) {
    return '$name is due today';
  }

  @override
  String notifBillBody(String amount) {
    return 'Have $amount ready in your wallet.';
  }

  @override
  String get notifBillFallbackName => 'A bill';

  @override
  String get adjustBalance => 'Adjust balance';

  @override
  String get adjustBalanceHint =>
      'Type what this wallet really holds now. We record the difference as a correction.';

  @override
  String get realBalance => 'Real balance (EGP)';

  @override
  String get balanceCorrection => 'Balance correction';

  @override
  String get balanceAdjusted => 'Balance updated';

  @override
  String allowanceLine(String amount, int days) {
    return 'Monthly allowance $amount · in $days days';
  }

  @override
  String get viewReceipt => 'Receipt photo';

  @override
  String get receiptViewFailed => 'Couldn\'t load the receipt photo';

  @override
  String get syncFailed =>
      'Couldn\'t sync. Your changes are saved on this phone.';

  @override
  String get convertCurrency => 'Convert from another currency';

  @override
  String get currency => 'Currency';

  @override
  String get foreignAmount => 'Amount in that currency';

  @override
  String get convert => 'Convert';

  @override
  String get useAmount => 'Use this amount';

  @override
  String get rateNoConnection =>
      'No connection. Check your internet, or type the amount in pounds.';

  @override
  String get rateBadAnswer =>
      'The rate service didn\'t answer properly. Try again later.';

  @override
  String rateUpdated(String date) {
    return 'Rate from $date';
  }

  @override
  String get errAmountEmpty => 'Enter an amount';

  @override
  String get errAmountFormat => 'Use a number with up to 2 decimals';

  @override
  String get errAmountZero => 'Amount must be more than 0';

  @override
  String get errPhoneEmpty => 'Enter your phone number';

  @override
  String get errPhoneInvalid => 'Enter a valid Egyptian mobile number';

  @override
  String errRequired(String field) {
    return '$field is required';
  }

  @override
  String get errEmailEmpty => 'Enter your email';

  @override
  String get errPasswordShort => 'Password must be at least 8 characters';

  @override
  String get errDateEmpty => 'Pick a date';

  @override
  String get errDateFuture => 'Date cannot be in the future';
}
