import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../../core/brand/brand.dart';
import '../../../contacts/domain/emergency_contact.dart';
import '../../../contacts/presentation/contacts_controller.dart';
import '../../../map/domain/location_reading.dart';
import '../../../map/presentation/location_controller.dart';
import '../dashboard_actions.dart';
import '../../../safety/common.dart';

Future<void> openHelpSheet(
  BuildContext context, {
  required bool urgent,
  String? initial,
}) async {
  final contacts = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) => _HelpSheet(urgent: urgent, initial: initial),
  );
  if (context.mounted && contacts != null) {
    context.push(contacts ? AppRoutes.contacts : AppRoutes.incidents);
  }
}

/// A deliberate hand-off to Messages. There is no SMS permission, automatic
/// send, or claim that a responder has received this request.
class _HelpSheet extends ConsumerStatefulWidget {
  const _HelpSheet({required this.urgent, this.initial});
  final String? initial;
  final bool urgent;

  @override
  ConsumerState<_HelpSheet> createState() => _HelpSheetState();
}

class _HelpSheetState extends ConsumerState<_HelpSheet> {
  late final _message = TextEditingController(
    text:
        widget.initial ??
        (widget.urgent
            ? ref.read(messageLanguageProvider).urgent
            : ref.read(messageLanguageProvider).general),
  );
  bool _attach = false;
  bool _opening = false;
  String? _error;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _open(EmergencyContact? recipient) async {
    if (_opening) return;
    final fix = ref.read(locationProvider);
    if (_attach && !fix.validAt(DateTime.now())) {
      setState(() {
        _attach = false;
        _error = 'Location expired. Refresh it or continue without it.';
      });
      return;
    }
    final uri = draftUri(
      phone: recipient?.phone ?? '',
      message: _message.text,
      location: _attach ? fix : null,
    );
    if (uri == null) {
      setState(() => _error = 'Check the message and contact number.');
      return;
    }
    setState(() {
      _opening = true;
      _error = null;
    });
    final ok = await ref
        .read(activitiesProvider.notifier)
        .open(
          uri,
          widget.urgent ? DashboardAction.sos : DashboardAction.community,
        );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() {
        _opening = false;
        _error = 'Could not open Messages. No alert was sent.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(authStateProvider).asData?.value?.uid;
    final contacts = ref.watch(contactsProvider);
    final list =
        contacts.asData?.value.where((c) => c.ownerUid == uid).toList() ??
        const <EmergencyContact>[];
    final fix = ref.watch(locationProvider);
    final ready = fix.validAt(DateTime.now());
    final title = widget.urgent ? 'SOS by text' : 'Community help';
    final text = widget.urgent
        ? 'Choose a contact and press Send in Messages. No responder is dispatched by LifeLink.'
        : 'Write a non-urgent request for someone you know. Review it in Messages before sending.';
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          22,
          16,
          22,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: type(
                      25,
                      color: context.ink,
                      weight: FontWeight.w500,
                    ),
                  ),
                ),
                const CloseButton(),
              ],
            ),
            if (!widget.urgent)
              TextButton.icon(
                onPressed: () => Navigator.pop(context, false),
                icon: const Icon(Icons.campaign_outlined),
                label: const Text('Nearby community reports'),
              ),
            Text(
              text,
              style: type(16, color: context.secondaryInk, height: 1.35),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _message,
              minLines: 2,
              maxLines: 4,
              maxLength: 320,
              enabled: !_opening,
              decoration: const InputDecoration(
                labelText: 'Message',
                border: OutlineInputBorder(),
              ),
            ),
            if (ready)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _attach,
                onChanged: _opening
                    ? null
                    : (value) => setState(() => _attach = value),
                title: const Text('Include a map link'),
                subtitle: Text(fix.coordinates),
              )
            else
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _opening || fix.status == FixStatus.locating
                      ? null
                      : () async {
                          setState(() {
                            _attach = false;
                            _error = null;
                          });
                          await ref.read(locationProvider.notifier).locate();
                        },
                  icon: const Icon(Icons.location_on_outlined),
                  label: Text(
                    fix.status == FixStatus.locating
                        ? 'Finding location…'
                        : 'Get location (optional)',
                  ),
                ),
              ),
            if (!ready &&
                fix.status != FixStatus.idle &&
                fix.status != FixStatus.locating)
              const Text('No current position. Check the Map tab for options.'),
            if (_error != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: TextStyle(color: context.linkColor),
                ),
              ),
            const SizedBox(height: 12),
            if (contacts.isLoading) const LinearProgressIndicator(),
            if (contacts.hasError)
              const Text('Saved contacts could not be loaded.'),
            if (list.isNotEmpty) ...[
              Text(
                'Trusted contacts',
                style: type(17, color: context.ink, weight: FontWeight.w500),
              ),
              for (final contact in list)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    contact.isPrimary
                        ? Icons.star_rounded
                        : Icons.person_outline,
                  ),
                  title: Text(contact.name),
                  subtitle: Text(contact.phone),
                  trailing: const Icon(Icons.sms_outlined),
                  onTap: _opening ? null : () => _open(contact),
                ),
            ],
            const SizedBox(height: 8),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: _opening ? null : () => _open(null),
              icon: const Icon(Icons.sms_outlined),
              label: Text(_opening ? 'Opening…' : 'Choose in Messages'),
            ),
            TextButton(
              onPressed: _opening ? null : () => Navigator.pop(context, true),
              child: const Text('Manage contacts'),
            ),
          ],
        ),
      ),
    );
  }
}
