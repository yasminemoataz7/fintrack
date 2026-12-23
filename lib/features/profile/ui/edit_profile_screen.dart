import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/load_error_view.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/logic/auth_providers.dart';

/// Edit profile (M4): name, university, monthly allowance and allowance day
/// (the last two feed M3's safe-to-spend and allowance reminder).
class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final profile = ref.watch(myProfileProvider);
    return Scaffold(
      appBar: AppBar(title: Text(t.editProfile)),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => LoadErrorView(
          message: t.errGeneric,
          onRetry: () => ref.invalidate(myProfileProvider),
        ),
        data: (p) => p == null ? const SizedBox.shrink() : _ProfileForm(profile: p),
      ),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.profile});
  final Profile profile;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.fullName ?? '');
  late final _university = TextEditingController(text: widget.profile.university ?? '');
  late final _allowance = TextEditingController(text: _plain(widget.profile.monthlyAllowance));
  late final _day = TextEditingController(text: widget.profile.allowanceDay?.toString() ?? '');
  bool _busy = false;
  String? _error;

  static String _plain(double? v) => v == null
      ? ''
      : (v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2));

  @override
  void dispose() {
    for (final c in [_name, _university, _allowance, _day]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _validateDay(String? v) {
    final day = int.tryParse(v?.trim() ?? '');
    return (day == null || day < 1 || day > 31) ? AppLocalizations.of(context).allowanceDayHint : null;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    // Still usable after this screen has closed, unlike `ref`.
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await ref.read(profileRepositoryProvider).updateMyProfile(widget.profile.copyWith(
            fullName: _name.text.trim(),
            university: _university.text.trim(),
            monthlyAllowance: double.parse(_allowance.text.trim()),
            allowanceDay: int.parse(_day.text.trim()),
          ));
      if (!mounted) {
        container.invalidate(myProfileProvider);
        return;
      }
      final messenger = ScaffoldMessenger.of(context);
      final text = AppLocalizations.of(context).profileSaved;
      context.pop();
      // Reloading the profile refreshes the router. Wait until this screen has
      // closed, or the router puts it back with the old values.
      WidgetsBinding.instance.addPostFrameCallback((_) => container.invalidate(myProfileProvider));
      messenger.showSnackBar(SnackBar(content: Text(text)));
    } catch (_) {
      if (mounted) setState(() => _error = AppLocalizations.of(context).budgetSaveError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(t.fullName, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          AppTextField(
            key: const Key('profile-name'),
            controller: _name,
            hint: t.fullName,
            icon: Icons.person_outline,
            textCapitalization: TextCapitalization.words,
            validator: (v) => (v == null || v.trim().isEmpty) ? t.fieldRequired : null,
          ),
          const SizedBox(height: 14),
          Text(t.university, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          AppTextField(
            key: const Key('profile-university'),
            controller: _university,
            hint: t.universityName,
            icon: Icons.school_outlined,
            textCapitalization: TextCapitalization.words,
            validator: (v) => (v == null || v.trim().isEmpty) ? t.fieldRequired : null,
          ),
          const SizedBox(height: 14),
          Text(t.monthlyAllowance, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          AppTextField(
            key: const Key('profile-allowance'),
            controller: _allowance,
            hint: t.monthlyAllowance,
            icon: Icons.payments_outlined,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (v) => Validators.amount(v) == null ? null : t.invalidAmount,
          ),
          const SizedBox(height: 14),
          Text(t.allowanceDay, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          AppTextField(
            key: const Key('profile-day'),
            controller: _day,
            hint: t.allowanceDayHint,
            icon: Icons.event_outlined,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            validator: _validateDay,
            onSubmitted: (_) => _save(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!,
                textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('profile-save'),
            onPressed: _busy ? null : _save,
            child: Text(t.save),
          ),
        ],
      ),
    );
  }
}
