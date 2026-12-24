import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/config/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/error_snackbar.dart';
import '../../../core/widgets/illustration.dart';
import '../../../l10n/app_localizations.dart';
import '../../wallets/data/wallet_models.dart';
import '../data/auth_models.dart';
import '../logic/allowance_dates.dart';
import '../logic/auth_providers.dart';

const _universities = <String, String>{// de map bta3t gm3at al ntban fel awel
  'Cairo University': 'Cairo University',
  'Ain Shams': 'Ain Shams University',
  'AUC': 'The American University in Cairo',
  'GUC': 'German University in Cairo',
  'MIU': 'Misr International University',
  'BUE': 'The British University in Egypt',
  'Alexandria University': 'Alexandria University',
  'Helwan': 'Helwan University',
};

const _quickAmounts = [1500, 2000, 3000, 5000]; //we de arkam al values


class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _totalSteps = 4;//ashan a2ol t7t step 1 2 keda

  final _pages = PageController();//controller that shows 1 step at a time
  final _university = TextEditingController(); //text editing controller by hold al text al fel textfield
  final _allowance = TextEditingController();
  final _walletName = TextEditingController();
  final _balance = TextEditingController();

  int _step = 0;
  int? _day;
  WalletType _walletType = WalletType.cash;
  bool _busy = false;
  bool _walletNameReady = false;

  @override //ashan lw awel mra aft7 tbaa refreshed
  void initState() {//run once at initial creation
    super.initState();
    for (final c in [_university, _allowance, _balance]) {
      c.addListener(_refresh);//everytime the field changes h run refreshh
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The default wallet name needs the translations, which aren't ready in
    // initState. Set it once, before listening, so no setState runs here.
    if (!_walletNameReady) { //ht run awel mra htbaa b false ashan hybaa not ready fa hyhot default
      // b3deha hyhot asm al user awzo
      _walletName.text = _defaultWalletName(_walletType);
      _walletName.addListener(_refresh);
      _walletNameReady = true;
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    _university.dispose();
    _allowance.dispose();
    _walletName.dispose();
    _balance.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  String _defaultWalletName(WalletType type) {//de al default asamy lw user m3ndosh wa7ed
    final t = AppLocalizations.of(context);
    return switch (type) {
      WalletType.cash => t.walletCash,
      WalletType.bank => t.walletBank,
      WalletType.mobile => 'Vodafone Cash',
    };
  }

  /// Change the wallet type; also update the name unless the user typed one.
  void _selectWalletType(WalletType type) {//hena lw user hyktb asm wallet tane we yhot balance
    final current = _walletName.text.trim();
    if (current.isEmpty || current == _defaultWalletName(_walletType)) {
      _walletName.text = _defaultWalletName(type);
    }
    setState(() => _walletType = type);
  }

  bool get _canContinue => switch (_step) {
        0 => _university.text.trim().isNotEmpty,
        1 => Validators.amount(_allowance.text) == null,//lw b null ybaa hwa kateb haga lw b error ybaa ghlt
        2 => _day != null,
        _ => _walletName.text.trim().isNotEmpty &&
            Validators.nonNegativeAmount(_balance.text) == null,
      };

  void _goTo(int step) {
    FocusScope.of(context).unfocus();//bt2fl keyboard ashan mtfdlsh mftoha lel next step
    setState(() => _step = step);//b reset the new step number
    _pages.animateToPage(//hroh baa lel steps page with animator
      step,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,//start fast and end slow make it smooth
    );
  }

  void _back() {
    // On the first step, "back" signs out and returns to the Welcome screen.
    if (_step == 0) {
      ref.read(authServiceProvider).signOut();
      return;
    }
    _goTo(_step - 1);//lw msh 0 hrg3 whda bs
  }

  Future<void> _next() async {
    if (_step < _totalSteps - 1) {//msh last step fa aady dosy next
      _goTo(_step + 1);
      return;
    }
    setState(() => _busy = true);//hena baa ama akhls yaany step==3
    try {
      await ref.read(profileRepositoryProvider).completeOnboarding(
            OnboardingAnswers(  //hena baa hahot kol egbat fel onboarding
              university: _university.text.trim(),
              monthlyAllowance: double.parse(_allowance.text.trim()),
              allowanceDay: _day!,
              walletName: _walletName.text.trim(),
              walletType: _walletType,
              walletBalance: double.tryParse(_balance.text.trim()) ?? 0,
            ),
          );
      ref.invalidate(myProfileProvider); // the router then goes to Home
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: _Header(step: _step, total: _totalSteps, onBack: _back),
            ),
            Expanded(
              child: PageView(
                controller: _pages,//baamel baa function goto al fo2
                physics: const NeverScrollableScrollPhysics(),//not allowing swippping just click buttons
                children: [
                  _universityStep(t),
                  _allowanceStep(t),
                  _dayStep(t),
                  _walletStep(t),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: PrimaryButton(
                label: _step == _totalSteps - 1 ? t.finishSetup : t.continueLabel,//akher whda wla lesa
                busy: _busy,
                onPressed: _canContinue ? _next : null,//function al fo2 bashof n2sly eh
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- steps

  Widget _universityStep(AppLocalizations t) {
    final selected = _university.text.trim();
    return _StepPage(
      children: [
        const Illustration(
          asset: 'assets/illustrations/onboarding_university.png',
          icons: [Icons.school_outlined, Icons.menu_book_outlined, Icons.edit_outlined],
          height: 110,
        ),
        const SizedBox(height: 16),
        _Title(title: t.onbUniTitle, subtitle: t.onbUniSubtitle),
        const SizedBox(height: 24),
        AppTextField(
          controller: _university,
          hint: t.universityName,
          icon: Icons.school_outlined,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: 16),
        Text(t.popular, style: const TextStyle(fontSize: 12, color: AppColors.grey)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 8,
          children: [
            for (final u in _universities.entries)
              _Chip(
                label: u.key,
                selected: selected == u.value,
                onTap: () => _university.text = u.value,
              ),
          ],
        ),
      ],
    );
  }

  Widget _allowanceStep(AppLocalizations t) {
    final ink = Theme.of(context).colorScheme.onSurface;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final current = double.tryParse(_allowance.text.trim());
    const bigText = TextStyle(fontSize: 40, fontWeight: FontWeight.w700);

    return _StepPage(
      children: [
        const Illustration(
          asset: 'assets/illustrations/onboarding_allowance.png',
          icons: [Icons.payments_outlined, Icons.attach_money, Icons.calendar_month_outlined],
          height: 110,
        ),
        const SizedBox(height: 16),
        _Title(title: t.onbAllowanceTitle, subtitle: t.onbAllowanceSubtitle),
        const SizedBox(height: 28),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: TextField(
            controller: _allowance,
            textAlign: TextAlign.center,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
            style: bigText.copyWith(color: ink),
            decoration: InputDecoration(
              hintText: '0',
              hintStyle: bigText.copyWith(color: AppColors.border),
              suffixText: kCurrencyCode,
              suffixStyle: const TextStyle(fontSize: 16, color: AppColors.grey),
              filled: false,
              contentPadding: const EdgeInsets.symmetric(vertical: 4),
              border: UnderlineInputBorder(borderSide: BorderSide(color: ink, width: 1.5)),
              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: ink, width: 1.5)),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.mint, width: 2),
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 8,
          children: [
            for (final a in _quickAmounts)
              _Chip(
                label: NumberFormat.decimalPattern(locale).format(a),
                selected: current == a.toDouble(),
                onTap: () => _allowance.text = '$a',
              ),
          ],
        ),
        const SizedBox(height: 14),
        _Tip(text: t.onbAllowanceTip),
      ],
    );
  }

  Widget _dayStep(AppLocalizations t) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final today = DateTime.now();
    final day = _day;
    final next = day == null ? null : nextAllowanceDate(today, day);

    return _StepPage(
      children: [
        const Illustration(
          asset: 'assets/illustrations/onboarding_day.png',
          icons: [Icons.event_available_outlined, Icons.payments_outlined, Icons.notifications_none],
          height: 100,
        ),
        const SizedBox(height: 14),
        _Title(title: t.onbDayTitle, subtitle: t.onbDaySubtitle),
        const SizedBox(height: 22),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
          children: [
            for (var d = 1; d <= 31; d++)
              _DayCircle(
                day: d,
                selected: _day == d,
                onTap: () => setState(() => _day = d),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (next != null)
          _Tip(
            text: t.nextAllowanceInfo(
              DateFormat('d MMMM', locale).format(next),
              daysUntil(today, next),
            ),
          ),
      ],
    );
  }

  Widget _walletStep(AppLocalizations t) {
    return _StepPage(
      children: [
        _Title(title: t.onbWalletTitle, subtitle: t.onbWalletSubtitle),
        const SizedBox(height: 20),
        _WalletOption(
          icon: Icons.payments_outlined,
          title: t.walletCash,
          subtitle: t.walletCashDesc,
          selected: _walletType == WalletType.cash,
          onTap: () => _selectWalletType(WalletType.cash),
        ),
        const SizedBox(height: 10),
        _WalletOption(
          icon: Icons.credit_card,
          title: t.walletBank,
          subtitle: t.walletBankDesc,
          selected: _walletType == WalletType.bank,
          onTap: () => _selectWalletType(WalletType.bank),
        ),
        const SizedBox(height: 10),
        _WalletOption(
          icon: Icons.phone_android,
          title: t.walletMobile,
          subtitle: t.walletMobileDesc,
          selected: _walletType == WalletType.mobile,
          onTap: () => _selectWalletType(WalletType.mobile),
        ),
        const SizedBox(height: 20),
        AppTextField(
          controller: _walletName,
          hint: t.walletName,
          icon: Icons.account_balance_wallet_outlined,
        ),
        const SizedBox(height: 12),
        AppTextField(
          controller: _balance,
          hint: t.currentBalance,
          prefix: const _EgpPrefix(),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.done,
        ),
      ],
    );
  }
}

// ------------------------------------------------------------- widgets

class _Header extends StatelessWidget {
  const _Header({required this.step, required this.total, required this.onBack});

  final int step;
  final int total;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final border = theme.dividerTheme.color ?? AppColors.border;
    return Column(
      children: [
        Row(
          children: [
            Material(
              color: Colors.transparent,
              shape: CircleBorder(side: BorderSide(color: border)),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onBack,
                child: SizedBox.square(
                  dimension: 36,
                  child: Icon(Icons.arrow_back, size: 18, color: theme.colorScheme.onSurface),
                ),
              ),
            ),
            const Spacer(),
            Text(
              t.stepOf(step + 1, total),
              style: const TextStyle(fontSize: 12, color: AppColors.grey),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (var i = 0; i < total; i++)
              Expanded(
                child: Padding(
                  padding: EdgeInsetsDirectional.only(end: i == total - 1 ? 0 : 6),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= step ? AppColors.mint : border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _StepPage extends StatelessWidget {
  const _StepPage({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      );
}

class _Title extends StatelessWidget {
  const _Title({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: text.bodyMedium?.copyWith(color: AppColors.grey, fontSize: 13),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final border = theme.dividerTheme.color ?? AppColors.border;
    return Material(
      color: selected
          ? (isDark ? AppColors.mint.withValues(alpha: 0.15) : AppColors.mintSoft)
          : Colors.transparent,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? AppColors.mint : border, width: selected ? 1.5 : 1),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: selected ? AppColors.mint : theme.colorScheme.onSurface,
              fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.mint.withValues(alpha: 0.15) : AppColors.mintSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.lightbulb_outline, color: AppColors.mint, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayCircle extends StatelessWidget {
  const _DayCircle({required this.day, required this.selected, required this.onTap});

  final int day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: selected ? AppColors.mint : Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(
            dimension: 38,
            child: Center(
              child: Text(
                '$day',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? Colors.white : Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WalletOption extends StatelessWidget {
  const _WalletOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final border = theme.dividerTheme.color ?? AppColors.border;
    final soft = isDark ? AppColors.mint.withValues(alpha: 0.15) : AppColors.mintSoft;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: selected ? AppColors.mint : border, width: selected ? 1.5 : 1),
    );

    return Material(
      color: Colors.transparent,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: AppColors.mint, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.grey)),
                  ],
                ),
              ),
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? AppColors.mint : null,
                  border: selected ? null : Border.all(color: border, width: 1.5),
                ),
                child: selected ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EgpPrefix extends StatelessWidget {
  const _EgpPrefix();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsetsDirectional.only(start: 14, end: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(kCurrencyCode, style: TextStyle(fontSize: 13, color: AppColors.grey)),
          ],
        ),
      );
}
