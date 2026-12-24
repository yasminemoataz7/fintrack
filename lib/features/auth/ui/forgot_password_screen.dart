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

/// Step 1 of password reset: ask for the email and send the link.
/// Step 2 happens in [ResetPasswordScreen] when the link opens the app.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;//true while the email is being sent y3ny lesa byt3ml
  bool _sent = false;//it becomes true ama reset email ytb3t

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(authServiceProvider).sendPasswordReset(_email.text.trim());
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
//fe page wra? lw fe close screen.pop and go back if not h route lel login mkhsos
  void _back() => context.canPop() ? context.pop() : context.go(Routes.login);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final subtitleStyle = text.bodyMedium?.copyWith(color: AppColors.grey, fontSize: 13);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: _back),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Illustration(
                  icons: _sent   //al reset email atb3t wla laa?

                      ? const [Icons.mark_email_read_outlined, Icons.check, Icons.lock_outline]
                      : const [Icons.lock_reset, Icons.mail_outline, Icons.key_outlined],
                  height: 130,
                ),
                const SizedBox(height: 16),
                Text(
                  _sent ? t.checkEmailTitle : t.forgotPasswordTitle,
                  textAlign: TextAlign.center,
                  style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  _sent ? t.resetLinkSent : t.forgotPasswordSubtitle,
                  textAlign: TextAlign.center,
                  style: subtitleStyle,
                ),
                const SizedBox(height: 28),
                if (!_sent) ...[
                  AppTextField(
                    controller: _email,
                    hint: t.email,
                    icon: Icons.mail_outline,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    validator: Validators.email,
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(label: t.sendResetLink, busy: _busy, onPressed: _submit),
                  const SizedBox(height: 12),
                ],
                SecondaryButton(
                  icon: Icons.arrow_back,
                  label: t.backToLogin,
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
