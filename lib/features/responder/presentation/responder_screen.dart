import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/brand/brand.dart';
import '../../auth/domain/auth_user.dart';
import '../../auth/domain/user_profile.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/user_profile_controller.dart';
import '../../map/domain/location_reading.dart';
import '../../map/presentation/location_controller.dart';
import '../../sos/data/firestore_sos_repository.dart';
import '../../sos/domain/sos_request.dart';
import '../../sos/presentation/dashboard_actions.dart';
import '../../sos/presentation/widgets/request_panels.dart';
import '../data/firestore_responder_repository.dart';
import '../domain/response.dart';
import 'response_cards.dart';
import '../../safety/common.dart';
import '../../safety/device_settings.dart';

class ResponderScreen extends ConsumerWidget {
  const ResponderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider).asData?.value;
    final profile = ref.watch(userProfileProvider).asData?.value;
    final allowed =
        auth?.emailVerified == true &&
        profile != null &&
        profile.uid == auth?.uid &&
        profile.role == UserRole.responder;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Responder',
          style: type(
            22,
            weight: FontWeight.w500,
            color: context.ink,
            tracking: -.6,
          ),
        ),
        actions: const [ThemeSwitch(), SizedBox(width: 14)],
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 492),
            child: allowed
                ? _Dashboard(key: ValueKey(profile.uid), profile: profile)
                : const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('An approved responder account is required.'),
                  ),
          ),
        ),
      ),
    );
  }
}

