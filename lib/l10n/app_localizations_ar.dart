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
  String get pickCategory => 'اختار فئة';

  @override
  String get chooseWallet => 'اختار محفظة';

  @override
  String get noteHint => 'ملاحظة، مثلاً أوبر للجامعة';

  @override
  String get merchantOptional => 'المكان (اختياري)';

  @override
  String get dateLabel => 'التاريخ';

  @override
  String get save => 'حفظ';

  @override
  String get delete => 'حذف';

  @override
  String get cancel => 'إلغاء';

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
}
