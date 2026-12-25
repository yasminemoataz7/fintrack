import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/error_snackbar.dart';
import '../../../core/widgets/illustration.dart';
import '../../../l10n/app_localizations.dart';
import '../data/auth_service.dart';
import '../logic/auth_providers.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {//_ashan tbaa priv to this file only
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(); //da object by hold al value al hdkhlha
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;//b3ml sigin wla no

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {  //function de btt3ml ama bdos create account
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true); //lw fe ay haga ghlt baad ama dost create account

    try {
      final phone = _phone.text.trim(); //trim ashan ashel start and end spaces
      final result = await ref.read(authServiceProvider).signUpWithEmail(
            email: _email.text.trim(),
            password: _password.text,
            fullName: _name.text.trim(),
            phone: phone.isEmpty ? null : Validators.toEgyptE164(phone), //make all phones the same format
          );

      if (result == SignUpResult.confirmEmail && mounted) { //mounted bshof screen mfto7a wla la
        await _showCheckEmail(_email.text.trim()); //bbt3t
      }
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {//akher haga btrun
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showCheckEmail(String email) async { //function de bbtt3ml ama bytl3 chck your email fel confirm email
    final t = AppLocalizations.of(context); //ashan ashof anhe lang to use in the buttons
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.mark_email_unread_outlined, color: AppColors.mint, size: 40),
        title: Text(t.checkEmailTitle),
        content: Text(t.checkEmailBody(email), textAlign: TextAlign.center),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),//ama bdos ala go to login b2fl al alertdialog
            child: Text(t.goToLogin),
          ),
        ],
      ),
    );
    if (mounted) context.go(Routes.login);//ama await tkhls wel dialog y2fl return to login
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    const gap = SizedBox(height: 12);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Form(
            key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,//make everychild as wide as column
                children: [
                  const Illustration(
                    icons: [
                      Icons.rocket_launch_outlined,
                      Icons.attach_money,
                      Icons.savings_outlined,
                    ],
                    height: 120,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    t.createAccount,
                    textAlign: TextAlign.center,
                    style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    t.signUpSubtitle,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(color: AppColors.grey, fontSize: 13),
                  ),
                  const SizedBox(height: 24),
                  AppTextField(
                    controller: _name,
                    hint: t.fullName,
                    icon: Icons.person_outline,//hena baa bn2y al icon al hyabn
                    textCapitalization: TextCapitalization.words,
                    validator: (v) => Validators.required(v, field: t.fullName),//v da al input
                  ),
                  gap,
                  AppTextField(
                    controller: _email,
                    hint: t.email,
                    icon: Icons.mail_outline,
                    keyboardType: TextInputType.emailAddress,
                    validator: Validators.email,
                  ),
                  gap,
                  AppTextField(
                    controller: _phone,
                    hint: t.phoneNumber,
                    prefix: const _EgyptPrefix(),
                    keyboardType: TextInputType.phone,
                    validator: Validators.egyptianPhone,
                  ),
                  gap,
                  AppTextField(
                    controller: _password,
                    hint: t.createStrongPassword,
                    icon: Icons.lock_outline,
                    isPassword: true,
                    validator: Validators.password,
                  ),
                  gap,
                  AppTextField(
                    controller: _confirm,
                    hint: t.confirmPassword,
                    icon: Icons.lock_outline,
                    isPassword: true,
                    textInputAction: TextInputAction.done,//when finished by2ol done
                    validator: (v) => v != _password.text ? t.passwordsDontMatch : null,
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(label: t.createAccount, busy: _busy, onPressed: _submit),
                  gap,
                  SecondaryButton(//bta3t already have an account
                    icon: Icons.person_outline,
                    label: t.haveAccount,
                    onPressed: () => context.go(Routes.login),
                  ),
                ],
              ),
            ),
          ),

      ),
    );
  }
}

/// 🇪🇬 +20 | inside the phone field.
class _EgyptPrefix extends StatelessWidget {
  const _EgyptPrefix();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🇪🇬', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 6),
          Text(
            '+20',
            textDirection: TextDirection.ltr,//left to right
            style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface),
          ),
          const SizedBox(width: 10),
          Container(
            width: 1,
            height: 22,
            color: theme.dividerTheme.color ?? AppColors.border,
          ),
        ],
      ),
    );
  }
}
