import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/brand/brand.dart';

import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../map/domain/location_reading.dart';
import '../../map/presentation/location_controller.dart';
import '../../safety/live.dart';
import '../../safety/common.dart';
import '../data/firestore_sos_repository.dart';
import '../domain/sos_request.dart';
import 'widgets/help_sheet.dart';
import 'widgets/request_panels.dart';

class RequestScreen extends ConsumerWidget {
  const RequestScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).asData?.value;
    if (user == null || !user.emailVerified) return const SizedBox.shrink();
    return _RequestPage(key: ValueKey(user.uid), uid: user.uid);
  }
}

enum _Action { check, save, cancel }

class _RequestPage extends ConsumerStatefulWidget {
  const _RequestPage({super.key, required this.uid});
  final String uid;

  @override
  ConsumerState<_RequestPage> createState() => _RequestPageState();
}

class _RequestPageState extends ConsumerState<_RequestPage> {
  EmergencyType? _type;
  SosReceipt? _active;
  _Action? _busy;
  String? _error;
  bool _cancelled = false;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _run(_Action.check);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  bool get _currentUser =>
      mounted && ref.read(authStateProvider).asData?.value?.uid == widget.uid;

  Future<void> _run(_Action action, {LocationReading? fix}) async {
    if (_busy != null || !_currentUser) return;
    setState(() {
      _busy = action;
      _error = null;
      _cancelled = false;
    });
    SosReceipt? result;
    String? failure;
    try {
      final repo = ref.read(sosRepositoryProvider);
      switch (action) {
        case _Action.check:
          result = await repo.current(widget.uid);
        case _Action.save:
          if (fix == null ||
              !fix.validAt(DateTime.now()) ||
              fix != ref.read(locationProvider)) {
            throw const SosFailure(
              'Location expired. Refresh your location before saving.',
            );
          }
          result = await repo.create(widget.uid, _type!, fix);
        case _Action.cancel:
          await repo.cancel(widget.uid, _active!.id);
      }
    } on SosFailure catch (e) {
      failure = e.message;
    } catch (_) {
      failure =
          'Could not confirm the request. Check your connection and refresh.';
    }
    if (!_currentUser) return;
    setState(() {
      _busy = null;
      _error = failure;
      if (failure == null) {
        _active = result;
        _cancelled = action == _Action.cancel;
        if (_cancelled) _type = null;
      }
    });
    if (_scroll.hasClients && (action != _Action.check || failure != null)) {
      _scroll.jumpTo(0);
    }
  }

