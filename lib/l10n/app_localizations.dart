import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'FinTrack'**
  String get appTitle;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Make your allowance last.'**
  String get tagline;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get login;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get signUp;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccount;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPassword;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get sendResetLink;

  /// No description provided for @resetLinkSent.
  ///
  /// In en, this message translates to:
  /// **'Check your email for a reset link.'**
  String get resetLinkSent;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? Sign up'**
  String get noAccount;

  /// No description provided for @haveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Log in'**
  String get haveAccount;

  /// No description provided for @onboardingTitle.
  ///
  /// In en, this message translates to:
  /// **'Let\'s set up your allowance'**
  String get onboardingTitle;

  /// No description provided for @university.
  ///
  /// In en, this message translates to:
  /// **'University'**
  String get university;

  /// No description provided for @monthlyAllowance.
  ///
  /// In en, this message translates to:
  /// **'Monthly allowance (EGP)'**
  String get monthlyAllowance;

  /// No description provided for @allowanceDay.
  ///
  /// In en, this message translates to:
  /// **'Allowance arrives on day'**
  String get allowanceDay;

  /// No description provided for @allowanceDayHint.
  ///
  /// In en, this message translates to:
  /// **'Day of the month, 1–31'**
  String get allowanceDayHint;

  /// No description provided for @finish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finish;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @budgets.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get budgets;

  /// No description provided for @groups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get groups;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon — owned by {owner}'**
  String comingSoon(String owner);

  /// No description provided for @hello.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String hello(String name);

  /// No description provided for @welcomeTitleStart.
  ///
  /// In en, this message translates to:
  /// **'Your Personal'**
  String get welcomeTitleStart;

  /// No description provided for @welcomeTitleHighlight.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get welcomeTitleHighlight;

  /// No description provided for @welcomeTitleEnd.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get welcomeTitleEnd;

  /// No description provided for @signUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start your saving journey with a free FinTrack account.'**
  String get signUpSubtitle;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneNumber;

  /// No description provided for @createStrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Create a strong password'**
  String get createStrongPassword;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @passwordsDontMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords don\'t match'**
  String get passwordsDontMatch;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back'**
  String get welcomeBack;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Log in to keep your allowance on track.'**
  String get loginSubtitle;

  /// No description provided for @orDivider.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get orDivider;

  /// No description provided for @checkEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get checkEmailTitle;

  /// No description provided for @checkEmailBody.
  ///
  /// In en, this message translates to:
  /// **'We sent a confirmation link to {email}. Open it, then log in.'**
  String checkEmailBody(String email);

  /// No description provided for @goToLogin.
  ///
  /// In en, this message translates to:
  /// **'Go to Log in'**
  String get goToLogin;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we\'ll send you a link to reset your password.'**
  String get forgotPasswordSubtitle;

  /// No description provided for @backToLogin.
  ///
  /// In en, this message translates to:
  /// **'Back to Log in'**
  String get backToLogin;

  /// No description provided for @setNewPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Set New Password'**
  String get setNewPasswordTitle;

  /// No description provided for @setNewPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password for your account.'**
  String get setNewPasswordSubtitle;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @savePassword.
  ///
  /// In en, this message translates to:
  /// **'Save password'**
  String get savePassword;

  /// No description provided for @passwordUpdated.
  ///
  /// In en, this message translates to:
  /// **'Your password has been updated.'**
  String get passwordUpdated;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String stepOf(int current, int total);

  /// No description provided for @onbUniTitle.
  ///
  /// In en, this message translates to:
  /// **'Where do you study?'**
  String get onbUniTitle;

  /// No description provided for @onbUniSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll use this to personalise FinTrack for you.'**
  String get onbUniSubtitle;

  /// No description provided for @universityName.
  ///
  /// In en, this message translates to:
  /// **'University name'**
  String get universityName;

  /// No description provided for @popular.
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get popular;

  /// No description provided for @onbAllowanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Your monthly allowance'**
  String get onbAllowanceTitle;

  /// No description provided for @onbAllowanceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'How much do you usually get each month?'**
  String get onbAllowanceSubtitle;

  /// No description provided for @onbAllowanceTip.
  ///
  /// In en, this message translates to:
  /// **'Freelance or tutoring money can be added later as income.'**
  String get onbAllowanceTip;

  /// No description provided for @onbDayTitle.
  ///
  /// In en, this message translates to:
  /// **'When does it arrive?'**
  String get onbDayTitle;

  /// No description provided for @onbDaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick the day of the month you get your allowance.'**
  String get onbDaySubtitle;

  /// No description provided for @nextAllowanceInfo.
  ///
  /// In en, this message translates to:
  /// **'Next allowance: {date} · {days} days left'**
  String nextAllowanceInfo(String date, int days);

  /// No description provided for @onbWalletTitle.
  ///
  /// In en, this message translates to:
  /// **'Add your first wallet'**
  String get onbWalletTitle;

  /// No description provided for @onbWalletSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Where do you keep most of your money?'**
  String get onbWalletSubtitle;

  /// No description provided for @walletCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get walletCash;

  /// No description provided for @walletCashDesc.
  ///
  /// In en, this message translates to:
  /// **'Money in your pocket'**
  String get walletCashDesc;

  /// No description provided for @walletBank.
  ///
  /// In en, this message translates to:
  /// **'Bank card'**
  String get walletBank;

  /// No description provided for @walletBankDesc.
  ///
  /// In en, this message translates to:
  /// **'Debit or prepaid card'**
  String get walletBankDesc;

  /// No description provided for @walletMobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile wallet'**
  String get walletMobile;

  /// No description provided for @walletMobileDesc.
  ///
  /// In en, this message translates to:
  /// **'Vodafone Cash, InstaPay…'**
  String get walletMobileDesc;

  /// No description provided for @walletName.
  ///
  /// In en, this message translates to:
  /// **'Wallet name'**
  String get walletName;

  /// No description provided for @currentBalance.
  ///
  /// In en, this message translates to:
  /// **'Current balance'**
  String get currentBalance;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @finishSetup.
  ///
  /// In en, this message translates to:
  /// **'Finish setup'**
  String get finishSetup;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncSyncing;

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline: changes are saved on your phone and will sync later'**
  String get syncOffline;

  /// No description provided for @syncError.
  ///
  /// In en, this message translates to:
  /// **'Sync problem: tap to try again'**
  String get syncError;

  /// No description provided for @syncAllSaved.
  ///
  /// In en, this message translates to:
  /// **'All changes are saved to the cloud'**
  String get syncAllSaved;

  /// No description provided for @syncPending.
  ///
  /// In en, this message translates to:
  /// **'{count} changes waiting to upload'**
  String syncPending(int count);

  /// No description provided for @suggestedCategory.
  ///
  /// In en, this message translates to:
  /// **'Suggested: {name}'**
  String suggestedCategory(String name);

  /// No description provided for @tapToUse.
  ///
  /// In en, this message translates to:
  /// **'tap to use'**
  String get tapToUse;

  /// No description provided for @previousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @safeToSpendTitle.
  ///
  /// In en, this message translates to:
  /// **'Safe to spend today'**
  String get safeToSpendTitle;

  /// No description provided for @safeToSpendDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day until your allowance} other{{days} days until your allowance}}'**
  String safeToSpendDaysLeft(int days);

  /// No description provided for @safeToSpendOver.
  ///
  /// In en, this message translates to:
  /// **'You\'re over your allowance by {amount}'**
  String safeToSpendOver(String amount);

  /// No description provided for @safeToSpendNoAllowance.
  ///
  /// In en, this message translates to:
  /// **'Add your allowance in Profile to see how much you can spend each day.'**
  String get safeToSpendNoAllowance;

  /// No description provided for @budgetsAttention.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 budget needs attention} other{{count} budgets need attention}}'**
  String budgetsAttention(int count);

  /// No description provided for @overallBudget.
  ///
  /// In en, this message translates to:
  /// **'Overall budget'**
  String get overallBudget;

  /// No description provided for @categoryBudgets.
  ///
  /// In en, this message translates to:
  /// **'Category budgets'**
  String get categoryBudgets;

  /// No description provided for @budgetSpentOf.
  ///
  /// In en, this message translates to:
  /// **'{spent} of {limit}'**
  String budgetSpentOf(String spent, String limit);

  /// No description provided for @budgetLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String budgetLeft(String amount);

  /// No description provided for @budgetWarning.
  ///
  /// In en, this message translates to:
  /// **'{percent}% used · {amount} left'**
  String budgetWarning(int percent, String amount);

  /// No description provided for @budgetOver.
  ///
  /// In en, this message translates to:
  /// **'Over by {amount}'**
  String budgetOver(String amount);

  /// No description provided for @budgetsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No budgets for this month yet'**
  String get budgetsEmptyTitle;

  /// No description provided for @budgetsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Set a monthly limit and we\'ll warn you at 80% and 100%.'**
  String get budgetsEmptyBody;

  /// No description provided for @setBudget.
  ///
  /// In en, this message translates to:
  /// **'Set a budget'**
  String get setBudget;

  /// No description provided for @addBudget.
  ///
  /// In en, this message translates to:
  /// **'Add budget'**
  String get addBudget;

  /// No description provided for @budgetsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your budgets.'**
  String get budgetsLoadError;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @newBudget.
  ///
  /// In en, this message translates to:
  /// **'New budget'**
  String get newBudget;

  /// No description provided for @editBudget.
  ///
  /// In en, this message translates to:
  /// **'Edit budget'**
  String get editBudget;

  /// No description provided for @budgetCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get budgetCategory;

  /// No description provided for @budgetLimit.
  ///
  /// In en, this message translates to:
  /// **'Monthly limit (EGP)'**
  String get budgetLimit;

  /// No description provided for @pickCategory.
  ///
  /// In en, this message translates to:
  /// **'Pick a category'**
  String get pickCategory;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @budgetDuplicate.
  ///
  /// In en, this message translates to:
  /// **'This category already has a budget this month.'**
  String get budgetDuplicate;

  /// No description provided for @deletedCategory.
  ///
  /// In en, this message translates to:
  /// **'Deleted category'**
  String get deletedCategory;

  /// No description provided for @allCategoriesBudgeted.
  ///
  /// In en, this message translates to:
  /// **'Every category already has a budget this month.'**
  String get allCategoriesBudgeted;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @deleteBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this budget?'**
  String get deleteBudgetTitle;

  /// No description provided for @deleteBudgetBody.
  ///
  /// In en, this message translates to:
  /// **'Your transactions stay; only the limit is removed.'**
  String get deleteBudgetBody;

  /// No description provided for @budgetSaveError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save. Please try again.'**
  String get budgetSaveError;

  /// No description provided for @extraIncomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Extra income'**
  String get extraIncomeTitle;

  /// No description provided for @extraIncomePending.
  ///
  /// In en, this message translates to:
  /// **'Not used yet · tap to choose'**
  String get extraIncomePending;

  /// No description provided for @extraIncomeCounted.
  ///
  /// In en, this message translates to:
  /// **'Counted in safe-to-spend'**
  String get extraIncomeCounted;

  /// No description provided for @extraIncomeToBudget.
  ///
  /// In en, this message translates to:
  /// **'Added to the {category} budget'**
  String extraIncomeToBudget(String category);

  /// No description provided for @incomeFallbackName.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get incomeFallbackName;

  /// No description provided for @incomeDecisionTitle.
  ///
  /// In en, this message translates to:
  /// **'How should we use {amount}?'**
  String incomeDecisionTitle(String amount);

  /// No description provided for @incomeDecisionBody.
  ///
  /// In en, this message translates to:
  /// **'Extra income isn\'t counted anywhere until you choose.'**
  String get incomeDecisionBody;

  /// No description provided for @incomeUseLabel.
  ///
  /// In en, this message translates to:
  /// **'Use this money for'**
  String get incomeUseLabel;

  /// No description provided for @incomeUseSafe.
  ///
  /// In en, this message translates to:
  /// **'Safe-to-spend (anything)'**
  String get incomeUseSafe;

  /// No description provided for @incomeUseBudget.
  ///
  /// In en, this message translates to:
  /// **'{category} budget'**
  String incomeUseBudget(String category);

  /// No description provided for @incomeUsePick.
  ///
  /// In en, this message translates to:
  /// **'Choose how to use it'**
  String get incomeUsePick;

  /// No description provided for @incomeOnlySafeEarlier.
  ///
  /// In en, this message translates to:
  /// **'This came in last month, so it can only go to safe-to-spend.'**
  String get incomeOnlySafeEarlier;

  /// No description provided for @incomeNoBudgetsHint.
  ///
  /// In en, this message translates to:
  /// **'Set a category budget to put money toward it.'**
  String get incomeNoBudgetsHint;

  /// No description provided for @safeToSpendIncludesExtra.
  ///
  /// In en, this message translates to:
  /// **'Includes {amount} extra income'**
  String safeToSpendIncludesExtra(String amount);

  /// No description provided for @safeToSpendPendingIncome.
  ///
  /// In en, this message translates to:
  /// **'{amount} extra income not counted yet'**
  String safeToSpendPendingIncome(String amount);

  /// No description provided for @budgetIncludesExtra.
  ///
  /// In en, this message translates to:
  /// **'+{amount} extra income'**
  String budgetIncludesExtra(String amount);

  /// No description provided for @budgetDetailOf.
  ///
  /// In en, this message translates to:
  /// **'of {limit}'**
  String budgetDetailOf(String limit);

  /// No description provided for @budgetDetailWarning.
  ///
  /// In en, this message translates to:
  /// **'You\'ve used {percent}% of this budget.'**
  String budgetDetailWarning(int percent);

  /// No description provided for @budgetDetailOver.
  ///
  /// In en, this message translates to:
  /// **'You\'re over this budget by {amount}.'**
  String budgetDetailOver(String amount);

  /// No description provided for @budgetPacePerDay.
  ///
  /// In en, this message translates to:
  /// **'{amount} a day {days, plural, =1{for today} other{for the next {days} days}}'**
  String budgetPacePerDay(String amount, int days);

  /// No description provided for @budgetPaceNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing left to spend here this month.'**
  String get budgetPaceNone;

  /// No description provided for @budgetPaceWillExceed.
  ///
  /// In en, this message translates to:
  /// **'At this pace you\'ll go over by the end of the month.'**
  String get budgetPaceWillExceed;

  /// No description provided for @budgetTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get budgetTransactions;

  /// No description provided for @budgetNoTransactions.
  ///
  /// In en, this message translates to:
  /// **'No spending in this budget yet.'**
  String get budgetNoTransactions;

  /// No description provided for @budgetNotFound.
  ///
  /// In en, this message translates to:
  /// **'This budget doesn\'t exist anymore.'**
  String get budgetNotFound;

  /// No description provided for @backToBudgets.
  ///
  /// In en, this message translates to:
  /// **'Back to budgets'**
  String get backToBudgets;

  /// No description provided for @goals.
  ///
  /// In en, this message translates to:
  /// **'Savings goals'**
  String get goals;

  /// No description provided for @goalsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No savings goals yet'**
  String get goalsEmptyTitle;

  /// No description provided for @goalsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Pick something to save for and we\'ll tell you how much to put aside each month.'**
  String get goalsEmptyBody;

  /// No description provided for @addGoal.
  ///
  /// In en, this message translates to:
  /// **'Add goal'**
  String get addGoal;

  /// No description provided for @newGoal.
  ///
  /// In en, this message translates to:
  /// **'New goal'**
  String get newGoal;

  /// No description provided for @editGoal.
  ///
  /// In en, this message translates to:
  /// **'Edit goal'**
  String get editGoal;

  /// No description provided for @goalName.
  ///
  /// In en, this message translates to:
  /// **'Goal name (e.g. Laptop)'**
  String get goalName;

  /// No description provided for @goalTarget.
  ///
  /// In en, this message translates to:
  /// **'Target amount (EGP)'**
  String get goalTarget;

  /// No description provided for @goalDeadline.
  ///
  /// In en, this message translates to:
  /// **'Deadline (optional)'**
  String get goalDeadline;

  /// No description provided for @goalNoDeadline.
  ///
  /// In en, this message translates to:
  /// **'No deadline'**
  String get goalNoDeadline;

  /// No description provided for @goalClearDeadline.
  ///
  /// In en, this message translates to:
  /// **'Remove deadline'**
  String get goalClearDeadline;

  /// No description provided for @goalNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get goalNameRequired;

  /// No description provided for @goalSavedOf.
  ///
  /// In en, this message translates to:
  /// **'{saved} of {target}'**
  String goalSavedOf(String saved, String target);

  /// No description provided for @goalDue.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String goalDue(String date);

  /// No description provided for @goalReached.
  ///
  /// In en, this message translates to:
  /// **'Goal reached'**
  String get goalReached;

  /// No description provided for @goalOnTrack.
  ///
  /// In en, this message translates to:
  /// **'On track · save {amount} a month'**
  String goalOnTrack(String amount);

  /// No description provided for @goalBehind.
  ///
  /// In en, this message translates to:
  /// **'Behind by {shortfall} · save {amount} a month'**
  String goalBehind(String shortfall, String amount);

  /// No description provided for @goalOverdue.
  ///
  /// In en, this message translates to:
  /// **'Deadline passed · {amount} to go'**
  String goalOverdue(String amount);

  /// No description provided for @goalToGo.
  ///
  /// In en, this message translates to:
  /// **'{amount} to go'**
  String goalToGo(String amount);

  /// No description provided for @goalsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your goals.'**
  String get goalsLoadError;

  /// No description provided for @deleteGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this goal?'**
  String get deleteGoalTitle;

  /// No description provided for @deleteGoalBody.
  ///
  /// In en, this message translates to:
  /// **'The money you saved in it is deleted too.'**
  String get deleteGoalBody;

  /// No description provided for @goalDetailOf.
  ///
  /// In en, this message translates to:
  /// **'of {target}'**
  String goalDetailOf(String target);

  /// No description provided for @goalRowDeadline.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get goalRowDeadline;

  /// No description provided for @goalRowPerMonth.
  ///
  /// In en, this message translates to:
  /// **'Needed per month'**
  String get goalRowPerMonth;

  /// No description provided for @goalRowExpected.
  ///
  /// In en, this message translates to:
  /// **'Should have saved by today'**
  String get goalRowExpected;

  /// No description provided for @addContribution.
  ///
  /// In en, this message translates to:
  /// **'Add contribution'**
  String get addContribution;

  /// No description provided for @contributionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Contributions'**
  String get contributionsTitle;

  /// No description provided for @goalNoContributions.
  ///
  /// In en, this message translates to:
  /// **'Nothing saved for this goal yet. Add your first contribution.'**
  String get goalNoContributions;

  /// No description provided for @goalNotFound.
  ///
  /// In en, this message translates to:
  /// **'This goal doesn\'t exist anymore.'**
  String get goalNotFound;

  /// No description provided for @backToGoals.
  ///
  /// In en, this message translates to:
  /// **'Back to goals'**
  String get backToGoals;

  /// No description provided for @contributionTo.
  ///
  /// In en, this message translates to:
  /// **'Adding to {goal}'**
  String contributionTo(String goal);

  /// No description provided for @contributionAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount (EGP)'**
  String get contributionAmount;

  /// No description provided for @contributionDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get contributionDate;

  /// No description provided for @contributionAmountTooBig.
  ///
  /// In en, this message translates to:
  /// **'That\'s too much for one contribution. Check the amount.'**
  String get contributionAmountTooBig;

  /// No description provided for @contributionSaveError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your contribution. Please try again.'**
  String get contributionSaveError;

  /// No description provided for @notificationSettings.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationSettings;

  /// No description provided for @notifBudgetAlertsHeader.
  ///
  /// In en, this message translates to:
  /// **'Budget alerts'**
  String get notifBudgetAlertsHeader;

  /// No description provided for @notifRemindersHeader.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get notifRemindersHeader;

  /// No description provided for @notifBudget80.
  ///
  /// In en, this message translates to:
  /// **'At 80% of a budget'**
  String get notifBudget80;

  /// No description provided for @notifBudget80Sub.
  ///
  /// In en, this message translates to:
  /// **'A heads-up while there\'s still some left.'**
  String get notifBudget80Sub;

  /// No description provided for @notifBudget100.
  ///
  /// In en, this message translates to:
  /// **'When a budget is used up'**
  String get notifBudget100;

  /// No description provided for @notifBudget100Sub.
  ///
  /// In en, this message translates to:
  /// **'At 100% of the limit.'**
  String get notifBudget100Sub;

  /// No description provided for @notifAllowance.
  ///
  /// In en, this message translates to:
  /// **'Allowance day'**
  String get notifAllowance;

  /// No description provided for @notifAllowanceOn.
  ///
  /// In en, this message translates to:
  /// **'A reminder on day {day} of every month, in the morning.'**
  String notifAllowanceOn(int day);

  /// No description provided for @notifAllowanceNoDay.
  ///
  /// In en, this message translates to:
  /// **'Add your allowance day in your profile to use this.'**
  String get notifAllowanceNoDay;

  /// No description provided for @notifBills.
  ///
  /// In en, this message translates to:
  /// **'Bill reminders'**
  String get notifBills;

  /// No description provided for @notifBillsSub.
  ///
  /// In en, this message translates to:
  /// **'A day before a recurring bill is due.'**
  String get notifBillsSub;

  /// No description provided for @notifPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are turned off for FinTrack. Turn them on in your phone\'s settings.'**
  String get notifPermissionDenied;

  /// No description provided for @notifSaveError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save that. Please try again.'**
  String get notifSaveError;

  /// No description provided for @notifLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your notification settings.'**
  String get notifLoadError;

  /// No description provided for @notifBudgetWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} is at {percent}%'**
  String notifBudgetWarningTitle(String name, int percent);

  /// No description provided for @notifBudgetWarningBody.
  ///
  /// In en, this message translates to:
  /// **'{remaining} left in this budget.'**
  String notifBudgetWarningBody(String remaining);

  /// No description provided for @notifBudgetExceededTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} budget used up'**
  String notifBudgetExceededTitle(String name);

  /// No description provided for @notifBudgetExceededBody.
  ///
  /// In en, this message translates to:
  /// **'You\'re {over} over this month.'**
  String notifBudgetExceededBody(String over);

  /// No description provided for @notifAllowanceTitle.
  ///
  /// In en, this message translates to:
  /// **'It\'s allowance day'**
  String get notifAllowanceTitle;

  /// No description provided for @notifAllowanceBody.
  ///
  /// In en, this message translates to:
  /// **'Log your allowance so your budget stays accurate.'**
  String get notifAllowanceBody;

  /// No description provided for @addTransaction.
  ///
  /// In en, this message translates to:
  /// **'Add transaction'**
  String get addTransaction;

  /// No description provided for @editTransaction.
  ///
  /// In en, this message translates to:
  /// **'Edit transaction'**
  String get editTransaction;

  /// No description provided for @expense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get expense;

  /// No description provided for @income.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get income;

  /// No description provided for @amountEgp.
  ///
  /// In en, this message translates to:
  /// **'Amount (EGP)'**
  String get amountEgp;

  /// No description provided for @wallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get wallet;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @chooseWallet.
  ///
  /// In en, this message translates to:
  /// **'Choose a wallet'**
  String get chooseWallet;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'Note, e.g. Uber to campus'**
  String get noteHint;

  /// No description provided for @merchantOptional.
  ///
  /// In en, this message translates to:
  /// **'Merchant (optional)'**
  String get merchantOptional;

  /// No description provided for @dateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateLabel;

  /// No description provided for @deleteTransactionConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this transaction? Its amount goes back to the wallet.'**
  String get deleteTransactionConfirm;

  /// No description provided for @transactionNotFound.
  ///
  /// In en, this message translates to:
  /// **'This transaction no longer exists.'**
  String get transactionNotFound;

  /// No description provided for @notEnoughMoney.
  ///
  /// In en, this message translates to:
  /// **'Not enough money in this wallet'**
  String get notEnoughMoney;

  /// No description provided for @noTransactionsYet.
  ///
  /// In en, this message translates to:
  /// **'No transactions this month yet. Tap + to add one.'**
  String get noTransactionsYet;

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get thisMonth;

  /// No description provided for @wallets.
  ///
  /// In en, this message translates to:
  /// **'Wallets'**
  String get wallets;

  /// No description provided for @totalBalance.
  ///
  /// In en, this message translates to:
  /// **'Total balance'**
  String get totalBalance;

  /// No description provided for @addWallet.
  ///
  /// In en, this message translates to:
  /// **'Add wallet'**
  String get addWallet;

  /// No description provided for @editWallet.
  ///
  /// In en, this message translates to:
  /// **'Edit wallet'**
  String get editWallet;

  /// No description provided for @openingBalance.
  ///
  /// In en, this message translates to:
  /// **'Opening balance (EGP)'**
  String get openingBalance;

  /// No description provided for @allowNegativeBalance.
  ///
  /// In en, this message translates to:
  /// **'Allow negative balance'**
  String get allowNegativeBalance;

  /// No description provided for @deleteWalletConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this wallet?'**
  String get deleteWalletConfirm;

  /// No description provided for @walletInUse.
  ///
  /// In en, this message translates to:
  /// **'This wallet has transactions, so it can\'t be deleted'**
  String get walletInUse;

  /// No description provided for @noWalletsYet.
  ///
  /// In en, this message translates to:
  /// **'Add a wallet first'**
  String get noWalletsYet;

  /// No description provided for @transfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transfer;

  /// No description provided for @fromWallet.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get fromWallet;

  /// No description provided for @toWallet.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get toWallet;

  /// No description provided for @sameWalletError.
  ///
  /// In en, this message translates to:
  /// **'Choose two different wallets'**
  String get sameWalletError;

  /// No description provided for @transferSaved.
  ///
  /// In en, this message translates to:
  /// **'Transfer saved'**
  String get transferSaved;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @searchTransactions.
  ///
  /// In en, this message translates to:
  /// **'Search transactions'**
  String get searchTransactions;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search notes and merchants'**
  String get searchHint;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @applyFilters.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get applyFilters;

  /// No description provided for @clearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get clearAll;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @anyDate.
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get anyDate;

  /// No description provided for @minAmount.
  ///
  /// In en, this message translates to:
  /// **'Min (EGP)'**
  String get minAmount;

  /// No description provided for @maxAmount.
  ///
  /// In en, this message translates to:
  /// **'Max (EGP)'**
  String get maxAmount;

  /// No description provided for @minAboveMax.
  ///
  /// In en, this message translates to:
  /// **'Min must not be more than max'**
  String get minAboveMax;

  /// No description provided for @noMatchingTransactions.
  ///
  /// In en, this message translates to:
  /// **'No transactions match your search.'**
  String get noMatchingTransactions;

  /// No description provided for @resultsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 result} other{{count} results}}'**
  String resultsCount(int count);

  /// No description provided for @recurring.
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
  String get recurring;

  /// No description provided for @addRecurring.
  ///
  /// In en, this message translates to:
  /// **'Add recurring'**
  String get addRecurring;

  /// No description provided for @editRecurring.
  ///
  /// In en, this message translates to:
  /// **'Edit recurring'**
  String get editRecurring;

  /// No description provided for @noRecurringRules.
  ///
  /// In en, this message translates to:
  /// **'No recurring transactions yet. Add your rent, transport or subscriptions.'**
  String get noRecurringRules;

  /// No description provided for @repeats.
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get repeats;

  /// No description provided for @freqDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get freqDaily;

  /// No description provided for @freqWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get freqWeekly;

  /// No description provided for @freqMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get freqMonthly;

  /// No description provided for @freqYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get freqYearly;

  /// No description provided for @nextDate.
  ///
  /// In en, this message translates to:
  /// **'Next date'**
  String get nextDate;

  /// No description provided for @nextDateHint.
  ///
  /// In en, this message translates to:
  /// **'The transaction is added automatically on this date.'**
  String get nextDateHint;

  /// No description provided for @nextOn.
  ///
  /// In en, this message translates to:
  /// **'Next: {date}'**
  String nextOn(String date);

  /// No description provided for @paused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get paused;

  /// No description provided for @ruleOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue: check the wallet balance'**
  String get ruleOverdue;

  /// No description provided for @deleteRecurringConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this recurring transaction? Past transactions are kept.'**
  String get deleteRecurringConfirm;

  /// No description provided for @ruleNotFound.
  ///
  /// In en, this message translates to:
  /// **'This recurring transaction no longer exists.'**
  String get ruleNotFound;

  /// No description provided for @scanReceipt.
  ///
  /// In en, this message translates to:
  /// **'Scan receipt'**
  String get scanReceipt;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get takePhoto;

  /// No description provided for @chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseFromGallery;

  /// No description provided for @receiptConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Check the receipt details'**
  String get receiptConfirmTitle;

  /// No description provided for @receiptCheckHint.
  ///
  /// In en, this message translates to:
  /// **'Please check each field before using it.'**
  String get receiptCheckHint;

  /// No description provided for @receiptNoAmount.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find the amount. Please type it from the receipt.'**
  String get receiptNoAmount;

  /// No description provided for @receiptScanFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the receipt. Try a clearer photo, or enter the details by hand.'**
  String get receiptScanFailed;

  /// No description provided for @useDetails.
  ///
  /// In en, this message translates to:
  /// **'Use these details'**
  String get useDetails;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
