import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/status_badge.dart';
import '../domain/contact_failure.dart';
import '../domain/emergency_contact.dart';
import 'contacts_controller.dart';
import 'widgets/contact_form_sheet.dart';

/// Trusted Emergency Contacts screen backed by Cloud Firestore
/// (`users/{uid}/contacts/{contactId}`).
class ContactsScreen extends ConsumerWidget {
  const ContactsScreen({super.key});

  Future<void> _handleAdd(
    BuildContext context,
    WidgetRef ref, {
    required bool hasExistingContacts,
  }) async {
    ref.read(contactsControllerProvider.notifier).clearMessages();
    final result = await ContactFormSheet.show(
      context,
      defaultPrimary: !hasExistingContacts,
    );
    if (result == null) return;

    await ref.read(contactsControllerProvider.notifier).addContact(
          name: result.name,
          phone: result.phone,
          relationship: result.relationship,
          isPrimary: result.isPrimary,
        );
  }

  Future<void> _handleEdit(
    BuildContext context,
    WidgetRef ref,
    EmergencyContact contact,
  ) async {
    ref.read(contactsControllerProvider.notifier).clearMessages();
    final result = await ContactFormSheet.show(
      context,
      existingContact: contact,
    );
    if (result == null) return;

    await ref.read(contactsControllerProvider.notifier).updateContact(
          contact: contact,
          name: result.name,
          phone: result.phone,
          relationship: result.relationship,
          isPrimary: result.isPrimary,
        );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    EmergencyContact contact,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Contact'),
        content: Text(
          'Remove ${contact.name} from your trusted emergency contacts?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      await ref.read(contactsControllerProvider.notifier).deleteContact(contact);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contactsAsync = ref.watch(contactsProvider);
    final actionState = ref.watch(contactsControllerProvider);
    final contacts = contactsAsync.asData?.value ?? const <EmergencyContact>[];
    final hasContacts = contacts.isNotEmpty;

    final streamError = contactsAsync.hasError
        ? (contactsAsync.error is ContactFailure
            ? (contactsAsync.error! as ContactFailure).message
            : 'Unable to load your emergency contacts right now.')
        : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Contacts')),
      floatingActionButton: hasContacts
          ? FloatingActionButton.extended(
              onPressed: actionState.isLoading
                  ? null
                  : () => _handleAdd(
                        context,
                        ref,
                        hasExistingContacts: hasContacts,
                      ),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Add Contact'),
            )
          : null,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            96,
          ),
          children: [
            if (actionState.isLoading) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: AppSpacing.md),
            ],
            if (actionState.errorMessage != null) ...[
              _FeedbackBanner(
                message: actionState.errorMessage!,
                isError: true,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (streamError != null) ...[
              _FeedbackBanner(
                message: streamError,
                isError: true,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (actionState.successMessage != null) ...[
              _FeedbackBanner(
                message: actionState.successMessage!,
                isError: false,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            _ContactsSummaryCard(contacts: contacts),
            const SizedBox(height: AppSpacing.xl),
            if (contactsAsync.isLoading && !contactsAsync.hasValue)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (!hasContacts)
              _EmptyContactsCard(
                onAdd: actionState.isLoading
                    ? null
                    : () => _handleAdd(
                          context,
                          ref,
                          hasExistingContacts: false,
                        ),
              )
            else ...[
              AppSectionHeader(
                title: 'Saved Contacts (${contacts.length})',
                subtitle: 'Primary contact is prioritized first',
              ),
              const SizedBox(height: AppSpacing.md),
              for (var i = 0; i < contacts.length; i++) ...[
                _ContactCard(
                  contact: contacts[i],
                  isBusy: actionState.isLoading,
                  onCall: () {
                    ref
                        .read(contactsControllerProvider.notifier)
                        .callContact(contacts[i]);
                  },
                  onEdit: () => _handleEdit(context, ref, contacts[i]),
                  onSetPrimary: contacts[i].isPrimary
                      ? null
                      : () {
                          ref
                              .read(contactsControllerProvider.notifier)
                              .setPrimaryContact(contacts[i]);
                        },
                  onDelete: () => _confirmDelete(context, ref, contacts[i]),
                ),
                if (i < contacts.length - 1) const SizedBox(height: AppSpacing.md),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _ContactsSummaryCard extends StatelessWidget {
  const _ContactsSummaryCard({required this.contacts});

  final List<EmergencyContact> contacts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryContact = contacts.where((c) => c.isPrimary).firstOrNull;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: AppSpacing.buttonBorderRadius,
                  ),
                  child: Icon(
                    Icons.shield_outlined,
                    color: theme.colorScheme.secondary,
                  ),
                ),
                const Spacer(),
                StatusBadge(
                  label: contacts.isEmpty
                      ? 'No Contacts'
                      : '${contacts.length} Saved',
                  tone: contacts.isEmpty
                      ? StatusBadgeTone.warning
                      : StatusBadgeTone.safe,
                  icon: contacts.isEmpty
                      ? Icons.warning_amber_rounded
                      : Icons.check_circle_outline_rounded,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Trusted Emergency Contacts',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              primaryContact != null
                  ? 'Primary contact: ${primaryContact.name} (${primaryContact.relationship})'
                  : 'Add family or close friends so you can call or alert them quickly.',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyContactsCard extends StatelessWidget {
  const _EmptyContactsCard({required this.onAdd});

  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.person_add_alt_1_outlined,
                color: theme.colorScheme.primary,
                size: 30,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'No Trusted Contacts Yet',
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Save at least one trusted person you can reach instantly in an '
              'emergency. You can call them directly with one tap.',
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Trusted Contact'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({
    required this.contact,
    required this.isBusy,
    required this.onCall,
    required this.onEdit,
    required this.onSetPrimary,
    required this.onDelete,
  });

  final EmergencyContact contact;
  final bool isBusy;
  final VoidCallback onCall;
  final VoidCallback onEdit;
  final VoidCallback? onSetPrimary;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: contact.isPrimary
                      ? theme.colorScheme.primaryContainer
                      : theme.colorScheme.secondaryContainer,
                  child: Icon(
                    contact.isPrimary
                        ? Icons.star_rounded
                        : Icons.person_outline_rounded,
                    color: contact.isPrimary
                        ? theme.colorScheme.primary
                        : theme.colorScheme.secondary,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            contact.name,
                            style: theme.textTheme.titleMedium,
                          ),
                          if (contact.isPrimary)
                            const StatusBadge(
                              label: 'Primary',
                              tone: StatusBadgeTone.safe,
                              icon: Icons.star_rounded,
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs / 2),
                      Text(
                        contact.relationship,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.xs / 2),
                      Text(
                        contact.phone,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  enabled: !isBusy,
                  tooltip: 'Contact options',
                  onSelected: (value) {
                    switch (value) {
                      case 'primary':
                        onSetPrimary?.call();
                      case 'edit':
                        onEdit();
                      case 'delete':
                        onDelete();
                    }
                  },
                  itemBuilder: (context) => [
                    if (onSetPrimary != null)
                      const PopupMenuItem(
                        value: 'primary',
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.star_outline_rounded),
                          title: Text('Set as Primary'),
                        ),
                      ),
                    const PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.edit_outlined),
                        title: Text('Edit'),
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.delete_outline_rounded),
                        title: Text('Remove'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: isBusy ? null : onCall,
                    icon: const Icon(Icons.call_outlined, size: 18),
                    label: const Text('Call'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isBusy ? null : onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({
    required this.message,
    required this.isError,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = context.statusColors;

    final background = isError ? status.criticalContainer : status.safeContainer;
    final foreground = isError ? status.critical : status.safe;
    final icon = isError
        ? Icons.error_outline_rounded
        : Icons.check_circle_outline_rounded;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppSpacing.buttonBorderRadius,
        border: Border.all(color: foreground.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: foreground, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
