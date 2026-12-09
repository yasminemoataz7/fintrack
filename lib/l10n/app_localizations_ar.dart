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
  String get budgetTransactions => 'المعاملات';

  @override
  String get budgetNoTransactions => 'مفيش مصاريف في الميزانية دي لسه.';

  @override
  String get budgetNotFound => 'الميزانية دي مبقتش موجودة.';

  @override
  String get backToBudgets => 'ارجع للميزانيات';
}
