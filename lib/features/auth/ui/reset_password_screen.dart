import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/error_snackbar.dart';
import '../../../core/widgets/illustration.dart';
import '../../../l10n/app_localizations.dart';
import '../logic/auth_providers.dart';

/// Step 2 of password reset. The router shows this screen automatically when
/// the user opens the reset link from their email.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);//ashan snack bar tban fel akher
    setState(() => _busy = true);
    try {
      await ref.read(authServiceProvider).updatePassword(_password.text);
      messenger.showSnackBar(
        SnackBar(content: Text(t.passwordUpdated), backgroundColor: AppColors.mint),//lw tmam
      );
      // The router now takes the user on to Home (or onboarding).
      //true while he is reseting pass .finish btrg3o false ama ykhls
      ref.read(passwordRecoveryProvider.notifier).finish();
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Illustration(
                  icons: [Icons.lock_reset, Icons.key_outlined, Icons.check],
                  height: 130,
                ),
                const SizedBox(height: 16),
                Text(
                  t.setNewPasswordTitle,
                  textAlign: TextAlign.center,
                  style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  t.setNewPasswordSubtitle,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(color: AppColors.grey, fontSize: 13),
                ),
                const SizedBox(height: 28),
                AppTextField( //hena baaa al 2 text fields bto3 al new passwords
                  controller: _password,
                  hint: t.newPassword,
                  icon: Icons.lock_outline,
                  isPassword: true,
                  validator: Validators.password,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _confirm,
                  hint: t.confirmPassword,
                  icon: Icons.lock_outline,
                  isPassword: true,
                  textInputAction: TextInputAction.done,// baamel sa7 ama ykhls
                  validator: (v) => v != _password.text ? t.passwordsDontMatch : null,
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 24),
                PrimaryButton(label: t.savePassword, busy: _busy, onPressed: _submit),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
