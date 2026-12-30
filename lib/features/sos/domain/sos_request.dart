import '../../map/domain/location_reading.dart';

enum EmergencyType {
  medical('Medical emergency'),
  accident('Road accident'),
  fire('Fire emergency'),
  safety('Personal safety'),
  other('Other emergency');

  const EmergencyType(this.label);
  final String label;
}

/// A receipt for an open request, not a claim that anyone has been notified.
class SosReceipt {
  const SosReceipt(this.id, this.type);
  final String id;
  final EmergencyType type;
}

class SosFailure implements Exception {
  const SosFailure(this.message);
  final String message;
}

abstract interface class SosRepository {
  Stream<SosUpdate?> watch(String id);
  Future<SosReceipt?> current(String uid);
  Future<SosReceipt> create(
    String uid,
    EmergencyType type,
    LocationReading fix,
  );
  Future<void> cancel(String uid, String id);
}

enum SosStage { pending, accepted, resolved, cancelled }

class SosUpdate {
  const SosUpdate(
    this.stage, {
    this.responderName,
    this.shared = true,
    this.createdAt,
  });
  final SosStage stage;
  final String? responderName;
  final bool shared;
  final DateTime? createdAt;
  bool get closed => stage == SosStage.resolved || stage == SosStage.cancelled;
}

// One area spans 0.02 degrees. The coarse grid is for discovery, not a distance guarantee.
int areaFor(LocationReading fix) {
  final row = ((fix.latitude! + 90) * 50).floor().clamp(0, 8999);
  final column = ((fix.longitude! + 180) * 50).floor().clamp(0, 17999);
  return row * 18000 + column;
}

List<int> nearbyAreas(int area) {
  final row = area ~/ 18000;
  final column = area % 18000;
  return [
    for (var r = row - 1; r <= row + 1; r++)
      if (r >= 0 && r < 9000)
        for (var c = column - 1; c <= column + 1; c++) r * 18000 + (c % 18000),
  ];
}

const offerLifetime = Duration(minutes: 30);
