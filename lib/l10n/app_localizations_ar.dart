// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'فين تراك';

  @override
  String get tagline => 'خلّي مصروفك يكفّي الشهر.';

  @override
  String get login => 'تسجيل الدخول';

  @override
  String get signUp => 'إنشاء حساب';

  @override
  String get createAccount => 'إنشاء الحساب';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get fullName => 'الاسم بالكامل';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get resetPassword => 'إعادة تعيين كلمة المرور';

  @override
  String get sendResetLink => 'إرسال رابط إعادة التعيين';

  @override
  String get resetLinkSent => 'راجع بريدك الإلكتروني لرابط إعادة التعيين.';

  @override
  String get continueWithGoogle => 'المتابعة باستخدام جوجل';

  @override
  String get noAccount => 'ليس لديك حساب؟ أنشئ حسابًا';

  @override
  String get haveAccount => 'لديك حساب بالفعل؟ سجّل الدخول';

  @override
  String get onboardingTitle => 'لنضبط مصروفك الشهري';

  @override
  String get university => 'الجامعة';

  @override
  String get monthlyAllowance => 'المصروف الشهري (ج.م.)';

  @override
  String get allowanceDay => 'يوم وصول المصروف';

  @override
  String get allowanceDayHint => 'يوم من الشهر، من 1 إلى 31';

  @override
  String get allowanceHelp =>
      'نستخدمه لحساب المبلغ الذي يمكنك صرفه يوميًا بأمان، ولا يُضاف إلى أي محفظة.';

  @override
  String get finish => 'إنهاء';

  @override
  String get home => 'الرئيسية';

  @override
  String get budgets => 'الميزانيات';

  @override
  String get groups => 'المجموعات';

  @override
  String get reports => 'التقارير';

  @override
  String get profile => 'الملف الشخصي';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String comingSoon(String owner) {
    return 'قريبًا — مسؤولية $owner';
  }

  @override
  String hello(String name) {
    return 'أهلًا، $name';
  }

  @override
  String get welcomeTitleStart => 'مساعدك';

  @override
  String get welcomeTitleHighlight => 'المالي';

  @override
  String get welcomeTitleEnd => 'الشخصي';

  @override
  String get signUpSubtitle => 'ابدأ رحلة التوفير بحساب مجاني على FinTrack.';

  @override
  String get phoneNumber => 'رقم الموبايل';

  @override
  String get createStrongPassword => 'أنشئ كلمة مرور قوية';

  @override
  String get confirmPassword => 'تأكيد كلمة المرور';

  @override
  String get passwordsDontMatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get welcomeBack => 'أهلًا بعودتك';

  @override
  String get loginSubtitle => 'سجّل الدخول لتتابع مصروفك.';

  @override
  String get orDivider => 'أو';

  @override
  String get checkEmailTitle => 'راجع بريدك الإلكتروني';

  @override
  String checkEmailBody(String email) {
    return 'أرسلنا رابط تأكيد إلى $email. افتحه ثم سجّل الدخول.';
  }

  @override
  String get goToLogin => 'الذهاب لتسجيل الدخول';

  @override
  String get forgotPasswordTitle => 'نسيت كلمة المرور؟';

  @override
  String get forgotPasswordSubtitle =>
      'اكتب بريدك الإلكتروني وهنبعتلك رابط لإعادة تعيين كلمة المرور.';

  @override
  String get backToLogin => 'الرجوع لتسجيل الدخول';

  @override
  String get setNewPasswordTitle => 'كلمة مرور جديدة';

  @override
  String get setNewPasswordSubtitle => 'اختر كلمة مرور جديدة لحسابك.';

  @override
  String get newPassword => 'كلمة المرور الجديدة';

  @override
  String get savePassword => 'حفظ كلمة المرور';

  @override
  String get passwordUpdated => 'تم تحديث كلمة المرور.';

  @override
  String stepOf(int current, int total) {
    return 'الخطوة $current من $total';
  }

  @override
  String get onbUniTitle => 'بتدرس فين؟';

  @override
  String get onbUniSubtitle => 'هنستخدم ده عشان نخصص FinTrack ليك.';

  @override
  String get universityName => 'اسم الجامعة';

  @override
  String get popular => 'الأكثر اختيارًا';

  @override
  String get onbAllowanceTitle => 'مصروفك الشهري';

  @override
  String get onbAllowanceSubtitle => 'بتاخد كام عادةً كل شهر؟';

  @override
  String get onbAllowanceTip =>
      'فلوس الشغل الحر أو الدروس تقدر تضيفها بعدين كدخل.';

  @override
  String get onbDayTitle => 'المصروف بييجي إمتى؟';

  @override
  String get onbDaySubtitle => 'اختار اليوم من الشهر اللي بتاخد فيه مصروفك.';

  @override
  String nextAllowanceInfo(String date, int days) {
    return 'المصروف الجاي: $date · باقي $days يوم';
  }

  @override
  String get onbWalletTitle => 'أضف أول محفظة';

  @override
  String get onbWalletSubtitle => 'بتحتفظ بمعظم فلوسك فين؟';

  @override
  String get walletCash => 'كاش';

  @override
  String get walletCashDesc => 'الفلوس اللي في جيبك';

  @override
  String get walletBank => 'كارت بنك';

  @override
  String get walletBankDesc => 'كارت خصم أو مسبق الدفع';

  @override
  String get walletMobile => 'محفظة موبايل';

  @override
  String get walletMobileDesc => 'فودافون كاش، إنستاباي…';

  @override
  String get walletName => 'اسم المحفظة';

  @override
  String get currentBalance => 'الرصيد الحالي';

  @override
  String get continueLabel => 'متابعة';

  @override
  String get finishSetup => 'إنهاء الإعداد';

  @override
  String get syncNow => 'مزامنة الآن';

  @override
  String get syncSyncing => 'جارٍ المزامنة…';

  @override
  String get syncOffline =>
      'بدون إنترنت: التغييرات محفوظة على موبايلك وهتتزامن بعدين';

  @override
  String get syncError => 'مشكلة في المزامنة: اضغط للمحاولة تاني';

  @override
  String get syncAllSaved => 'كل التغييرات محفوظة على السحابة';

  @override
  String syncPending(int count) {
    return '$count تغيير مستني الرفع';
  }

  @override
  String suggestedCategory(String name) {
    return 'مقترح: $name';
  }

  @override
  String get tapToUse => 'اضغط للاستخدام';

  @override
  String get previousMonth => 'الشهر اللي فات';

  @override
  String get nextMonth => 'الشهر الجاي';

  @override
  String get safeToSpendTitle => 'تقدر تصرف النهارده';

  @override
  String safeToSpendDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days يوم على المصروف',
      few: '$days أيام على المصروف',
      two: 'يومين على المصروف',
      one: 'يوم واحد على المصروف',
    );
    return '$_temp0';
  }

  @override
  String safeToSpendOver(String amount) {
    return 'صرفت أكتر من مصروفك بـ $amount';
  }

  @override
  String safeToSpendUpcomingBills(String amount) {
    return 'فواتير جاية: $amount';
  }

  @override
  String get safeToSpendExplained =>
      'مصروفك ناقص اللي صرفته والفواتير الجاية، مقسوم على الأيام الباقية. ده مش رصيد محفظتك.';

  @override
  String get safeToSpendNoAllowance =>
      'ضيف مصروفك الشهري من البروفايل علشان تعرف تقدر تصرف قد إيه كل يوم.';

  @override
  String budgetsAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ميزانية محتاجة انتباه',
      few: '$count ميزانيات محتاجة انتباه',
      two: 'ميزانيتين محتاجين انتباه',
      one: 'ميزانية واحدة محتاجة انتباه',
    );
    return '$_temp0';
  }

  @override
  String get overallBudget => 'الميزانية الكلية';

  @override
  String get categoryBudgets => 'ميزانيات الفئات';

  @override
  String budgetSpentOf(String spent, String limit) {
    return '$spent من $limit';
  }

  @override
  String budgetLeft(String amount) {
    return 'فاضل $amount';
  }

  @override
  String budgetWarning(int percent, String amount) {
    return 'استخدمت $percent% · فاضل $amount';
  }

  @override
  String budgetOver(String amount) {
    return 'زيادة بـ $amount';
  }

  @override
  String get budgetsEmptyTitle => 'مفيش ميزانيات للشهر ده لسه';

  @override
  String get budgetsEmptyBody => 'حط حد شهري وهننبهك عند ٨٠٪ و١٠٠٪.';

  @override
  String get setBudget => 'حط ميزانية';

  @override
  String get addBudget => 'إضافة ميزانية';

  @override
  String get budgetsLoadError => 'معرفناش نحمّل ميزانياتك.';

  @override
  String get tryAgain => 'حاول تاني';

  @override
  String get newBudget => 'ميزانية جديدة';

  @override
  String get editBudget => 'تعديل الميزانية';

  @override
  String get budgetCategory => 'الفئة';

  @override
  String get budgetLimit => 'الحد الشهري (ج.م)';

  @override
  String get pickCategory => 'اختار فئة';

  @override
  String get save => 'حفظ';

  @override
  String get delete => 'حذف';

  @override
  String get budgetDuplicate => 'الفئة دي ليها ميزانية الشهر ده بالفعل.';

  @override
  String get deletedCategory => 'فئة محذوفة';

  @override
  String get allCategoriesBudgeted => 'كل الفئات ليها ميزانية الشهر ده.';

  @override
  String get cancel => 'إلغاء';

  @override
  String get deleteBudgetTitle => 'تمسح الميزانية دي؟';

  @override
  String get deleteBudgetBody =>
      'معاملاتك هتفضل زي ما هي، الحد بس هو اللي هيتمسح.';

  @override
  String get budgetSaveError => 'ماقدرناش نحفظ. جرّب تاني.';

  @override
  String get extraIncomeTitle => 'دخل إضافي';

  @override
  String get extraIncomePending => 'لسه ما اتحددش · دوس عشان تختار';

  @override
  String get extraIncomeCounted => 'محسوب في المصروف الآمن';

  @override
  String extraIncomeToBudget(String category) {
    return 'اتضاف لميزانية $category';
  }

  @override
  String get incomeFallbackName => 'دخل';

  @override
  String incomeDecisionTitle(String amount) {
    return 'نستخدم $amount في إيه؟';
  }

  @override
  String get incomeDecisionBody =>
      'الدخل الإضافي مش بيتحسب في أي حاجة لحد ما تختار.';

  @override
  String get incomeUseLabel => 'استخدم الفلوس دي في';

  @override
  String get incomeUseSafe => 'المصروف الآمن (أي حاجة)';

  @override
  String incomeUseBudget(String category) {
    return 'ميزانية $category';
  }

  @override
  String get incomeUsePick => 'اختار هتستخدمها إزاي';

  @override
  String get incomeOnlySafeEarlier =>
      'الفلوس دي جت الشهر اللي فات، فممكن تروح للمصروف الآمن بس.';

  @override
  String get incomeNoBudgetsHint => 'حط ميزانية لفئة عشان تقدر تحط فيها فلوس.';

  @override
  String safeToSpendIncludesExtra(String amount) {
    return 'شامل $amount دخل إضافي';
  }

  @override
  String safeToSpendPendingIncome(String amount) {
    return '$amount دخل إضافي لسه مش محسوب';
  }

  @override
  String budgetIncludesExtra(String amount) {
    return '+$amount دخل إضافي';
  }

  @override
  String budgetDetailOf(String limit) {
    return 'من $limit';
  }

  @override
  String budgetDetailWarning(int percent) {
    return 'استخدمت $percent% من الميزانية دي.';
  }

  @override
  String budgetDetailOver(String amount) {
    return 'عديت الميزانية دي بـ $amount.';
  }

  @override
  String budgetPacePerDay(String amount, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'لمدة $days يوم',
      few: 'لمدة $days أيام',
      two: 'لمدة يومين',
      one: 'النهارده بس',
    );
    return '$amount في اليوم $_temp0';
  }

  @override
  String get budgetPaceNone => 'مفيش فلوس فاضلة هنا الشهر ده.';

  @override
  String get budgetPaceWillExceed =>
      'لو كملت بنفس المعدل هتعدي الميزانية قبل آخر الشهر.';

  @override
  String get budgetForecastTitle => 'توقع آخر الشهر';

  @override
  String get budgetTransactions => 'المعاملات';

  @override
  String get budgetNoTransactions => 'مفيش مصاريف في الميزانية دي لسه.';

  @override
  String get budgetNotFound => 'الميزانية دي مبقتش موجودة.';

  @override
  String get backToBudgets => 'ارجع للميزانيات';

  @override
  String get goals => 'أهداف الادخار';

  @override
  String get goalsEmptyTitle => 'مفيش أهداف ادخار لسه';

  @override
  String get goalsEmptyBody =>
      'اختار حاجة نفسك تجمع ليها فلوس وهنقولك تحوّش قد إيه كل شهر.';

  @override
  String get addGoal => 'ضيف هدف';

  @override
  String get newGoal => 'هدف جديد';

  @override
  String get editGoal => 'تعديل الهدف';

  @override
  String get goalName => 'اسم الهدف (مثلاً لابتوب)';

  @override
  String get goalTarget => 'المبلغ المطلوب (جنيه)';

  @override
  String get goalDeadline => 'الموعد النهائي (اختياري)';

  @override
  String get goalNoDeadline => 'من غير موعد';

  @override
  String get goalClearDeadline => 'شيل الموعد';

  @override
  String get goalNameRequired => 'اكتب اسم';

  @override
  String goalSavedOf(String saved, String target) {
    return '$saved من $target';
  }

  @override
  String goalDue(String date) {
    return 'الموعد $date';
  }

  @override
  String get goalReached => 'وصلت للهدف';

  @override
  String goalOnTrack(String amount) {
    return 'ماشي صح · حوّش $amount في الشهر';
  }

  @override
  String goalBehind(String shortfall, String amount) {
    return 'متأخر بـ $shortfall · حوّش $amount في الشهر';
  }

  @override
  String goalOverdue(String amount) {
    return 'الموعد عدّى · فاضل $amount';
  }

  @override
  String goalToGo(String amount) {
    return 'فاضل $amount';
  }

  @override
  String get goalsLoadError => 'ماقدرناش نحمّل أهدافك.';

  @override
  String get deleteGoalTitle => 'تمسح الهدف ده؟';

  @override
  String get deleteGoalBody => 'الفلوس اللي حوّشتها فيه هتتمسح كمان.';

  @override
  String goalDetailOf(String target) {
    return 'من $target';
  }

  @override
  String get goalRowDeadline => 'الموعد النهائي';

  @override
  String get goalRowPerMonth => 'المطلوب كل شهر';

  @override
  String get goalRowExpected => 'المفروض تكون حوّشت لحد النهارده';

  @override
  String get addContribution => 'ضيف مبلغ';

  @override
  String get contributionsTitle => 'المبالغ اللي اتضافت';

  @override
  String get goalNoContributions => 'لسه ماحوّشتش حاجة للهدف ده. ضيف أول مبلغ.';

  @override
  String get goalNotFound => 'الهدف ده مبقاش موجود.';

  @override
  String get backToGoals => 'ارجع للأهداف';

  @override
  String contributionTo(String goal) {
    return 'بتضيف لـ $goal';
  }

  @override
  String get contributionAmount => 'المبلغ (جنيه)';

  @override
  String get contributionDate => 'التاريخ';

  @override
  String get contributionAmountTooBig =>
      'المبلغ كبير قوي على إضافة واحدة. راجع المبلغ.';

  @override
  String get contributionSaveError => 'ماقدرناش نحفظ المبلغ. جرّب تاني.';

  @override
  String get notificationSettings => 'الإشعارات';

  @override
  String get notifBudgetAlertsHeader => 'تنبيهات الميزانية';

  @override
  String get notifRemindersHeader => 'التذكيرات';

  @override
  String get notifBudget80 => 'لما الميزانية توصل ٨٠٪';

  @override
  String get notifBudget80Sub => 'تنبيه وانت لسه فاضلك حاجة.';

  @override
  String get notifBudget100 => 'لما الميزانية تخلص';

  @override
  String get notifBudget100Sub => 'عند ١٠٠٪ من الحد.';

  @override
  String get notifAllowance => 'يوم المصروف';

  @override
  String notifAllowanceOn(int day) {
    return 'تذكير يوم $day من كل شهر الصبح.';
  }

  @override
  String get notifAllowanceNoDay =>
      'ضيف يوم المصروف في بروفايلك عشان تشغّل ده.';

  @override
  String get notifBills => 'تذكير الفواتير';

  @override
  String get notifBillsSub => 'قبل ميعاد الفاتورة المتكررة بيوم.';

  @override
  String get notifSettleUp => 'تذكير تسوية الديون';

  @override
  String get notifSettleUpSub =>
      'كل يوم سبت بالليل طول ما عليك فلوس في مجموعة.';

  @override
  String get notifSettleUpTitle => 'وقت تسوية الديون';

  @override
  String notifSettleUpBodyOne(String amount, String group) {
    return 'عليك $amount في $group.';
  }

  @override
  String notifSettleUpBodyMany(String amount) {
    return 'عليك $amount في مجموعاتك.';
  }

  @override
  String get notifPermissionDenied =>
      'الإشعارات مقفولة لـ FinTrack. افتحها من إعدادات تليفونك.';

  @override
  String get notifSaveError => 'ماقدرناش نحفظ ده. جرّب تاني.';

  @override
  String get notifLoadError => 'ماقدرناش نحمّل إعدادات الإشعارات.';

  @override
  String notifBudgetWarningTitle(String name, int percent) {
    return '$name وصلت $percent٪';
  }

  @override
  String notifBudgetWarningBody(String remaining) {
    return 'فاضل $remaining في الميزانية دي.';
  }

  @override
  String notifBudgetExceededTitle(String name) {
    return 'ميزانية $name خلصت';
  }

  @override
  String notifBudgetExceededBody(String over) {
    return 'انت زايد $over الشهر ده.';
  }

  @override
  String get notifAllowanceTitle => 'النهارده يوم المصروف';

  @override
  String get notifAllowanceBody => 'سجّل مصروفك عشان ميزانيتك تفضل دقيقة.';

  @override
  String get addTransaction => 'إضافة معاملة';

  @override
  String get editTransaction => 'تعديل المعاملة';

  @override
  String get expense => 'مصروف';

  @override
  String get income => 'دخل';

  @override
  String get amountEgp => 'المبلغ (ج.م.)';

  @override
  String get wallet => 'المحفظة';

  @override
  String get category => 'الفئة';

  @override
  String get chooseWallet => 'اختار محفظة';

  @override
  String get noteHint => 'ملاحظة، مثلاً أوبر للجامعة';

  @override
  String get merchantOptional => 'المكان (اختياري)';

  @override
  String get dateLabel => 'التاريخ';

  @override
  String get deleteTransactionConfirm =>
      'تمسح المعاملة دي؟ المبلغ هيرجع للمحفظة.';

  @override
  String get transactionNotFound => 'المعاملة دي مش موجودة.';

  @override
  String get notEnoughMoney => 'الفلوس في المحفظة دي مش كفاية';

  @override
  String get noTransactionsYet =>
      'مفيش معاملات الشهر ده لسه. اضغط + عشان تضيف.';

  @override
  String get thisMonth => 'الشهر ده';

  @override
  String get wallets => 'المحافظ';

  @override
  String get totalBalance => 'إجمالي الرصيد';

  @override
  String get addWallet => 'إضافة محفظة';

  @override
  String get editWallet => 'تعديل المحفظة';

  @override
  String get openingBalance => 'الرصيد الأول (ج.م.)';

  @override
  String get openingBalanceEntry => 'الرصيد الأول';

  @override
  String get allowNegativeBalance => 'السماح برصيد بالسالب';

  @override
  String get deleteWalletConfirm => 'تمسح المحفظة دي؟';

  @override
  String get walletInUse => 'المحفظة دي عليها معاملات، مينفعش تتمسح';

  @override
  String get noWalletsYet => 'ضيف محفظة الأول';

  @override
  String get transfer => 'تحويل';

  @override
  String get fromWallet => 'من';

  @override
  String get toWallet => 'إلى';

  @override
  String get sameWalletError => 'اختار محفظتين مختلفين';

  @override
  String get transferSaved => 'تم حفظ التحويل';

  @override
  String transferBetween(String from, String to) {
    return 'من $from إلى $to';
  }

  @override
  String get seeAll => 'عرض الكل';

  @override
  String get searchTransactions => 'البحث في المعاملات';

  @override
  String get searchHint => 'دوّر في الملاحظات والأماكن';

  @override
  String get filters => 'الفلاتر';

  @override
  String get applyFilters => 'تطبيق';

  @override
  String get clearAll => 'مسح الكل';

  @override
  String get clearSearch => 'مسح البحث';

  @override
  String get filterAll => 'الكل';

  @override
  String get anyDate => 'أي تاريخ';

  @override
  String get minAmount => 'من (ج.م.)';

  @override
  String get maxAmount => 'لحد (ج.م.)';

  @override
  String get minAboveMax => 'أقل مبلغ لازم ميزيدش عن أكبر مبلغ';

  @override
  String get noMatchingTransactions => 'مفيش معاملات مطابقة لبحثك.';

  @override
  String resultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نتيجة',
      few: '$count نتايج',
      two: 'نتيجتين',
      one: 'نتيجة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get recurring => 'المعاملات المتكررة';

  @override
  String get addRecurring => 'إضافة معاملة متكررة';

  @override
  String get editRecurring => 'تعديل المعاملة المتكررة';

  @override
  String get noRecurringRules =>
      'لسه مفيش معاملات متكررة. ضيف الإيجار أو المواصلات أو الاشتراكات.';

  @override
  String get repeats => 'بتتكرر';

  @override
  String get freqDaily => 'كل يوم';

  @override
  String get freqWeekly => 'كل أسبوع';

  @override
  String get freqMonthly => 'كل شهر';

  @override
  String get freqYearly => 'كل سنة';

  @override
  String get nextDate => 'المعاد الجاي';

  @override
  String get nextDateHint => 'المعاملة بتتضاف لوحدها في المعاد ده.';

  @override
  String nextOn(String date) {
    return 'الجاية: $date';
  }

  @override
  String get paused => 'موقوفة';

  @override
  String get ruleOverdue => 'متأخرة: راجع رصيد المحفظة';

  @override
  String get deleteRecurringConfirm =>
      'تمسح المعاملة المتكررة دي؟ المعاملات اللي فاتت هتفضل موجودة.';

  @override
  String get ruleNotFound => 'المعاملة المتكررة دي مبقتش موجودة.';

  @override
  String get scanReceipt => 'امسح الفاتورة';

  @override
  String get takePhoto => 'صوّر الفاتورة';

  @override
  String get chooseFromGallery => 'اختار من المعرض';

  @override
  String get receiptConfirmTitle => 'راجع بيانات الفاتورة';

  @override
  String get receiptCheckHint => 'راجع كل خانة قبل ما تستخدمها.';

  @override
  String get receiptNoAmount => 'مقدرناش نلاقي المبلغ. اكتبه من الفاتورة.';

  @override
  String get receiptScanFailed =>
      'مقدرناش نقرا الفاتورة. جرّب صورة أوضح، أو اكتب البيانات بنفسك.';

  @override
  String get useDetails => 'استخدم البيانات دي';

  @override
  String get newGroup => 'مجموعة جديدة';

  @override
  String get groupNameHint => 'مثلاً: شقة ١٢، رحلة دهب';

  @override
  String get groupNameRequired => 'اكتب اسم المجموعة';

  @override
  String nameTooLong(int max) {
    return 'استخدم $max حرفاً أو أقل';
  }

  @override
  String get renameGroup => 'تغيير اسم المجموعة';

  @override
  String get noGroups =>
      'لا توجد مجموعات بعد. أنشئ مجموعة لتقسيم الإيجار أو الطلبات أو الرحلات مع أصدقائك.';

  @override
  String get groupsLoadError =>
      'تعذر تحميل مجموعاتك. المجموعات تحتاج إلى اتصال بالإنترنت.';

  @override
  String get groupNotFound => 'هذه المجموعة لم تعد موجودة.';

  @override
  String youAreOwed(String amount) {
    return 'لك $amount';
  }

  @override
  String youOwe(String amount) {
    return 'عليك $amount';
  }

  @override
  String get settledUp => 'لا ديون';

  @override
  String getsBack(String amount) {
    return 'يسترد $amount';
  }

  @override
  String owes(String amount) {
    return 'عليه $amount';
  }

  @override
  String get you => 'أنت';

  @override
  String get groupExpenses => 'المصروفات';

  @override
  String get groupBalances => 'الأرصدة';

  @override
  String get groupMembers => 'الأعضاء';

  @override
  String get groupCreator => 'المنشئ';

  @override
  String get addExpense => 'إضافة مصروف';

  @override
  String get noGroupExpenses => 'لا توجد مصروفات بعد. أضف أول مصروف مشترك.';

  @override
  String paidByOn(String name, String date) {
    return 'دفع $name · $date';
  }

  @override
  String yourShare(String amount) {
    return 'نصيبك: $amount';
  }

  @override
  String get deleteExpenseTitle => 'حذف هذا المصروف؟';

  @override
  String get deleteExpenseBody => 'سيُعاد حساب الأرصدة بدونه.';

  @override
  String get addMember => 'إضافة عضو';

  @override
  String get memberEmail => 'البريد الإلكتروني لصديقك';

  @override
  String get memberEmailHint => 'يجب أن يكون لديه حساب FinTrack بهذا البريد.';

  @override
  String memberAdded(String name) {
    return 'تمت إضافة $name';
  }

  @override
  String get invalidEmail => 'اكتب بريداً إلكترونياً صحيحاً';

  @override
  String get leaveGroup => 'مغادرة المجموعة';

  @override
  String get leaveGroupTitle => 'مغادرة هذه المجموعة؟';

  @override
  String get leaveGroupBody => 'لن ترى مصروفاتها بعد الآن.';

  @override
  String get leaveGroupUnsettled => 'سوِّ رصيدك قبل المغادرة.';

  @override
  String get deleteGroup => 'حذف المجموعة';

  @override
  String get deleteGroupTitle => 'حذف هذه المجموعة؟';

  @override
  String get deleteGroupBody => 'ستُحذف مصروفاتها ومدفوعاتها لكل الأعضاء.';

  @override
  String get errUserNotFound => 'لا يوجد مستخدم FinTrack بهذا البريد.';

  @override
  String get errAlreadyMember => 'هذا الشخص موجود بالفعل في المجموعة.';

  @override
  String get errNotAllowed => 'منشئ المجموعة فقط يمكنه فعل ذلك.';

  @override
  String get errOffline =>
      'لا يوجد اتصال بالإنترنت. المجموعات تحتاج إلى الإنترنت.';

  @override
  String get errGeneric => 'حدث خطأ ما. حاول مرة أخرى.';

  @override
  String get expenseDescription => 'على ماذا؟ مثلاً: الإيجار';

  @override
  String get expenseDescriptionRequired => 'اكتب وصفاً';

  @override
  String get invalidAmount => 'اكتب مبلغاً أكبر من 0 بحد أقصى رقمين عشريين';

  @override
  String get paidBy => 'دفع بواسطة';

  @override
  String get splitType => 'التقسيم';

  @override
  String get splitEqual => 'بالتساوي';

  @override
  String get splitExact => 'مبالغ';

  @override
  String get splitPercent => 'نسب';

  @override
  String splitEachPays(String amount) {
    return '$amount لكل شخص';
  }

  @override
  String splitLeft(String amount) {
    return 'متبقٍ $amount للتوزيع';
  }

  @override
  String splitOver(String amount) {
    return 'زيادة $amount';
  }

  @override
  String percentLeft(String percent) {
    return 'متبقٍ $percent% للتوزيع';
  }

  @override
  String percentOver(String percent) {
    return 'زيادة $percent%';
  }

  @override
  String get splitAllAssigned => 'تم توزيع المبلغ بالكامل';

  @override
  String get errNoParticipants => 'اختر شخصاً واحداً على الأقل للتقسيم.';

  @override
  String get errExactMismatch => 'يجب أن يساوي مجموع المبالغ الإجمالي.';

  @override
  String get errPercentMismatch => 'يجب أن يكون مجموع النسب 100%.';

  @override
  String get settleUp => 'تسوية الديون';

  @override
  String simplifiedHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دفعة تسوي كل شيء',
      few: '$count دفعات تسوي كل شيء',
      two: 'دفعتان تسويان كل شيء',
      one: 'دفعة واحدة تسوي كل شيء',
    );
    return '$_temp0';
  }

  @override
  String get allSettled => 'الجميع متساوون 🎉';

  @override
  String youPay(String name) {
    return 'تدفع لـ $name';
  }

  @override
  String paysYou(String name) {
    return '$name يدفع لك';
  }

  @override
  String youPaid(String name) {
    return 'دفعت لـ $name';
  }

  @override
  String paidYou(String name) {
    return '$name دفع لك';
  }

  @override
  String youPaidOn(String date) {
    return 'دفعت · $date';
  }

  @override
  String youGetBack(String amount) {
    return 'تسترد $amount';
  }

  @override
  String youOweShort(String amount) {
    return 'عليك $amount';
  }

  @override
  String get deletePaymentTitle => 'حذف هذه الدفعة؟';

  @override
  String get deletePaymentBody => 'سيعود الدين كما كان قبلها.';

  @override
  String get deleteGroupUnsettledBody =>
      'ما زال على بعض الأعضاء ديون. ستُحذف المجموعة ومصروفاتها وديونها لكل الأعضاء.';

  @override
  String get expenseAdded => 'تمت إضافة المصروف';

  @override
  String get expenseLabel => 'الوصف';

  @override
  String get currencyShort => 'ج.م.';

  @override
  String get groupAddFriendsFirst => 'أضف أصدقاءك أولاً، ثم شاركهم المصروفات.';

  @override
  String get groupsWalletNote =>
      'هذا يحدّث المجموعة فقط وليس محفظتك. إذا دفعت، سجّل المبلغ في محفظتك أيضاً.';

  @override
  String get signOutPendingTitle => 'تغييرات لم تُرفع بعد';

  @override
  String signOutPendingBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تغيير موجود',
      many: '$count تغييراً موجوداً',
      few: '$count تغييرات موجودة',
      two: 'تغييران موجودان',
      one: 'تغيير واحد موجود',
    );
    return '$_temp0 على هذا الهاتف فقط، وسيضيع ذلك إذا سجلت الخروج الآن. اتصل بالإنترنت وحاول مرة أخرى.';
  }

  @override
  String get staySignedIn => 'البقاء';

  @override
  String get signOutAnyway => 'الخروج على أي حال';

  @override
  String defaultCategoryName(String slug, String name) {
    String _temp0 = intl.Intl.selectLogic(slug, {
      'cat_food_drinks': 'طعام ومشروبات',
      'cat_groceries': 'بقالة',
      'cat_transport': 'مواصلات',
      'cat_rent_housing': 'إيجار وسكن',
      'cat_mobile_internet': 'موبايل وإنترنت',
      'cat_education': 'تعليم',
      'cat_entertainment': 'ترفيه',
      'cat_shopping': 'تسوق',
      'cat_health': 'صحة',
      'cat_subscriptions': 'اشتراكات',
      'cat_other': 'أخرى',
      'cat_allowance': 'المصروف الشهري',
      'cat_freelance': 'عمل حر',
      'cat_tutoring': 'دروس خصوصية',
      'cat_gift': 'هدية',
      'cat_other_income': 'دخل آخر',
      'other': '$name',
    });
    return '$_temp0';
  }

  @override
  String categoryIconName(String icon) {
    String _temp0 = intl.Intl.selectLogic(icon, {
      'restaurant': 'مطعم',
      'local_grocery_store': 'عربة تسوق',
      'directions_bus': 'أتوبيس',
      'home': 'منزل',
      'phone_android': 'موبايل',
      'school': 'تعليم',
      'movie': 'أفلام',
      'shopping_bag': 'حقيبة تسوق',
      'local_hospital': 'صحة',
      'subscriptions': 'اشتراكات',
      'more_horiz': 'أخرى',
      'account_balance_wallet': 'محفظة',
      'laptop': 'لابتوب',
      'menu_book': 'كتاب',
      'card_giftcard': 'هدية',
      'attach_money': 'نقود',
      'local_cafe': 'قهوة',
      'fastfood': 'وجبات سريعة',
      'local_taxi': 'تاكسي',
      'local_gas_station': 'بنزين',
      'flight': 'سفر',
      'sports_esports': 'ألعاب',
      'fitness_center': 'رياضة',
      'checkroom': 'ملابس',
      'spa': 'عناية شخصية',
      'pets': 'حيوانات أليفة',
      'celebration': 'احتفال',
      'volunteer_activism': 'تبرعات',
      'work': 'عمل',
      'savings': 'ادخار',
      'music_note': 'موسيقى',
      'build': 'صيانة',
      'local_laundry_service': 'غسيل',
      'print': 'طباعة',
      'other': 'أيقونة',
    });
    return '$_temp0';
  }

  @override
  String paysTo(String from, String to) {
    return '$from يدفع لـ $to';
  }

  @override
  String get markPaid => 'تم الدفع';

  @override
  String get settleUpTitle => 'تسجيل دفعة';

  @override
  String get settleHint => 'قلل المبلغ إذا كانت الدفعة جزئية.';

  @override
  String get settleConfirm => 'حفظ الدفعة';

  @override
  String settleTooMuch(String amount) {
    return 'لا يمكن أن يزيد عن $amount';
  }

  @override
  String get paymentRecorded => 'تم حفظ الدفعة';

  @override
  String get takeFromWallet => 'الخصم من محفظتي';

  @override
  String get settleAddToWallet => 'إضافة إلى محفظتي';

  @override
  String get settleWalletPay => 'يُخصم المبلغ من المحفظة التي تختارها.';

  @override
  String get settleWalletReceive => 'يُضاف المبلغ إلى المحفظة التي تختارها.';

  @override
  String get walletUpdated => 'تم تحديث محفظتك';

  @override
  String get walletNotRestored =>
      'تم الحذف من المجموعة، لكنها ما زالت في محفظتك. احذفها من الرئيسية.';

  @override
  String waitingForPayer(String name) {
    return 'يسجّلها $name عند الدفع';
  }

  @override
  String get walletNotUpdated =>
      'تم الحفظ في المجموعة، لكن محفظتك لم تتغير. أضفها من الرئيسية.';

  @override
  String get paymentsHistory => 'المدفوعات';

  @override
  String paidBack(String from, String to) {
    return '$from دفع لـ $to';
  }

  @override
  String get account => 'الحساب';

  @override
  String get preferences => 'التفضيلات';

  @override
  String get editProfile => 'تعديل الملف الشخصي';

  @override
  String get profileSaved => 'تم حفظ الملف الشخصي';

  @override
  String get fieldRequired => 'هذا الحقل مطلوب';

  @override
  String allowanceOnDay(int day) {
    return 'المصروف الشهري · يصل يوم $day';
  }

  @override
  String get settings => 'الإعدادات';

  @override
  String get settingsSubtitle => 'المظهر واللغة';

  @override
  String get theme => 'المظهر';

  @override
  String get themeSystem => 'مثل الهاتف';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get language => 'اللغة';

  @override
  String get languageSystem => 'لغة الهاتف';

  @override
  String get signOutTitle => 'تسجيل الخروج؟';

  @override
  String get signOutBody => 'سيتم حفظ بياناتك على السحابة أولاً.';

  @override
  String get categoriesManager => 'الفئات';

  @override
  String get myCategories => 'فئاتك';

  @override
  String get defaultCategories => 'الفئات الافتراضية';

  @override
  String get noCustomCategories => 'لا توجد فئات خاصة بك بعد. اضغط إضافة فئة.';

  @override
  String get addCategory => 'إضافة فئة';

  @override
  String get editCategory => 'تعديل الفئة';

  @override
  String get categoryName => 'اسم الفئة';

  @override
  String get categoryNameRequired => 'اكتب اسماً';

  @override
  String get categoryNameTaken => 'لديك فئة بهذا الاسم بالفعل.';

  @override
  String get categoryIcon => 'الأيقونة';

  @override
  String get defaultCategoryLocked => 'لا يمكن تغيير الفئات الافتراضية';

  @override
  String get deleteCategoryTitle => 'حذف هذه الفئة؟';

  @override
  String get deleteCategoryBody => 'ستبقى المعاملات وتظهر كفئة محذوفة.';

  @override
  String get reportNetIncome => 'صافي الدخل';

  @override
  String get reportTotalIncome => 'إجمالي الدخل';

  @override
  String get reportTotalExpenses => 'إجمالي المصروفات';

  @override
  String get reportSavingsRate => 'معدل الادخار';

  @override
  String get reportSpendingBreakdown => 'توزيع المصروفات';

  @override
  String get reportMonthlyStatistics => 'الإحصائيات الشهرية';

  @override
  String get reportTransactionCount => 'المعاملات';

  @override
  String get reportAverageExpense => 'متوسط المصروفات';

  @override
  String get reportTopCategory => 'الفئة الأعلى إنفاقًا';

  @override
  String get reportUncategorized => 'غير مصنف';

  @override
  String get reportUnknownCategory => 'فئة غير معروفة';

  @override
  String get reportNoTransactions => 'لا توجد معاملات هذا الشهر';

  @override
  String get reportNoExpenses => 'لا توجد مصروفات هذا الشهر';

  @override
  String get reportLoadError => 'تعذر تحميل التقارير';

  @override
  String get reportNotAvailable => 'غير متاح';

  @override
  String get reportCharts => 'الرسوم البيانية المالية';

  @override
  String get reportCategoryChart => 'المصروفات حسب الفئة';

  @override
  String get reportDailySpending => 'الإنفاق اليومي';

  @override
  String get reportMonthlyComparison => 'المقارنة الشهرية';

  @override
  String get reportIncomeVsExpenses => 'الدخل مقابل المصروفات';

  @override
  String get reportNoChartData => 'لا توجد بيانات للعرض';

  @override
  String get reportChartDay => 'اليوم';

  @override
  String get reportLastSixMonths => 'آخر ٦ أشهر';

  @override
  String get reportForecastTitle => 'توقع الإنفاق';

  @override
  String get reportForecastThisMonth => 'هذا الشهر';

  @override
  String get reportForecastEstimated => 'الإنفاق المتوقع بنهاية الشهر';

  @override
  String reportForecastSpentSoFar(String amount) {
    return 'المُنفق حتى الآن: $amount';
  }

  @override
  String reportForecastDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم متبقٍ',
      many: '$count يومًا متبقيًا',
      few: '$count أيام متبقية',
      two: 'يومان متبقيان',
      one: 'يوم واحد متبقٍ',
      zero: 'آخر يوم في الشهر',
    );
    return '$_temp0';
  }

  @override
  String reportForecastBasis(String amount, int days) {
    return 'بناءً على متوسط $amount يوميًا خلال آخر $days يوم';
  }

  @override
  String reportForecastOverBudget(String amount) {
    return '$amount فوق الميزانية';
  }

  @override
  String reportForecastUnderBudget(String amount) {
    return '$amount أقل من الميزانية';
  }

  @override
  String get reportForecastOnBudget => 'مطابق للميزانية تمامًا';

  @override
  String reportForecastNotEnoughDays(int count) {
    return 'لا توجد بيانات كافية بعد. يحتاج التوقع إلى سجل $count أيام على الأقل.';
  }

  @override
  String reportForecastNextMonth(String month) {
    return 'الشهر القادم: $month';
  }

  @override
  String reportForecastNextMonthBasis(String months) {
    return 'متوسط $months';
  }

  @override
  String reportForecastNotEnoughMonths(int count) {
    return 'لا توجد بيانات كافية بعد. يحتاج توقع الشهر القادم إلى سجل $count أشهر كاملة على الأقل.';
  }

  @override
  String get reportForecastDisclaimer =>
      'تقديرات مبنية على إنفاقك السابق، وليست مضمونة.';

  @override
  String get reportForecastExpectedDaily => 'المتوقع';

  @override
  String get reportAnomalyTitle => 'أيام إنفاق غير معتاد';

  @override
  String get reportAnomalyNone => 'لا توجد أيام إنفاق غير معتاد هذا الشهر.';

  @override
  String reportAnomalyNotEnoughData(int count) {
    return 'لا توجد بيانات كافية بعد. يتم فحص الأيام بعد توفر سجل $count يومًا.';
  }

  @override
  String reportAnomalyTimesUsual(String times, String usual) {
    return 'حوالي $times× من معدلك اليومي المعتاد $usual';
  }

  @override
  String reportAnomalyAboveUsual(String usual) {
    return 'أكثر من معدلك اليومي المعتاد $usual';
  }

  @override
  String reportAnomalyLimit(String limit) {
    return 'نطاقك المعتاد يصل إلى $limit يوميًا';
  }

  @override
  String get reportAnomalyExplanation =>
      'يُعتبر اليوم غير معتاد عندما يزيد إنفاقه بأكثر من انحرافين معياريين عن متوسط الثلاثين يومًا السابقة. غير المعتاد لا يعني أنه خطأ.';

  @override
  String get reportAnomalyLegend => 'يوم غير معتاد';

  @override
  String get reportExportMenu => 'تصدير التقرير';

  @override
  String get reportExportPdf => 'تصدير PDF';

  @override
  String get reportExportCsv => 'تصدير CSV';

  @override
  String get reportExportEmpty => 'لا توجد معاملات لتصديرها هذا الشهر.';

  @override
  String get reportExportFailed => 'تعذّر إنشاء الملف. حاول مرة أخرى.';

  @override
  String get reportPdfTitle => 'التقرير الشهري';

  @override
  String reportPdfGenerated(String date) {
    return 'تاريخ الإنشاء $date';
  }

  @override
  String get reportPdfSummary => 'الملخص';

  @override
  String get reportPdfAmount => 'المبلغ';

  @override
  String get reportPdfShare => 'النسبة';

  @override
  String get reportPdfCount => 'العدد';

  @override
  String get reportPdfTransactions => 'المعاملات';

  @override
  String get reportPdfType => 'النوع';

  @override
  String get reportPdfUnknownWallet => 'محفظة غير معروفة';

  @override
  String reportPdfPage(int current, int total) {
    return 'صفحة $current من $total';
  }

  @override
  String get receiptAttached => 'صورة الفاتورة مرفقة';

  @override
  String get removeReceiptPhoto => 'شيل الصورة';

  @override
  String get receiptSaved => 'صورة الفاتورة محفوظة';

  @override
  String get receiptNotSaved => 'المعاملة اتحفظت، بس صورة الفاتورة متحفظتش.';

  @override
  String notifBillTomorrowTitle(String name) {
    return '$name ميعادها بكرة';
  }

  @override
  String notifBillTodayTitle(String name) {
    return '$name ميعادها النهارده';
  }

  @override
  String notifBillBody(String amount) {
    return 'جهّز $amount في محفظتك.';
  }

  @override
  String get notifBillFallbackName => 'فاتورة';

  @override
  String get adjustBalance => 'تعديل الرصيد';

  @override
  String get adjustBalanceHint =>
      'اكتب الفلوس اللي في المحفظة دي فعلاً دلوقتي. هنسجّل الفرق كتصحيح.';

  @override
  String get realBalance => 'الرصيد الفعلي (جنيه)';

  @override
  String get balanceCorrection => 'تصحيح الرصيد';

  @override
  String get balanceAdjusted => 'الرصيد اتعدّل';

  @override
  String allowanceLine(String amount, int days) {
    return 'المصروف الشهري $amount · بعد $days يوم';
  }

  @override
  String get viewReceipt => 'صورة الإيصال';

  @override
  String get receiptViewFailed => 'معرفناش نحمّل صورة الإيصال';

  @override
  String get syncFailed => 'المزامنة منفعتش. التغييرات محفوظة على الموبايل.';

  @override
  String get convertCurrency => 'حوّل من عملة تانية';

  @override
  String get currency => 'العملة';

  @override
  String get foreignAmount => 'المبلغ بالعملة دي';

  @override
  String get convert => 'حوّل';

  @override
  String get useAmount => 'استخدم المبلغ ده';

  @override
  String get rateNoConnection =>
      'مفيش اتصال. اتأكد من النت، أو اكتب المبلغ بالجنيه.';

  @override
  String get rateBadAnswer => 'خدمة أسعار العملات مردتش صح. جرّب تاني بعدين.';

  @override
  String rateUpdated(String date) {
    return 'سعر يوم $date';
  }

  @override
  String get errAmountEmpty => 'اكتب المبلغ';

  @override
  String get errAmountFormat => 'اكتب رقم بحد أقصى خانتين عشريتين';

  @override
  String get errAmountZero => 'المبلغ لازم يكون أكبر من صفر';

  @override
  String get errPhoneEmpty => 'اكتب رقم موبايلك';

  @override
  String get errPhoneInvalid => 'اكتب رقم موبايل مصري صحيح';

  @override
  String errRequired(String field) {
    return '$field مطلوب';
  }

  @override
  String get errEmailEmpty => 'اكتب بريدك الإلكتروني';

  @override
  String get errPasswordShort => 'كلمة السر لازم تكون 8 حروف على الأقل';

  @override
  String get errDateEmpty => 'اختار التاريخ';

  @override
  String get errDateFuture => 'التاريخ مينفعش يكون في المستقبل';
}
