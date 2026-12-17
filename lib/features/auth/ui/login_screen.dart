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
import '../logic/auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action(); // the router redirects on success
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    _run(
      () => ref.read(authServiceProvider).signInWithEmail(
            email: _email.text.trim(),
            password: _password.text,
          ),
    );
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
                  const SizedBox(height: 16),
                  const Illustration(
                    asset: 'assets/illustrations/login.png',
                    icons: [
                      Icons.lock_open_rounded,
                      Icons.attach_money,
                      Icons.account_balance_wallet_outlined,
                    ],
                    height: 130,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    t.welcomeBack,
                    textAlign: TextAlign.center,
                    style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    t.loginSubtitle,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(color: AppColors.grey, fontSize: 13),
                  ),
                  const SizedBox(height: 28),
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
                    controller: _password,
                    hint: t.password,
                    icon: Icons.lock_outline,
                    isPassword: true,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    validator: Validators.password,
                    onSubmitted: (_) => _submit(),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.grey,
                        textStyle: const TextStyle(fontFamilyFallback: AppTheme.fontFamilyFallback, fontSize: 13),
                      ),
                      onPressed: () => context.push(Routes.forgotPassword),
                      child: Text(t.forgotPassword),
                    ),
                  ),
                  const SizedBox(height: 4),
                  PrimaryButton(label: t.login, busy: _busy, onPressed: _submit),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          t.orDivider,
                          style: const TextStyle(color: AppColors.grey, fontSize: 12),
                        ),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _run(ref.read(authServiceProvider).signInWithGoogle),
                    icon: const Text(
                      'G',
                      style: TextStyle(
                        color: Color(0xFF4285F4),
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    label: Text(t.continueWithGoogle),
                  ),
                  gap,
                  SecondaryButton(
                    icon: Icons.person_add_alt_1_outlined,
                    label: t.noAccount,
                    onPressed: () => context.go(Routes.signUp),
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