class _Dashboard extends ConsumerStatefulWidget {
  const _Dashboard({super.key, required this.profile});
  final UserProfile profile;
  @override
  ConsumerState<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends ConsumerState<_Dashboard> {
  int? area;
  String? ownId;
  String? notice;
  bool busy = false;
  Timer? timer;
  final hidden = <String>{};
  String get uid => widget.profile.uid;
  bool get valid =>
      mounted &&
      ref.read(authStateProvider).asData?.value?.uid == uid &&
      ref.read(userProfileProvider).asData?.value?.role == UserRole.responder;

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void offline() {
    if (area != null && ref.read(settingsProvider)['push'] == true) {
      updatePushArea(ref, null);
    }
    timer?.cancel();
    setState(() {
      area = null;
      notice = null;
      hidden.clear();
    });
  }

  Future<void> locate() async {
    if (busy) return;
    offline();
    setState(() => busy = true);
    try {
      await ref.read(locationProvider.notifier).locate();
      if (!valid) return;
      final fix = ref.read(locationProvider);
      if (!fix.validAt(DateTime.now())) {
        notice = 'Allow location and turn on GPS, then try again.';
        return;
      }
      final own = await ref.read(sosRepositoryProvider).current(uid);
      if (!valid) return;
      ownId = own?.id;
      area = areaFor(fix);
      if (ref.read(settingsProvider)['push'] == true) {
        updatePushArea(ref, area);
      }
      timer = Timer.periodic(const Duration(seconds: 15), (_) {
        if (mounted) setState(() {});
      });
    } catch (_) {
      notice = 'Could not check this account. Check your connection and retry.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> change(
    String id,
    EmergencyType type, {
    bool closing = false,
  }) async {
    if (busy || !valid) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(closing ? 'Resolve this request?' : 'Accept this request?'),
        content: Text(
          closing
              ? 'This closes the demo request and removes the saved location.'
              : '${type.label}\n\nThe requester will see your profile name. Use the location only for this demo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Go back'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 48)),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(closing ? 'Yes, resolve' : 'Confirm acceptance'),
          ),
        ],
      ),
    );
    if (!valid || confirmed != true || busy) return;
    setState(() {
      busy = true;
      notice = null;
    });
    try {
      final repo = ref.read(responderRepositoryProvider);
      if (closing) {
        await repo.resolve(uid, id);
      } else {
        await repo.accept(uid, widget.profile.displayName, id);
      }
      if (!valid) return;
      offline();
      ref.invalidate(dutyProvider(uid));
      if (closing) notice = 'Request resolved. The saved location was removed.';
    } on SosFailure catch (e) {
      notice = e.message;
    } catch (_) {
      notice = 'Could not confirm this change. Check the assignment and your connection.';
      if (valid) ref.invalidate(dutyProvider(uid));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> openMap(Assignment job) async {
    if (!valid ||
        ref.read(dutyProvider(uid)).asData?.value?.current?.id != job.id) {
      return;
    }
    final ok = await ref
        .read(activitiesProvider.notifier)
        .open(job.location.mapsLink, DashboardAction.map);
    if (valid && !ok) {
      setState(() => notice = 'Could not open Maps on this device.');
    }
  }

  Widget reconnect(VoidCallback retry, bool error) => RequestPanel(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Text(
            error
                ? 'Cannot load requests. Check your connection, responder role and Step 6 rules.'
                : 'Waiting for server confirmation…',
            textAlign: TextAlign.center,
          ),
          TextButton.icon(
            onPressed: retry,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    ),
  );

  List<Widget> incoming(int localArea) {
    final query = (uid: uid, area: localArea);
    ref.listen(offersProvider(query), (before, after) {
      final prev = before?.asData?.value, next = after.asData?.value;
      if (prev != null &&
          next != null &&
          next.any(
            (o) =>
                o.id != ownId &&
                o.openAt(DateTime.now()) &&
                !prev.any((old) => old.id == o.id),
          )) {
        localNotice(ref, 'offer');
      }
    });
    final result = ref.watch(offersProvider(query));
    final offers = result.asData?.value;
    if (offers == null) {
      return [
        reconnect(() => ref.invalidate(offersProvider(query)), result.hasError),
      ];
    }
    final now = DateTime.now();
    final visible = offers
        .where((o) => o.id != ownId && o.openAt(now) && !hidden.contains(o.id))
        .toList();
    return [
      Row(
        children: [
          Expanded(
            child: Text(
              'Incoming requests',
              style: type(
                23,
                tracking: -.7,
                weight: FontWeight.w500,
                color: context.ink,
              ),
            ),
          ),
          CircleAvatar(
            radius: 16,
            backgroundColor: context.edge.withValues(alpha: .26),
            child: Text(
              '${visible.length}',
              style: type(16, color: context.ink, weight: FontWeight.w500),
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      if (visible.isEmpty)
        const ResponseEmpty(
          icon: Icons.radar_rounded,
          label: 'No new requests',
          detail:
              'Keep this screen open to see requests from your selected area.',
        ),
      for (final o in visible)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: OfferCard(
            offer: o,
            sameArea: o.area == localArea,
            now: now,
            onDecline: busy ? null : () => setState(() => hidden.add(o.id)),
            onAccept: busy ? null : () => change(o.id, o.type),
          ),
        ),
      if (hidden.isNotEmpty)
        TextButton.icon(
          onPressed: () => setState(hidden.clear),
          icon: const Icon(Icons.undo_rounded),
          label: const Text('Show declined requests'),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dutyProvider(uid));
    final duty = state.asData?.value;
    final saved = duty?.current;
    final pin = saved == null
        ? null
        : ref.watch(assignedPinProvider((id: saved.id, uid: uid)));
    final job = pin?.asData?.value ?? (pin?.isLoading == true ? saved : null);
    final gps = ref.watch(locationProvider).status;
    final settings = gps == FixStatus.blocked || gps == FixStatus.off;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const DemoNotice(),
          const SizedBox(height: 18),
          if (notice != null) ...[
            Semantics(
              liveRegion: true,
              child: Text(notice!, style: type(16, color: context.ink)),
            ),
            const SizedBox(height: 14),
          ],
          if (busy) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: 10),
          ],
          if (duty == null)
            reconnect(() => ref.invalidate(dutyProvider(uid)), state.hasError)
          else if (saved != null && job == null)
            reconnect(
              () => ref.invalidate(dutyProvider(uid)),
              pin?.hasError == true,
            )
          else if (job != null)
            AssignmentCard(
              job: job,
              onMap: busy ? null : () => openMap(job),
              onResolve: busy
                  ? null
                  : () => change(job.id, job.type, closing: true),
            )
          else ...[
            AvailabilityCard(
              online: area != null,
              onLocate: busy ? null : locate,
              onStop: busy ? null : offline,
            ),
            if (settings && area == null)
              TextButton.icon(
                onPressed: () async {
                  try {
                    if (await ref
                        .read(deviceLocationProvider)
                        .openSettings(gps)) {
                      return;
                    }
                  } catch (_) {}
                  if (mounted) {
                    setState(
                      () => notice = 'Enable location in phone settings.',
                    );
                  }
                },
                icon: const Icon(Icons.settings_outlined),
                label: const Text('Open settings'),
              ),
            const SizedBox(height: 24),
            if (area != null)
              ...incoming(area!)
            else
              const ResponseEmpty(
                icon: Icons.notifications_paused_outlined,
                label: 'Requests paused',
                detail: 'Go online to check nearby demo requests. Leaving this screen pauses the list.',
              ),
          ],
        ],
      ),
    );
  }
}
