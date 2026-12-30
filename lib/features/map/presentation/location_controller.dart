import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_controller.dart';
import '../data/device_location.dart';
import '../domain/location_reading.dart';

final deviceLocationProvider = Provider((ref) => const DeviceLocation());
final locationProvider = NotifierProvider<LocationController, LocationReading>(
  LocationController.new,
);

class LocationController extends Notifier<LocationReading> {
  Timer? _expiry;
  int _generation = 0;

  @override
  LocationReading build() {
    ref.watch(authStateProvider.select((u) => u.asData?.value?.uid));
    ref.onDispose(() {
      _generation++;
      _expiry?.cancel();
    });
    return const LocationReading(FixStatus.idle);
  }

  Future<void> locate() async {
    if (state.status == FixStatus.locating) return;
    final generation = ++_generation;
    _expiry?.cancel();
    state = const LocationReading(FixStatus.locating);
    try {
      final fix = await ref.read(deviceLocationProvider).read();
      if (!ref.mounted || generation != _generation) return;
      final now = DateTime.now();
      if (fix.status != FixStatus.ready) {
        state = fix;
      } else if (!fix.validAt(now)) {
        state = const LocationReading(FixStatus.expired);
      } else {
        state = fix;
        _expiry = Timer(
          fix.measuredAt!.add(LocationReading.lifetime).difference(now),
          clear,
        );
      }
    } catch (_) {
      if (ref.mounted && generation == _generation) {
        state = const LocationReading(FixStatus.unavailable);
      }
    }
  }

  void clear() {
    _generation++;
    _expiry?.cancel();
    state = const LocationReading(FixStatus.expired);
  }
}
