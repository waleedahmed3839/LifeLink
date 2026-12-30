import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/presentation/user_profile_controller.dart';
import '../map/domain/location_reading.dart';
import '../map/presentation/location_controller.dart';
import 'common.dart';

typedef PinWriter = Future<void> Function(
  String id,
  String uid,
  LocationReading fix,
  bool Function() valid,
);
final pinWriterProvider = Provider<PinWriter>((ref) {
  final db = ref.watch(firestoreProvider);
  return (id, uid, fix, valid) async {
    final doc = db.collection('sos_alerts').doc(id);
    await db.runTransaction<void>(
      (tx) async {
        final current = (await tx.get(doc)).data();
        if (!valid() ||
            current == null ||
            current['status'] != 'accepted' ||
            current['ownerUid'] != uid ||
            !fix.validAt(DateTime.now())) {
          throw StateError('Inactive request');
        }
        if (fix.measuredAt!.isAfter(
          (current['measuredAt'] as Timestamp).toDate(),
        )) {
          tx.update(doc, {
            'location': GeoPoint(fix.latitude!, fix.longitude!),
            'measuredAt': Timestamp.fromDate(fix.measuredAt!),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          throw StateError('Waiting for a new position');
        }
      },
      timeout: const Duration(seconds: 12),
      maxAttempts: 2,
    );
  };
});

class LivePin extends ConsumerStatefulWidget {
  const LivePin({required this.id, super.key});
  final String id;
  @override
  ConsumerState<LivePin> createState() => _PinState();
}

class _PinState extends ConsumerState<LivePin> with WidgetsBindingObserver {
  Timer? timer;
  int generation = 0;
  bool sharing = false, reading = false;
  String? message;
  late final String uid;
  @override
  void initState() {
    super.initState();
    uid = ref.read(accountIdProvider);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    generation++;
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && sharing) stop();
  }

  void stop() {
    generation++;
    timer?.cancel();
    setState(() {
      sharing = false;
      reading = false;
      message = 'Updates stopped. The last saved position stays until cancellation or resolution.';
    });
  }

  bool active(int n) =>
      mounted &&
      generation == n &&
      sharing &&
      ref.read(accountIdProvider) == uid &&
      ModalRoute.of(context)?.isCurrent == true &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  Future<void> send() async {
    if (reading || !sharing) return;
    final n = generation;
    if (!active(n)) {
      stop();
      return;
    }
    setState(() => reading = true);
    try {
      final fix = await ref.read(deviceLocationProvider).read();
      if (!active(n)) return;
      if (!fix.validAt(DateTime.now())) throw StateError('GPS unavailable');
      await ref.read(pinWriterProvider)(widget.id, uid, fix, () => active(n));
      if (mounted && active(n)) {
        message =
            'Position updated • ${TimeOfDay.fromDateTime(fix.measuredAt!).format(context)}';
      }
    } catch (_) {
      if (mounted && active(n)) {
        message =
            'No fresh position confirmed. Check GPS and internet. Retrying…';
      }
    } finally {
      if (mounted && n == generation) setState(() => reading = false);
    }
  }

  @override
  Widget build(BuildContext context) => BoxCard([
    const TitleLine('Live location'),
    const SizedBox(height: 9),
    Note(
      message ?? 'Update your position for the assigned responder every 12 seconds while this screen is open. The latest pin replaces the previous one.',
    ),
    const SizedBox(height: 12),
    FilledButton.icon(
      icon: Icon(
        sharing ? Icons.stop_circle_outlined : Icons.share_location_rounded,
      ),
      label: Text(sharing ? 'Stop sharing' : 'Share live location'),
      onPressed: () {
        if (sharing) {
          stop();
          return;
        }
        setState(() {
          sharing = true;
          message = 'Getting a fresh position…';
        });
        send();
        timer = Timer.periodic(const Duration(seconds: 12), (_) => send());
      },
    ),
  ]);
}
