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
    Locale('en'),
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

  /// No description provided for @allowanceHelp.
  ///
  /// In en, this message translates to:
  /// **'Used to work out how much you can safely spend each day. It isn\'t added to a wallet.'**
  String get allowanceHelp;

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

  /// No description provided for @safeToSpendUpcomingBills.
  ///
  /// In en, this message translates to:
  /// **'Upcoming bills: {amount}'**
  String safeToSpendUpcomingBills(String amount);

  /// No description provided for @safeToSpendExplained.
  ///
  /// In en, this message translates to:
  /// **'Your allowance minus what you spent and upcoming bills, split over the days left. It isn\'t your wallet balance.'**
  String get safeToSpendExplained;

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

  /// No description provided for @budgetForecastTitle.
  ///
  /// In en, this message translates to:
  /// **'Month-end forecast'**
  String get budgetForecastTitle;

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

  /// No description provided for @notifSettleUp.
  ///
  /// In en, this message translates to:
  /// **'Settle-up reminders'**
  String get notifSettleUp;

  /// No description provided for @notifSettleUpSub.
  ///
  /// In en, this message translates to:
  /// **'Every Saturday evening while you owe money in a group.'**
  String get notifSettleUpSub;

  /// No description provided for @notifSettleUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Time to settle up'**
  String get notifSettleUpTitle;

  /// No description provided for @notifSettleUpBodyOne.
  ///
  /// In en, this message translates to:
  /// **'You owe {amount} in {group}.'**
  String notifSettleUpBodyOne(String amount, String group);

  /// No description provided for @notifSettleUpBodyMany.
  ///
  /// In en, this message translates to:
  /// **'You owe {amount} in your groups.'**
  String notifSettleUpBodyMany(String amount);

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

  /// No description provided for @openingBalanceEntry.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get openingBalanceEntry;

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

  /// No description provided for @transferBetween.
  ///
  /// In en, this message translates to:
  /// **'{from} → {to}'**
  String transferBetween(String from, String to);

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

  /// No description provided for @newGroup.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get newGroup;

  /// No description provided for @groupNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Flat 12, Dahab trip'**
  String get groupNameHint;

  /// No description provided for @groupNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a group name'**
  String get groupNameRequired;

  /// No description provided for @nameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use {max} characters or fewer'**
  String nameTooLong(int max);

  /// No description provided for @renameGroup.
  ///
  /// In en, this message translates to:
  /// **'Rename group'**
  String get renameGroup;

  /// No description provided for @noGroups.
  ///
  /// In en, this message translates to:
  /// **'No groups yet. Create one to split rent, food orders or trips with friends.'**
  String get noGroups;

  /// No description provided for @groupsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your groups. Groups need an internet connection.'**
  String get groupsLoadError;

  /// No description provided for @groupNotFound.
  ///
  /// In en, this message translates to:
  /// **'This group no longer exists.'**
  String get groupNotFound;

  /// No description provided for @youAreOwed.
  ///
  /// In en, this message translates to:
  /// **'You are owed {amount}'**
  String youAreOwed(String amount);

  /// No description provided for @youOwe.
  ///
  /// In en, this message translates to:
  /// **'You owe {amount}'**
  String youOwe(String amount);

  /// No description provided for @settledUp.
  ///
  /// In en, this message translates to:
  /// **'Settled up'**
  String get settledUp;

  /// No description provided for @getsBack.
  ///
  /// In en, this message translates to:
  /// **'gets back {amount}'**
  String getsBack(String amount);

  /// No description provided for @owes.
  ///
  /// In en, this message translates to:
  /// **'owes {amount}'**
  String owes(String amount);

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @groupExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get groupExpenses;

  /// No description provided for @groupBalances.
  ///
  /// In en, this message translates to:
  /// **'Balances'**
  String get groupBalances;

  /// No description provided for @groupMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get groupMembers;

  /// No description provided for @groupCreator.
  ///
  /// In en, this message translates to:
  /// **'Creator'**
  String get groupCreator;

  /// No description provided for @addExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get addExpense;

  /// No description provided for @noGroupExpenses.
  ///
  /// In en, this message translates to:
  /// **'No expenses yet. Add the first shared cost.'**
  String get noGroupExpenses;

  /// No description provided for @paidByOn.
  ///
  /// In en, this message translates to:
  /// **'{name} paid · {date}'**
  String paidByOn(String name, String date);

  /// No description provided for @yourShare.
  ///
  /// In en, this message translates to:
  /// **'Your share: {amount}'**
  String yourShare(String amount);

  /// No description provided for @deleteExpenseTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this expense?'**
  String get deleteExpenseTitle;

  /// No description provided for @deleteExpenseBody.
  ///
  /// In en, this message translates to:
  /// **'Balances are worked out again without it.'**
  String get deleteExpenseBody;

  /// No description provided for @addMember.
  ///
  /// In en, this message translates to:
  /// **'Add member'**
  String get addMember;

  /// No description provided for @memberEmail.
  ///
  /// In en, this message translates to:
  /// **'Friend\'s email'**
  String get memberEmail;

  /// No description provided for @memberEmailHint.
  ///
  /// In en, this message translates to:
  /// **'They need a FinTrack account with this email.'**
  String get memberEmailHint;

  /// No description provided for @memberAdded.
  ///
  /// In en, this message translates to:
  /// **'{name} was added'**
  String memberAdded(String name);

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get invalidEmail;

  /// No description provided for @leaveGroup.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get leaveGroup;

  /// No description provided for @leaveGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave this group?'**
  String get leaveGroupTitle;

  /// No description provided for @leaveGroupBody.
  ///
  /// In en, this message translates to:
  /// **'You won\'t see its expenses any more.'**
  String get leaveGroupBody;

  /// No description provided for @leaveGroupUnsettled.
  ///
  /// In en, this message translates to:
  /// **'Settle your balance before leaving.'**
  String get leaveGroupUnsettled;

  /// No description provided for @deleteGroup.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get deleteGroup;

  /// No description provided for @deleteGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this group?'**
  String get deleteGroupTitle;

  /// No description provided for @deleteGroupBody.
  ///
  /// In en, this message translates to:
  /// **'Its expenses and payments are deleted for everyone.'**
  String get deleteGroupBody;

  /// No description provided for @errUserNotFound.
  ///
  /// In en, this message translates to:
  /// **'No FinTrack user has this email.'**
  String get errUserNotFound;

  /// No description provided for @errAlreadyMember.
  ///
  /// In en, this message translates to:
  /// **'This person is already in the group.'**
  String get errAlreadyMember;

  /// No description provided for @errNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Only the group creator can do this.'**
  String get errNotAllowed;

  /// No description provided for @errOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Groups need to be online.'**
  String get errOffline;

  /// No description provided for @errGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errGeneric;

  /// No description provided for @expenseDescription.
  ///
  /// In en, this message translates to:
  /// **'What was it for? e.g. Rent'**
  String get expenseDescription;

  /// No description provided for @expenseDescriptionRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a description'**
  String get expenseDescriptionRequired;

  /// No description provided for @invalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above 0 with up to 2 decimals'**
  String get invalidAmount;

  /// No description provided for @paidBy.
  ///
  /// In en, this message translates to:
  /// **'Paid by'**
  String get paidBy;

  /// No description provided for @splitType.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get splitType;

  /// No description provided for @splitEqual.
  ///
  /// In en, this message translates to:
  /// **'Equally'**
  String get splitEqual;

  /// No description provided for @splitExact.
  ///
  /// In en, this message translates to:
  /// **'Amounts'**
  String get splitExact;

  /// No description provided for @splitPercent.
  ///
  /// In en, this message translates to:
  /// **'Percent'**
  String get splitPercent;

  /// No description provided for @splitEachPays.
  ///
  /// In en, this message translates to:
  /// **'{amount} each'**
  String splitEachPays(String amount);

  /// No description provided for @splitLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left to assign'**
  String splitLeft(String amount);

  /// No description provided for @splitOver.
  ///
  /// In en, this message translates to:
  /// **'{amount} too much'**
  String splitOver(String amount);

  /// No description provided for @percentLeft.
  ///
  /// In en, this message translates to:
  /// **'{percent}% left to assign'**
  String percentLeft(String percent);

  /// No description provided for @percentOver.
  ///
  /// In en, this message translates to:
  /// **'{percent}% too much'**
  String percentOver(String percent);

  /// No description provided for @splitAllAssigned.
  ///
  /// In en, this message translates to:
  /// **'Everything is assigned'**
  String get splitAllAssigned;

  /// No description provided for @errNoParticipants.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one person to split with.'**
  String get errNoParticipants;

  /// No description provided for @errExactMismatch.
  ///
  /// In en, this message translates to:
  /// **'The amounts must add up to the total.'**
  String get errExactMismatch;

  /// No description provided for @errPercentMismatch.
  ///
  /// In en, this message translates to:
  /// **'The percentages must add up to 100%.'**
  String get errPercentMismatch;

  /// No description provided for @settleUp.
  ///
  /// In en, this message translates to:
  /// **'Settle up'**
  String get settleUp;

  /// No description provided for @simplifiedHint.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 payment settles everything} other{{count} payments settle everything}}'**
  String simplifiedHint(int count);

  /// No description provided for @allSettled.
  ///
  /// In en, this message translates to:
  /// **'Everyone is settled up 🎉'**
  String get allSettled;

  /// No description provided for @youPay.
  ///
  /// In en, this message translates to:
  /// **'You pay {name}'**
  String youPay(String name);

  /// No description provided for @paysYou.
  ///
  /// In en, this message translates to:
  /// **'{name} pays you'**
  String paysYou(String name);

  /// No description provided for @youPaid.
  ///
  /// In en, this message translates to:
  /// **'You paid {name}'**
  String youPaid(String name);

  /// No description provided for @paidYou.
  ///
  /// In en, this message translates to:
  /// **'{name} paid you'**
  String paidYou(String name);

  /// No description provided for @youPaidOn.
  ///
  /// In en, this message translates to:
  /// **'You paid · {date}'**
  String youPaidOn(String date);

  /// No description provided for @youGetBack.
  ///
  /// In en, this message translates to:
  /// **'get back {amount}'**
  String youGetBack(String amount);

  /// No description provided for @youOweShort.
  ///
  /// In en, this message translates to:
  /// **'owe {amount}'**
  String youOweShort(String amount);

  /// No description provided for @deletePaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this payment?'**
  String get deletePaymentTitle;

  /// No description provided for @deletePaymentBody.
  ///
  /// In en, this message translates to:
  /// **'The debt comes back as it was before.'**
  String get deletePaymentBody;

  /// No description provided for @deleteGroupUnsettledBody.
  ///
  /// In en, this message translates to:
  /// **'Some members still owe money. The group, its expenses and its debts are deleted for everyone.'**
  String get deleteGroupUnsettledBody;

  /// No description provided for @expenseAdded.
  ///
  /// In en, this message translates to:
  /// **'Expense added'**
  String get expenseAdded;

  /// No description provided for @expenseLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get expenseLabel;

  /// No description provided for @currencyShort.
  ///
  /// In en, this message translates to:
  /// **'EGP'**
  String get currencyShort;

  /// No description provided for @groupAddFriendsFirst.
  ///
  /// In en, this message translates to:
  /// **'Add your friends first, then share costs with them.'**
  String get groupAddFriendsFirst;

  /// No description provided for @groupsWalletNote.
  ///
  /// In en, this message translates to:
  /// **'This only updates the group, not your wallet. If you paid, add it to your wallet too.'**
  String get groupsWalletNote;

  /// No description provided for @signOutPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Changes not uploaded yet'**
  String get signOutPendingTitle;

  /// No description provided for @signOutPendingBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change is} other{{count} changes are}} only on this phone and will be lost if you sign out now. Connect to the internet and try again.'**
  String signOutPendingBody(int count);

  /// No description provided for @staySignedIn.
  ///
  /// In en, this message translates to:
  /// **'Stay signed in'**
  String get staySignedIn;

  /// No description provided for @signOutAnyway.
  ///
  /// In en, this message translates to:
  /// **'Sign out anyway'**
  String get signOutAnyway;

  /// No description provided for @defaultCategoryName.
  ///
  /// In en, this message translates to:
  /// **'{slug, select, cat_food_drinks{Food & Drinks} cat_groceries{Groceries} cat_transport{Transport} cat_rent_housing{Rent & Housing} cat_mobile_internet{Mobile & Internet} cat_education{Education} cat_entertainment{Entertainment} cat_shopping{Shopping} cat_health{Health} cat_subscriptions{Subscriptions} cat_other{Other} cat_allowance{Allowance} cat_freelance{Freelance} cat_tutoring{Tutoring} cat_gift{Gift} cat_other_income{Other income} other{{name}}}'**
  String defaultCategoryName(String slug, String name);

  /// No description provided for @categoryIconName.
  ///
  /// In en, this message translates to:
  /// **'{icon, select, restaurant{Restaurant} local_grocery_store{Shopping cart} directions_bus{Bus} home{Home} phone_android{Phone} school{Education} movie{Movies} shopping_bag{Shopping bag} local_hospital{Health} subscriptions{Subscriptions} more_horiz{Other} account_balance_wallet{Wallet} laptop{Laptop} menu_book{Book} card_giftcard{Gift} attach_money{Money} local_cafe{Coffee} fastfood{Fast food} local_taxi{Taxi} local_gas_station{Fuel} flight{Travel} sports_esports{Games} fitness_center{Sports} checkroom{Clothes} spa{Beauty} pets{Pets} celebration{Party} volunteer_activism{Charity} work{Work} savings{Savings} music_note{Music} build{Repairs} local_laundry_service{Laundry} print{Printing} other{Icon}}'**
  String categoryIconName(String icon);

  /// No description provided for @paysTo.
  ///
  /// In en, this message translates to:
  /// **'{from} pays {to}'**
  String paysTo(String from, String to);

  /// No description provided for @markPaid.
  ///
  /// In en, this message translates to:
  /// **'Mark paid'**
  String get markPaid;

  /// No description provided for @settleUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Record a payment'**
  String get settleUpTitle;

  /// No description provided for @settleHint.
  ///
  /// In en, this message translates to:
  /// **'Lower the amount for a partial payment.'**
  String get settleHint;

  /// No description provided for @settleConfirm.
  ///
  /// In en, this message translates to:
  /// **'Save payment'**
  String get settleConfirm;

  /// No description provided for @settleTooMuch.
  ///
  /// In en, this message translates to:
  /// **'Can\'t be more than {amount}'**
  String settleTooMuch(String amount);

  /// No description provided for @paymentRecorded.
  ///
  /// In en, this message translates to:
  /// **'Payment saved'**
  String get paymentRecorded;

  /// No description provided for @takeFromWallet.
  ///
  /// In en, this message translates to:
  /// **'Take it from my wallet'**
  String get takeFromWallet;

  /// No description provided for @settleAddToWallet.
  ///
  /// In en, this message translates to:
  /// **'Add to my wallet'**
  String get settleAddToWallet;

  /// No description provided for @settleWalletPay.
  ///
  /// In en, this message translates to:
  /// **'Takes the amount out of the wallet you choose.'**
  String get settleWalletPay;

  /// No description provided for @settleWalletReceive.
  ///
  /// In en, this message translates to:
  /// **'Adds the amount to the wallet you choose.'**
  String get settleWalletReceive;

  /// No description provided for @walletUpdated.
  ///
  /// In en, this message translates to:
  /// **'Your wallet is updated'**
  String get walletUpdated;

  /// No description provided for @walletNotRestored.
  ///
  /// In en, this message translates to:
  /// **'Deleted from the group, but it is still in your wallet. Delete it on Home.'**
  String get walletNotRestored;

  /// No description provided for @waitingForPayer.
  ///
  /// In en, this message translates to:
  /// **'{name} marks it when they pay'**
  String waitingForPayer(String name);

  /// No description provided for @walletNotUpdated.
  ///
  /// In en, this message translates to:
  /// **'Saved in the group, but your wallet wasn\'t updated. Add it on Home.'**
  String get walletNotUpdated;

  /// No description provided for @paymentsHistory.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get paymentsHistory;

  /// No description provided for @paidBack.
  ///
  /// In en, this message translates to:
  /// **'{from} paid {to}'**
  String paidBack(String from, String to);

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @preferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferences;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved'**
  String get profileSaved;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get fieldRequired;

  /// No description provided for @allowanceOnDay.
  ///
  /// In en, this message translates to:
  /// **'Monthly allowance · arrives on day {day}'**
  String allowanceOnDay(int day);

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @settingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Theme and language'**
  String get settingsSubtitle;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'Same as phone'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Phone language'**
  String get languageSystem;

  /// No description provided for @signOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutTitle;

  /// No description provided for @signOutBody.
  ///
  /// In en, this message translates to:
  /// **'Your data is saved to the cloud first.'**
  String get signOutBody;

  /// No description provided for @categoriesManager.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categoriesManager;

  /// No description provided for @myCategories.
  ///
  /// In en, this message translates to:
  /// **'Your categories'**
  String get myCategories;

  /// No description provided for @defaultCategories.
  ///
  /// In en, this message translates to:
  /// **'Default categories'**
  String get defaultCategories;

  /// No description provided for @noCustomCategories.
  ///
  /// In en, this message translates to:
  /// **'No categories of your own yet. Tap Add category.'**
  String get noCustomCategories;

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get addCategory;

  /// No description provided for @editCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get editCategory;

  /// No description provided for @categoryName.
  ///
  /// In en, this message translates to:
  /// **'Category name'**
  String get categoryName;

  /// No description provided for @categoryNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get categoryNameRequired;

  /// No description provided for @categoryNameTaken.
  ///
  /// In en, this message translates to:
  /// **'You already have a category with this name.'**
  String get categoryNameTaken;

  /// No description provided for @categoryIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get categoryIcon;

  /// No description provided for @defaultCategoryLocked.
  ///
  /// In en, this message translates to:
  /// **'Default categories can\'t be changed'**
  String get defaultCategoryLocked;

  /// No description provided for @deleteCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this category?'**
  String get deleteCategoryTitle;

  /// No description provided for @deleteCategoryBody.
  ///
  /// In en, this message translates to:
  /// **'Transactions in it are kept and show as a deleted category.'**
  String get deleteCategoryBody;

  /// No description provided for @reportNetIncome.
  ///
  /// In en, this message translates to:
  /// **'Net income'**
  String get reportNetIncome;

  /// No description provided for @reportTotalIncome.
  ///
  /// In en, this message translates to:
  /// **'Total income'**
  String get reportTotalIncome;

  /// No description provided for @reportTotalExpenses.
  ///
  /// In en, this message translates to:
  /// **'Total expenses'**
  String get reportTotalExpenses;

  /// No description provided for @reportSavingsRate.
  ///
  /// In en, this message translates to:
  /// **'Savings rate'**
  String get reportSavingsRate;

  /// No description provided for @reportSpendingBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Spending breakdown'**
  String get reportSpendingBreakdown;

  /// No description provided for @reportMonthlyStatistics.
  ///
  /// In en, this message translates to:
  /// **'Monthly statistics'**
  String get reportMonthlyStatistics;

  /// No description provided for @reportTransactionCount.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get reportTransactionCount;

  /// No description provided for @reportAverageExpense.
  ///
  /// In en, this message translates to:
  /// **'Average expense'**
  String get reportAverageExpense;

  /// No description provided for @reportTopCategory.
  ///
  /// In en, this message translates to:
  /// **'Highest spending category'**
  String get reportTopCategory;

  /// No description provided for @reportUncategorized.
  ///
  /// In en, this message translates to:
  /// **'Uncategorized'**
  String get reportUncategorized;

  /// No description provided for @reportUnknownCategory.
  ///
  /// In en, this message translates to:
  /// **'Unknown category'**
  String get reportUnknownCategory;

  /// No description provided for @reportNoTransactions.
  ///
  /// In en, this message translates to:
  /// **'No transactions this month'**
  String get reportNoTransactions;

  /// No description provided for @reportNoExpenses.
  ///
  /// In en, this message translates to:
  /// **'No expenses this month'**
  String get reportNoExpenses;

  /// No description provided for @reportLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load reports'**
  String get reportLoadError;

  /// No description provided for @reportNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'N/A'**
  String get reportNotAvailable;

  /// No description provided for @reportCharts.
  ///
  /// In en, this message translates to:
  /// **'Financial charts'**
  String get reportCharts;

  /// No description provided for @reportCategoryChart.
  ///
  /// In en, this message translates to:
  /// **'Spending by category'**
  String get reportCategoryChart;

  /// No description provided for @reportDailySpending.
  ///
  /// In en, this message translates to:
  /// **'Daily spending'**
  String get reportDailySpending;

  /// No description provided for @reportMonthlyComparison.
  ///
  /// In en, this message translates to:
  /// **'Monthly comparison'**
  String get reportMonthlyComparison;

  /// No description provided for @reportIncomeVsExpenses.
  ///
  /// In en, this message translates to:
  /// **'Income vs expenses'**
  String get reportIncomeVsExpenses;

  /// No description provided for @reportNoChartData.
  ///
  /// In en, this message translates to:
  /// **'No data to display'**
  String get reportNoChartData;

  /// No description provided for @reportChartDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get reportChartDay;

  /// No description provided for @reportLastSixMonths.
  ///
  /// In en, this message translates to:
  /// **'Last 6 months'**
  String get reportLastSixMonths;

  /// No description provided for @reportForecastTitle.
  ///
  /// In en, this message translates to:
  /// **'Spending forecast'**
  String get reportForecastTitle;

  /// No description provided for @reportForecastThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get reportForecastThisMonth;

  /// No description provided for @reportForecastEstimated.
  ///
  /// In en, this message translates to:
  /// **'Estimated month-end spending'**
  String get reportForecastEstimated;

  /// No description provided for @reportForecastSpentSoFar.
  ///
  /// In en, this message translates to:
  /// **'Spent so far: {amount}'**
  String reportForecastSpentSoFar(String amount);

  /// No description provided for @reportForecastDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Last day of the month} =1{1 day left} other{{count} days left}}'**
  String reportForecastDaysLeft(int count);

  /// No description provided for @reportForecastBasis.
  ///
  /// In en, this message translates to:
  /// **'Based on an average of {amount} a day over the last {days} days'**
  String reportForecastBasis(String amount, int days);

  /// No description provided for @reportForecastOverBudget.
  ///
  /// In en, this message translates to:
  /// **'{amount} over budget'**
  String reportForecastOverBudget(String amount);

  /// No description provided for @reportForecastUnderBudget.
  ///
  /// In en, this message translates to:
  /// **'{amount} under budget'**
  String reportForecastUnderBudget(String amount);

  /// No description provided for @reportForecastOnBudget.
  ///
  /// In en, this message translates to:
  /// **'Exactly on budget'**
  String get reportForecastOnBudget;

  /// No description provided for @reportForecastNotEnoughDays.
  ///
  /// In en, this message translates to:
  /// **'Not enough data yet. The forecast needs at least {count} days of history.'**
  String reportForecastNotEnoughDays(int count);

  /// No description provided for @reportForecastNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month: {month}'**
  String reportForecastNextMonth(String month);

  /// No description provided for @reportForecastNextMonthBasis.
  ///
  /// In en, this message translates to:
  /// **'Average of {months}'**
  String reportForecastNextMonthBasis(String months);

  /// No description provided for @reportForecastNotEnoughMonths.
  ///
  /// In en, this message translates to:
  /// **'Not enough data yet. Next month\'s forecast needs at least {count} full months of history.'**
  String reportForecastNotEnoughMonths(int count);

  /// No description provided for @reportForecastDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Estimates from your past spending, not a guarantee.'**
  String get reportForecastDisclaimer;

  /// No description provided for @reportForecastExpectedDaily.
  ///
  /// In en, this message translates to:
  /// **'Expected'**
  String get reportForecastExpectedDaily;

  /// No description provided for @reportAnomalyTitle.
  ///
  /// In en, this message translates to:
  /// **'Unusual spending days'**
  String get reportAnomalyTitle;

  /// No description provided for @reportAnomalyNone.
  ///
  /// In en, this message translates to:
  /// **'No unusual spending days this month.'**
  String get reportAnomalyNone;

  /// No description provided for @reportAnomalyNotEnoughData.
  ///
  /// In en, this message translates to:
  /// **'Not enough data yet. Days are checked once there are {count} days of history.'**
  String reportAnomalyNotEnoughData(int count);

  /// No description provided for @reportAnomalyTimesUsual.
  ///
  /// In en, this message translates to:
  /// **'About {times}× your usual {usual} a day'**
  String reportAnomalyTimesUsual(String times, String usual);

  /// No description provided for @reportAnomalyAboveUsual.
  ///
  /// In en, this message translates to:
  /// **'More than your usual {usual} a day'**
  String reportAnomalyAboveUsual(String usual);

  /// No description provided for @reportAnomalyLimit.
  ///
  /// In en, this message translates to:
  /// **'Your usual range goes up to {limit} a day'**
  String reportAnomalyLimit(String limit);

  /// No description provided for @reportAnomalyExplanation.
  ///
  /// In en, this message translates to:
  /// **'A day is unusual when its spending is more than 2 standard deviations above your average of the 30 days before it. Unusual doesn\'t mean wrong.'**
  String get reportAnomalyExplanation;

  /// No description provided for @reportAnomalyLegend.
  ///
  /// In en, this message translates to:
  /// **'Unusual day'**
  String get reportAnomalyLegend;

  /// No description provided for @reportExportMenu.
  ///
  /// In en, this message translates to:
  /// **'Export report'**
  String get reportExportMenu;

  /// No description provided for @reportExportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export PDF'**
  String get reportExportPdf;

  /// No description provided for @reportExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get reportExportCsv;

  /// No description provided for @reportExportEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no transactions to export this month.'**
  String get reportExportEmpty;

  /// No description provided for @reportExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create the file. Please try again.'**
  String get reportExportFailed;

  /// No description provided for @reportPdfTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly report'**
  String get reportPdfTitle;

  /// No description provided for @reportPdfGenerated.
  ///
  /// In en, this message translates to:
  /// **'Created on {date}'**
  String reportPdfGenerated(String date);

  /// No description provided for @reportPdfSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get reportPdfSummary;

  /// No description provided for @reportPdfAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get reportPdfAmount;

  /// No description provided for @reportPdfShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get reportPdfShare;

  /// No description provided for @reportPdfCount.
  ///
  /// In en, this message translates to:
  /// **'Count'**
  String get reportPdfCount;

  /// No description provided for @reportPdfTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get reportPdfTransactions;

  /// No description provided for @reportPdfType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get reportPdfType;

  /// No description provided for @reportPdfUnknownWallet.
  ///
  /// In en, this message translates to:
  /// **'Unknown wallet'**
  String get reportPdfUnknownWallet;

  /// No description provided for @reportPdfPage.
  ///
  /// In en, this message translates to:
  /// **'Page {current} of {total}'**
  String reportPdfPage(int current, int total);

  /// No description provided for @receiptAttached.
  ///
  /// In en, this message translates to:
  /// **'Receipt photo attached'**
  String get receiptAttached;

  /// No description provided for @removeReceiptPhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removeReceiptPhoto;

  /// No description provided for @receiptSaved.
  ///
  /// In en, this message translates to:
  /// **'Receipt photo saved'**
  String get receiptSaved;

  /// No description provided for @receiptNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved, but the receipt photo could not be kept.'**
  String get receiptNotSaved;

  /// No description provided for @notifBillTomorrowTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} is due tomorrow'**
  String notifBillTomorrowTitle(String name);

  /// No description provided for @notifBillTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} is due today'**
  String notifBillTodayTitle(String name);

  /// No description provided for @notifBillBody.
  ///
  /// In en, this message translates to:
  /// **'Have {amount} ready in your wallet.'**
  String notifBillBody(String amount);

  /// No description provided for @notifBillFallbackName.
  ///
  /// In en, this message translates to:
  /// **'A bill'**
  String get notifBillFallbackName;

  /// No description provided for @adjustBalance.
  ///
  /// In en, this message translates to:
  /// **'Adjust balance'**
  String get adjustBalance;

  /// No description provided for @adjustBalanceHint.
  ///
  /// In en, this message translates to:
  /// **'Type what this wallet really holds now. We record the difference as a correction.'**
  String get adjustBalanceHint;

  /// No description provided for @realBalance.
  ///
  /// In en, this message translates to:
  /// **'Real balance (EGP)'**
  String get realBalance;

  /// No description provided for @balanceCorrection.
  ///
  /// In en, this message translates to:
  /// **'Balance correction'**
  String get balanceCorrection;

  /// No description provided for @balanceAdjusted.
  ///
  /// In en, this message translates to:
  /// **'Balance updated'**
  String get balanceAdjusted;

  /// No description provided for @allowanceLine.
  ///
  /// In en, this message translates to:
  /// **'Monthly allowance {amount} · in {days} days'**
  String allowanceLine(String amount, int days);

  /// No description provided for @viewReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt photo'**
  String get viewReceipt;

  /// No description provided for @receiptViewFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the receipt photo'**
  String get receiptViewFailed;

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sync. Your changes are saved on this phone.'**
  String get syncFailed;

  /// No description provided for @convertCurrency.
  ///
  /// In en, this message translates to:
  /// **'Convert from another currency'**
  String get convertCurrency;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// No description provided for @foreignAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount in that currency'**
  String get foreignAmount;

  /// No description provided for @convert.
  ///
  /// In en, this message translates to:
  /// **'Convert'**
  String get convert;

  /// No description provided for @useAmount.
  ///
  /// In en, this message translates to:
  /// **'Use this amount'**
  String get useAmount;

  /// No description provided for @rateNoConnection.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet, or type the amount in pounds.'**
  String get rateNoConnection;

  /// No description provided for @rateBadAnswer.
  ///
  /// In en, this message translates to:
  /// **'The rate service didn\'t answer properly. Try again later.'**
  String get rateBadAnswer;

  /// No description provided for @rateUpdated.
  ///
  /// In en, this message translates to:
  /// **'Rate from {date}'**
  String rateUpdated(String date);

  /// No description provided for @errAmountEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount'**
  String get errAmountEmpty;

  /// No description provided for @errAmountFormat.
  ///
  /// In en, this message translates to:
  /// **'Use a number with up to 2 decimals'**
  String get errAmountFormat;

  /// No description provided for @errAmountZero.
  ///
  /// In en, this message translates to:
  /// **'Amount must be more than 0'**
  String get errAmountZero;

  /// No description provided for @errPhoneEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number'**
  String get errPhoneEmpty;

  /// No description provided for @errPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Egyptian mobile number'**
  String get errPhoneInvalid;

  /// No description provided for @errRequired.
  ///
  /// In en, this message translates to:
  /// **'{field} is required'**
  String errRequired(String field);

  /// No description provided for @errEmailEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter your email'**
  String get errEmailEmpty;

  /// No description provided for @errPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters'**
  String get errPasswordShort;

  /// No description provided for @errDateEmpty.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get errDateEmpty;

  /// No description provided for @errDateFuture.
  ///
  /// In en, this message translates to:
  /// **'Date cannot be in the future'**
  String get errDateFuture;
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
    'that was used.',
  );
}
