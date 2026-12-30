import '../../map/domain/location_reading.dart';
import '../../sos/domain/sos_request.dart';

class Offer {
  const Offer(this.id, this.type, this.area, this.createdAt);
  final String id;
  final EmergencyType type;
  final int area;
  final DateTime createdAt;

  bool openAt(DateTime now) => now.isBefore(createdAt.add(offerLifetime));
}

class Assignment {
  const Assignment(this.id, this.type, this.location);
  final String id;
  final EmergencyType type;
  final LocationReading location;
}

// A null stream value is offline, while Duty(null) is a confirmed idle account.
class Duty {
  const Duty(this.current);
  final Assignment? current;
}

abstract interface class ResponderRepository {
  Stream<Assignment?> follow(String id, String uid);
  Stream<Duty?> duty(String uid);
  Stream<List<Offer>?> requests(int area);
  Future<void> accept(String uid, String displayName, String id);
  Future<void> resolve(String uid, String id);
}
