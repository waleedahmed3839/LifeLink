import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../domain/contact_validators.dart';
import '../../domain/emergency_contact.dart';

/// Result returned when the user submits the add/edit contact bottom sheet.
class ContactFormData {
  const ContactFormData({
    required this.name,
    required this.phone,
    required this.relationship,
    required this.isPrimary,
  });

  final String name;
  final String phone;
  final String relationship;
  final bool isPrimary;
}

/// Reusable Material 3 bottom sheet for adding or editing a trusted contact.
///
/// Implemented as a [StatefulWidget] so all [TextEditingController] instances
/// are disposed cleanly after the modal close animation finishes.
class ContactFormSheet extends StatefulWidget {
  const ContactFormSheet({
    this.existingContact,
    this.defaultPrimary = false,
    super.key,
  });

  final EmergencyContact? existingContact;
  final bool defaultPrimary;

  static Future<ContactFormData?> show(
    BuildContext context, {
    EmergencyContact? existingContact,
    bool defaultPrimary = false,
  }) {
    return showModalBottomSheet<ContactFormData>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => ContactFormSheet(
        existingContact: existingContact,
        defaultPrimary: defaultPrimary,
      ),
    );
  }

  @override
  State<ContactFormSheet> createState() => _ContactFormSheetState();
}

class _ContactFormSheetState extends State<ContactFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _relationshipController;
  late bool _isPrimary;

  bool get _isEditing => widget.existingContact != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingContact;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _phoneController = TextEditingController(text: existing?.phone ?? '');
    _relationshipController =
        TextEditingController(text: existing?.relationship ?? '');
    _isPrimary = existing?.isPrimary ?? widget.defaultPrimary;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _relationshipController.dispose();
    super.dispose();
  }

  void _selectRelationship(String relationship) {
    setState(() {
      _relationshipController.text = relationship;
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      ContactFormData(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        relationship: _relationshipController.text.trim(),
        isPrimary: _isPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.xs,
        AppSpacing.xl,
        bottomInset + AppSpacing.xl,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isEditing ? 'Edit Trusted Contact' : 'Add Trusted Contact',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Choose someone you trust to be alerted during an emergency.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: ContactValidators.validateName,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  hintText: 'e.g. Ayesha Khan',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                validator: ContactValidators.validatePhone,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  hintText: 'e.g. +92 300 1234567',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _relationshipController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                validator: ContactValidators.validateRelationship,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Relationship',
                  hintText: 'e.g. Family, Friend, Doctor',
                  prefixIcon: Icon(Icons.group_outlined),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final suggestion
                      in ContactValidators.suggestedRelationships)
                    ChoiceChip(
                      label: Text(suggestion),
                      selected: _relationshipController.text.trim().toLowerCase() ==
                          suggestion.toLowerCase(),
                      onSelected: (_) => _selectRelationship(suggestion),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _isPrimary,
                onChanged: (value) => setState(() => _isPrimary = value),
                title: const Text('Set as Primary Contact'),
                subtitle: const Text(
                  'Highlighted first during emergency quick actions.',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                onPressed: _submit,
                icon: Icon(_isEditing ? Icons.save_outlined : Icons.add_rounded),
                label: Text(_isEditing ? 'Save Changes' : 'Add Contact'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
