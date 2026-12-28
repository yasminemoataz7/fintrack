import '../../wallets/data/wallet_models.dart';
//this whole file to convert from db to dart object wel 3ks fel auth
//byakhod mn supabasse and convert it inot real dart obj


//AppUser: who's signed in.
// OnboardingAnswers: what they answered in the wizard.
// Profile: their full profile from the database.

/// The signed-in user, independent of Supabase types.
class AppUser {
  const AppUser({required this.id, required this.email, this.fullName});

  final String id;
  final String email;
  final String? fullName;
}

/// Mirrors the `profiles` table.
class Profile {//asameha fel dart msh supabaase ashan ana bhwlo le dart obj
  const Profile({
    required this.id,  //bs b intialize
    this.fullName,
    this.university,
    this.phone,
    this.monthlyAllowance,
    this.allowanceDay,
    this.currency = 'EGP',
    this.onboardingDone = false,
  });
 //hena baa b assign
  final String id;
  final String? fullName;
  final String? university;

  /// Set at sign-up (e.g. +201012345678). Not sent back by toJson.
  final String? phone;
  final double? monthlyAllowance;

  /// Day of the month the allowance arrives (1–31).
  final int? allowanceDay;
  final String currency;
  final bool onboardingDone;


  //read row from profile table and turn it into profile
  //aslun factory de btrun login we btrg3 obj
  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        id: j['id'] as String,   //j asm map tmam we baaden bahot column name we gnbo type
        fullName: j['full_name'] as String?,
        university: j['university'] as String?,
        phone: j['phone'] as String?,
        monthlyAllowance: (j['monthly_allowance'] as num?)?.toDouble(),
        allowanceDay: j['allowance_day'] as int?,
        currency: (j['currency'] as String?) ?? 'EGP',
        onboardingDone: (j['onboarding_done'] as bool?) ?? false,
      );


  //turn the profile into a map to put in supabase
  Map<String, dynamic> toJson() => {
        'id': id,
        'full_name': fullName,
        'university': university,
        'monthly_allowance': monthlyAllowance,
        'allowance_day': allowanceDay,
        'currency': currency,
        'onboarding_done': onboardingDone,
      };

  //mofeda in editing profile to change on thing while other factors are saved
  Profile copyWith({
    String? fullName, //de al hagat al ana momken akon awza aghyrha
    String? university,
    double? monthlyAllowance,
    int? allowanceDay,
    bool? onboardingDone,
  }) =>
      Profile(
        id: id,
        fullName: fullName ?? this.fullName,
        university: university ?? this.university,
        phone: phone,
        monthlyAllowance: monthlyAllowance ?? this.monthlyAllowance,
        allowanceDay: allowanceDay ?? this.allowanceDay,
        currency: currency,
        onboardingDone: onboardingDone ?? this.onboardingDone,
      );
}

/// Everything the onboarding wizard collects.
///
/// ashan ama agy a pass answers aroh mslan ayla final answers= OnboardingAnswers{} we aroh b3ta answers 3ltol
class OnboardingAnswers {
  const OnboardingAnswers({
    required this.university,
    required this.monthlyAllowance,
    required this.allowanceDay,
    required this.walletName,
    required this.walletType,
    required this.walletBalance,
  });

  final String university;
  final double monthlyAllowance;
  final int allowanceDay;
  final String walletName;
  final WalletType walletType;
  final double walletBalance;
}
