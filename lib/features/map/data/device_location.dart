import 'package:geolocator/geolocator.dart';

import '../domain/location_reading.dart';

class DeviceLocation {
  const DeviceLocation();

  Future<LocationReading> read() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const LocationReading(FixStatus.off);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      return const LocationReading(FixStatus.blocked);
    }
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      return const LocationReading(FixStatus.denied);
    }
    final point = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return LocationReading.fix(
      lat: point.latitude,
      lng: point.longitude,
      time: point.timestamp,
    );
  }

  Future<bool> openSettings(FixStatus status) => status == FixStatus.off
      ? Geolocator.openLocationSettings()
      : Geolocator.openAppSettings();
}
