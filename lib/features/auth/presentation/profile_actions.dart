import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_controller.dart';
import '../../safety/common.dart';
import 'auth_validators.dart';
import 'user_profile_controller.dart';

Future<void> confirmSignOut(BuildContext context, WidgetRef ref) async {
  final uid = ref.read(authStateProvider).asData?.value?.uid;
  final shouldSignOut = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Sign Out'),
      content: const Text(
        'Are you sure you want to sign out of your LifeLink account?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: FilledButton.styleFrom(minimumSize: const Size(88, 46)),
          child: const Text('Sign Out'),
        ),
      ],
    ),
  );

  if (shouldSignOut == true &&
      context.mounted &&
      uid != null &&
      ref.read(authStateProvider).asData?.value?.uid == uid) {
    final preferences = ref.read(settingsProvider);
    if (preferences['push'] == true) {
      await deviceAction('disablePush');
      if (!context.mounted) return;
      await ref.read(settingsProvider.notifier).change('push', false);
    }
    if (preferences['alerts'] == true) {
      await deviceAction('cancel', {'uid': uid});
    }
    if (context.mounted) {
      await ref.read(authControllerProvider.notifier).signOut();
    }
  }
}

Future<void> editDisplayName(
  BuildContext context,
  WidgetRef ref, {
  required String uid,
  required String currentName,
}) async {
  final updatedName = await showDialog<String>(
    context: context,
    builder: (_) => _EditDisplayNameDialog(initialName: currentName),
  );

  if (updatedName != null &&
      updatedName != currentName &&
      context.mounted &&
      ref.read(authStateProvider).asData?.value?.uid == uid) {
    await ref
        .read(userProfileControllerProvider.notifier)
        .updateDisplayName(uid: uid, displayName: updatedName);
  }
}

class _EditDisplayNameDialog extends StatefulWidget {
  const _EditDisplayNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_EditDisplayNameDialog> createState() => _EditDisplayNameDialogState();
}

class _EditDisplayNameDialogState extends State<_EditDisplayNameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.of(context).pop(_controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Display Name'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          validator: AuthValidators.validateName,
          onFieldSubmitted: (_) => _save(),
          decoration: const InputDecoration(
            labelText: 'Full Name',
            hintText: 'Your full name',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 46)),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
