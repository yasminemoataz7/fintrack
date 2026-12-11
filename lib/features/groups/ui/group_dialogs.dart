import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/validation/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../l10n/app_localizations.dart';
import '../logic/group_providers.dart';
import 'group_ui_helpers.dart';

/// Group names: required, at most 40 characters.
String? validateGroupName(BuildContext context, String? v) {
  final t = AppLocalizations.of(context);
  final name = v?.trim() ?? '';
  if (name.isEmpty) return t.groupNameRequired;
  if (name.length > 40) return t.nameTooLong(40);
  return null;
}

/// Asks for a group name. Returns the trimmed name, or null if cancelled.
Future<String?> askGroupName(BuildContext context, {String? initial, required String title}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _GroupNameDialog(initial: initial, title: title),
    );

class _GroupNameDialog extends StatefulWidget {
  const _GroupNameDialog({this.initial, required this.title});
  final String? initial;
  final String title;

  @override
  State<_GroupNameDialog> createState() => _GroupNameDialogState();
}

class _GroupNameDialogState extends State<_GroupNameDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial ?? '');

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) Navigator.of(context).pop(_name.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _form,
        child: TextFormField(
          key: const Key('group-name'),
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(hintText: t.groupNameHint),
          validator: (v) => validateGroupName(context, v),
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.cancel)),
        TextButton(key: const Key('group-name-save'), onPressed: _submit, child: Text(t.save)),
      ],
    );
  }
}

/// Sheet to add a friend to a group by their FinTrack email.
Future<void> showAddMemberSheet(BuildContext context, String groupId) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => AddMemberSheet(groupId: groupId),
    );

class AddMemberSheet extends ConsumerStatefulWidget {
  const AddMemberSheet({super.key, required this.groupId});
  final String groupId;

  @override
  ConsumerState<AddMemberSheet> createState() => _AddMemberSheetState();
}

class _AddMemberSheetState extends ConsumerState<AddMemberSheet> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final member =
          await ref.read(groupRepositoryProvider).addMemberByEmail(widget.groupId, _email.text);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final text = AppLocalizations.of(context).memberAdded(member.name);
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(text)));
    } catch (e) {
      if (mounted) setState(() => _error = groupErrorText(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t.addMember, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(t.memberEmailHint, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 16),
            AppTextField(
              key: const Key('member-email'),
              controller: _email,
              hint: t.memberEmail,
              icon: Icons.alternate_email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              validator: (v) => Validators.email(v) == null ? null : t.invalidEmail,
              onSubmitted: (_) => _add(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  key: const Key('member-error'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('member-add'),
              onPressed: _busy ? null : _add,
              child: Text(t.addMember),
            ),
          ],
        ),
      ),
    );
  }
}