  Future<void> _confirm({LocationReading? fix}) async {
    if (_busy != null) return;
    final removing = _active != null;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(removing ? 'Cancel this request?' : 'Save SOS request?'),
        content: Text(
          removing
              ? 'This removes the saved location and marks the request as cancelled. It cannot recall a text message.'
              : '${_type!.label}\n${fix!.coordinates}\n\nLifeLink saves your location in Firebase. Demo responders see the category and general area. The one who accepts can see your exact location and open it in Maps. No emergency services are contacted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(removing ? 'Keep request' : 'Go back'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(100, 48)),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(removing ? 'Yes, cancel' : 'Confirm & save'),
          ),
        ],
      ),
    );
    if (accepted == true && _currentUser) {
      await _run(removing ? _Action.cancel : _Action.save, fix: fix);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fix = ref.watch(locationProvider);
    final enabled = _busy == null && _error == null;
    final ready = fix.validAt(DateTime.now());
    final active = _active;
    final live = active == null
        ? null
        : ref.watch(sosUpdateProvider(active.id));
    final update = _error == null ? live?.asData?.value : null;
    if (active != null) {
      ref.listen(sosUpdateProvider(active.id), (prev, next) {
        final stage = next.asData?.value?.stage;
        if (stage != null &&
            prev?.asData?.value != null &&
            prev?.asData?.value?.stage != stage &&
            stage != SosStage.pending) {
          localNotice(ref, 'status');
        }
      });
    }
    final busyLabel = switch (_busy) {
      _Action.check => 'Checking for an open request…',
      _Action.save => 'Waiting for server confirmation…',
      _Action.cancel => 'Confirming cancellation…',
      null => null,
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Emergency SOS',
          style: type(
            21,
            weight: FontWeight.w500,
            color: context.ink,
            tracking: -.5,
          ),
        ),
        actions: const [ThemeSwitch(), SizedBox(width: 14)],
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const DemoNotice(),
                  const SizedBox(height: 14),
                  if (busyLabel != null) ...[
                    const LinearProgressIndicator(),
                    const SizedBox(height: 8),
                    Semantics(liveRegion: true, child: Text(busyLabel)),
                    const SizedBox(height: 12),
                  ],
                  if (_error != null) ...[
                    RequestPanel(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                _error!,
                                style: type(16, color: context.linkColor),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => _run(_Action.check),
                              icon: const Icon(Icons.refresh),
                              label: const Text('Refresh status'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (_cancelled) ...[
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        'Request cancelled',
                        style: type(
                          22,
                          color: context.ink,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'The saved location was removed.',
                      style: type(16, color: context.secondaryInk),
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton(
                      onPressed: () => setState(() => _cancelled = false),
                      child: const Text('New request'),
                    ),
                  ] else if (active != null) ...[
                    ReceiptPanel(receipt: active, update: update),
                    const SizedBox(height: 16),
                    if (update?.stage == SosStage.accepted) ...[
                      LivePin(key: ValueKey(active.id), id: active.id),
                      const SizedBox(height: 12),
                    ],
                    if (update == null && enabled)
                      TextButton.icon(
                        onPressed: () {
                          ref.invalidate(sosUpdateProvider(active.id));
                          _run(_Action.check);
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text('Refresh status'),
                      ),
                    if (update?.closed == true)
                      OutlinedButton(
                        onPressed: enabled
                            ? () {
                                _type = null;
                                _run(_Action.check);
                              }
                            : null,
                        child: const Text('New request'),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: enabled ? () => _confirm() : null,
                        icon: const Icon(Icons.cancel_outlined),
                        label: const Text('Cancel request'),
                      ),
                  ] else if (_error == null && _busy != _Action.check) ...[
                    Text(
                      'What happened?',
                      style: type(
                        27,
                        color: context.ink,
                        weight: FontWeight.w500,
                        tracking: -.8,
                      ),
                    ),
                    const SizedBox(height: 12),
                    CategoryPicker(
                      selected: _type,
                      onChanged: enabled
                          ? (t) => setState(() => _type = t)
                          : null,
                    ),
                    const SizedBox(height: 16),
                    RequestLocation(fix: fix, enabled: enabled),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: enabled && _type != null && ready
                          ? () => _confirm(fix: fix)
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: crimson,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(54),
                      ),
                      child: Text(
                        'Review request',
                        style: type(17, weight: FontWeight.w500),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.ink,
                      side: BorderSide(color: context.edge),
                      minimumSize: const Size.fromHeight(50),
                    ),
                    onPressed: () => openHelpSheet(context, urgent: true),
                    icon: const Icon(Icons.sms_outlined, size: 21),
                    label: Text(
                      'Text a contact',
                      style: type(16, weight: FontWeight.w500),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You choose when to send in Messages.',
                    textAlign: TextAlign.center,
                    style: type(14, color: context.secondaryInk),
                  ),
                  if (active == null && !_cancelled && enabled)
                    TextButton.icon(
                      icon: const Icon(Icons.manage_search_rounded),
                      label: const Text('Help me choose a category'),
                      onPressed: () async {
                        final picked = await context.push<EmergencyType>(
                          AppRoutes.aiAssistant,
                        );
                        if (_currentUser && picked != null && _active == null) {
                          setState(() => _type = picked);
                          if (_scroll.hasClients) _scroll.jumpTo(0);
                        }
                      },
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
