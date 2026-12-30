import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/theme_controller.dart';
import '../../../core/brand/brand.dart';
import '../map/domain/location_reading.dart';
import '../map/presentation/location_controller.dart';
import '../sos/presentation/widgets/help_sheet.dart';
import 'common.dart';

typedef CheckIn = ({int start, int end, bool journey});
final checkProvider = NotifierProvider<CheckController, CheckIn?>(
  CheckController.new,
);

class CheckController extends Notifier<CheckIn?> {
  @override
  CheckIn? build() {
    final uid = ref.watch(accountIdProvider);
    final saved = ref
        .watch(preferencesProvider)
        ?.getString('check.$uid')
        ?.split('|');
    if (saved == null || saved.length != 3) return null;
    final start = int.tryParse(saved[0]), end = int.tryParse(saved[1]);
    if (start == null || end == null || end <= start) return null;
    return (start: start, end: end, journey: saved.last == '1');
  }

  Future<bool> start(int minutes, bool journey) async {
    final uid = ref.read(accountIdProvider);
    final start = DateTime.now().millisecondsSinceEpoch;
    final end = start + minutes * 60000;
    final prefs = ref.read(preferencesProvider);
    if (uid.isEmpty || state != null) return false;
    final saved =
        await prefs?.setString(
          'check.$uid',
          '$start|$end|${journey ? 1 : 0}',
        ) ??
        true;
    if (!saved || !ref.mounted || uid != ref.read(accountIdProvider)) {
      return false;
    }
    state = (start: start, end: end, journey: journey);
    if (!ref.read(settingsProvider)['alerts']!) return false;
    return deviceAction('schedule', {'uid': uid, 'time': end});
  }

  Future<void> clear() async {
    final uid = ref.read(accountIdProvider);
    state = null;
    await ref.read(preferencesProvider)?.remove('check.$uid');
    await deviceAction('cancel', {'uid': uid});
  }
}

String countdown(int end, DateTime now) {
  final seconds = ((end - now.millisecondsSinceEpoch) / 1000).ceil().clamp(
    0,
    86400,
  );
  return '${(seconds ~/ 60).toString().padLeft(2, "0")}:${(seconds % 60).toString().padLeft(2, "0")}';
}

class SafetyBanner extends ConsumerStatefulWidget {
  const SafetyBanner({super.key});
  @override
  ConsumerState<SafetyBanner> createState() => _SafetyBannerState();
}

