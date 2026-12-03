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

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final phone = _phone.text.trim();
      final result = await ref.read(authServiceProvider).signUpWithEmail(
            email: _email.text.trim(),
            password: _password.text,
            fullName: _name.text.trim(),
            phone: phone.isEmpty ? null : Validators.toEgyptE164(phone),
          );
      // Signed in → the router moves on by itself.
      // Confirmation needed → tell the user, then send them to Login.
      if (result == SignUpResult.confirmEmail && mounted) {
        await _showCheckEmail(_email.text.trim());
      }
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showCheckEmail(String email) async {
    final t = AppLocalizations.of(context);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.mark_email_unread_outlined, color: AppColors.mint, size: 40),
        title: Text(t.checkEmailTitle),
        content: Text(t.checkEmailBody(email), textAlign: TextAlign.center),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t.goToLogin),
          ),
        ],
      ),
    );
    if (mounted) context.go(Routes.login);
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
          child: AutofillGroup(
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Illustration(
                    asset: 'assets/illustrations/sign_up.png',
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
                    icon: Icons.person_outline,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    validator: (v) => Validators.required(v, field: t.fullName),
                  ),
                  gap,
                  AppTextField(
                    controller: _email,
                    hint: t.email,
                    icon: Icons.mail_outline,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    validator: Validators.email,
                  ),
                  gap,
                  AppTextField(
                    controller: _phone,
                    hint: t.phoneNumber,
                    prefix: const _EgyptPrefix(),
                    keyboardType: TextInputType.phone,
                    autofillHints: const [AutofillHints.telephoneNumberNational],
                    validator: Validators.egyptianPhone,
                  ),
                  gap,
                  AppTextField(
                    controller: _password,
                    hint: t.createStrongPassword,
                    icon: Icons.lock_outline,
                    isPassword: true,
                    autofillHints: const [AutofillHints.newPassword],
                    validator: Validators.password,
                  ),
                  gap,
                  AppTextField(
                    controller: _confirm,
                    hint: t.confirmPassword,
                    icon: Icons.lock_outline,
                    isPassword: true,
                    textInputAction: TextInputAction.done,
                    validator: (v) => v != _password.text ? t.passwordsDontMatch : null,
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(label: t.createAccount, busy: _busy, onPressed: _submit),
                  gap,
                  SecondaryButton(
                    icon: Icons.person_outline,
                    label: t.haveAccount,
                    onPressed: () => context.go(Routes.login),
                  ),
                ],
              ),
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
            textDirection: TextDirection.ltr,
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
