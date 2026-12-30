/// A single foreground fix. It never starts a tracking stream or writes to disk.
enum FixStatus {
  idle,
  locating,
  ready,
  off,
  denied,
  blocked,
  unavailable,
  expired,
}

class LocationReading {
  const LocationReading(this.status)
    : latitude = null,
      longitude = null,
      measuredAt = null;
  const LocationReading.fix({
    required double lat,
    required double lng,
    required DateTime time,
  }) : status = FixStatus.ready,
       latitude = lat,
       longitude = lng,
       measuredAt = time;

  static const lifetime = Duration(minutes: 2);
  final FixStatus status;
  final double? latitude;
  final double? longitude;
  final DateTime? measuredAt;

  bool validAt(DateTime now) {
    if (status != FixStatus.ready || measuredAt == null) return false;
    final age = now.difference(measuredAt!);
    return age >= const Duration(seconds: -5) &&
        age < lifetime &&
        latitude!.abs() <= 90 &&
        longitude!.abs() <= 180;
  }

  String get coordinates =>
      '${latitude!.toStringAsFixed(5)}, ${longitude!.toStringAsFixed(5)}';

  Uri get mapsLink => Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': coordinates.replaceAll(' ', ''),
  });

  String get label => switch (status) {
    FixStatus.idle => 'Use my location',
    FixStatus.locating => 'Finding location…',
    FixStatus.ready => 'Location ready',
    FixStatus.off => 'Turn on location',
    FixStatus.denied => 'Allow location',
    FixStatus.blocked => 'Location settings',
    FixStatus.unavailable => 'Retry location',
    FixStatus.expired => 'Refresh location',
  };
}