class _SafetyBannerState extends ConsumerState<SafetyBanner> {
  Timer? timer;
  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(checkProvider);
    timer?.cancel();
    if (active == null) return const SizedBox.shrink();
    final remaining = active.end - DateTime.now().millisecondsSinceEpoch;
    if (remaining > 0) {
      timer = Timer(Duration(milliseconds: remaining + 1), () {
        if (mounted) setState(() {});
      });
    }
    return Material(
      color: remaining <= 0 ? crimson : midnight,
      child: SafeArea(
        bottom: false,
        child: InkWell(
          onTap: () => context.push(AppRoutes.safety),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.timer_outlined, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    remaining <= 0
                        ? 'Check-in due • Tap to respond'
                        : 'Check-in at ${TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(active.end)).format(context)}',
                    style: type(
                      16,
                      color: Colors.white,
                      weight: FontWeight.w500,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PersonalPage extends ConsumerStatefulWidget {
  const PersonalPage({super.key});
  @override
  ConsumerState<PersonalPage> createState() => _PersonalState();
}

class _PersonalState extends ConsumerState<PersonalPage>
    with WidgetsBindingObserver {
  bool journey = false, busy = false, tracking = false;
  int minutes = 5;
  String? feedback;
  Timer? tick, track;
  LocationReading? last;
  double distance = 0;
  int points = 0, epoch = 0;
  bool fetching = false;
  late final String uid;
  @override
  void initState() {
    super.initState();
    uid = ref.read(accountIdProvider);
    WidgetsBinding.instance.addObserver(this);
    tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final a = ref.read(checkProvider);
      if (a != null) {
        if (tracking && a.end <= DateTime.now().millisecondsSinceEpoch) {
          stopTracking();
        }
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    tick?.cancel();
    stopTracking();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && tracking) {
      setState(stopTracking);
    }
  }

  void stopTracking() {
    epoch++;
    tracking = false;
    track?.cancel();
    last = null;
  }

  Future<void> sample() async {
    if (fetching || !tracking || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final generation = epoch;
    fetching = true;
    try {
      final fix = await ref.read(deviceLocationProvider).read();
      if (!mounted ||
          !tracking ||
          epoch != generation ||
          uid != ref.read(accountIdProvider)) {
        return;
      }
      if (!fix.validAt(DateTime.now())) {
        setState(() {
          stopTracking();
          feedback = 'GPS unavailable. Enable location and try again.';
        });
        return;
      }
      final previous = last;
      if (previous != null) {
        final meters = Geolocator.distanceBetween(
          previous.latitude!,
          previous.longitude!,
          fix.latitude!,
          fix.longitude!,
        );
        if (meters < 12) return;
        distance += meters;
      }
      setState(() {
        last = fix;
        points++;
      });
    } catch (_) {
      if (mounted) setState(stopTracking);
    } finally {
      fetching = false;
    }
  }

  void toggle() {
    if (tracking) {
      setState(stopTracking);
      return;
    }
    setState(() {
      tracking = true;
      feedback = null;
    });
    sample();
    track = Timer.periodic(const Duration(seconds: 12), (_) => sample());
  }

  Future<void> start() async {
    if (busy) return;
    setState(() => busy = true);
    if (ref.read(settingsProvider)['alerts'] != true &&
        await deviceAction('permission') &&
        mounted) {
      await ref.read(settingsProvider.notifier).change('alerts', true);
    }
    if (!mounted || uid != ref.read(accountIdProvider)) return;
    final scheduled = await ref
        .read(checkProvider.notifier)
        .start(minutes, journey);
    if (!mounted) return;
    setState(() {
      busy = false;
      feedback = scheduled
          ? 'Phone reminder scheduled. Android may delay it.'
          : 'Keep the app open for your check-in. Phone reminder unavailable.';
    });
  }

  Future<void> finish() async {
    stopTracking();
    await ref.read(checkProvider.notifier).clear();
    if (mounted) {
      setState(() {
        feedback = 'Checked in on this phone. No message was sent.';
        points = 0;
        distance = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(checkProvider);
    final now = ref.watch(displayNowProvider)();
    final expired = active != null && active.end <= now.millisecondsSinceEpoch;
    if (ref.watch(accountIdProvider) != uid) return const SizedBox.shrink();
    return PageFrame('Personal safety', [
      if (active == null) ...[
        const TitleLine('Plan a check-in'),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(
              value: false,
              label: Text('Timer'),
              icon: Icon(Icons.timer_outlined),
            ),
            ButtonSegment(
              value: true,
              label: Text('Journey'),
              icon: Icon(Icons.route_outlined),
            ),
          ],
          selected: {journey},
          onSelectionChanged: (v) => setState(() => journey = v.first),
        ),
        BoxCard([
          Text(
            journey ? 'When should you arrive?' : 'Remind me in',
            style: type(19, color: context.ink, weight: FontWeight.w500),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final m in [1, 5, 10, 15, 30, 60])
                ChoiceChip(
                  showCheckmark: false,
                  label: Text('$m min'),
                  selected: m == minutes,
                  onSelected: (_) => setState(() => minutes = m),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Check-in at ${TimeOfDay.fromDateTime(now.add(Duration(minutes: minutes))).format(context)}',
            style: type(16, color: context.secondaryInk),
          ),
        ]),
        Note(
          journey
              ? 'You can measure your walk on this screen and share a trip update manually. Only your check-in time is saved.'
              : 'Allow notifications for a phone reminder. A missed check-in does not send an SOS or text anyone.',
        ),
        FilledButton.icon(
          onPressed: busy ? null : start,
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(journey ? 'Start journey' : 'Start timer'),
        ),
      ] else ...[
        Material(
          color: midnight,
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                Text(
                  expired
                      ? 'Check-in due'
                      : active.journey
                      ? 'Journey check-in'
                      : 'Time remaining',
                  style: type(18, color: Colors.white),
                ),
                const SizedBox(height: 15),
                SizedBox.square(
                  dimension: 154,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: CircularProgressIndicator(
                          strokeWidth: 7,
                          value:
                              ((active.end - now.millisecondsSinceEpoch) /
                                      (active.end - active.start))
                                  .clamp(0, 1),
                          color: const Color(0xffff4256),
                          backgroundColor: const Color(0xff385069),
                        ),
                      ),
                      Text(
                        countdown(active.end, now),
                        style: type(
                          34,
                          tracking: -1,
                          color: Colors.white,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Due at ${TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(active.end)).format(context)}',
                  style: type(15, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
        FilledButton.icon(
          onPressed: finish,
          icon: const Icon(Icons.check_circle_outline),
          label: const Text('I’m safe • End check-in'),
        ),
        if (active.journey && !expired)
          BoxCard([
            const TitleLine('Journey progress'),
            const SizedBox(height: 10),
            Text(
              '${distance.round()} m  •  $points GPS readings',
              style: type(18, color: context.ink),
            ),
            const SizedBox(height: 8),
            const Note(
              'Approximate distance for this screen only. Positions stay on this phone. GPS pauses when you leave.',
            ),
            TextButton.icon(
              onPressed: toggle,
              icon: const Icon(Icons.route_outlined),
              label: Text(
                tracking ? 'Pause distance tracking' : 'Track walking distance',
              ),
            ),
          ]),
        OutlinedButton.icon(
          onPressed: () => openHelpSheet(
            context,
            urgent: false,
            initial:
                'LifeLink check-in. Please call me if I have not checked in by ${TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(active.end)).format(context)}.',
          ),
          icon: const Icon(Icons.sms_outlined),
          label: const Text('Text a trip update'),
        ),
        OutlinedButton(
          onPressed: () => context.push(AppRoutes.request),
          child: const Text('Open SOS'),
        ),
        const Note(
          'This is a personal reminder. It never contacts anyone automatically.',
        ),
      ],
      if (feedback != null) Note(feedback!),
      NextRow(
        Icons.contacts_outlined,
        'Manage contacts',
        () => context.replace(AppRoutes.contacts),
      ),
      NextRow(
        Icons.campaign_outlined,
        'Community reports',
        () => context.push(AppRoutes.incidents),
      ),
    ]);
  }
}
