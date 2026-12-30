import 'package:lifelink/features/map/domain/location_reading.dart';
import 'package:lifelink/features/responder/domain/response.dart';
import 'package:lifelink/features/sos/domain/sos_request.dart';

class TestResponderRepository implements ResponderRepository {
  Assignment? job;
  int accepts = 0;
  int resolves = 0;
  int listens = 0;
  bool offline = false;
  bool unavailable = false;
  Stream<Duty?>? updates;
  String? acceptedBy;

  @override
  Stream<Assignment?> follow(String id, String uid) => Stream.value(job);
  @override
  Stream<Duty?> duty(String uid) =>
      updates ?? Stream.value(offline ? null : Duty(job));

  @override
  Stream<List<Offer>?> requests(int area) {
    listens++;
    final now = DateTime.now();
    return Stream.value([
      Offer(
        'a',
        EmergencyType.accident,
        area,
        now.subtract(const Duration(minutes: 2)),
      ),
      Offer(
        'b',
        EmergencyType.medical,
        area + 1,
        now.subtract(const Duration(minutes: 7)),
      ),
      Offer('stale', EmergencyType.fire, area, now.subtract(offerLifetime)),
    ]);
  }

  @override
  Future<void> accept(String uid, String displayName, String id) async {
    if (unavailable) {
      throw const SosFailure('This request is no longer available.');
    }
    accepts++;
    acceptedBy = displayName;
    job = Assignment(
      id,
      id == 'a' ? EmergencyType.accident : EmergencyType.medical,
      LocationReading.fix(
        lat: 31.0,
        lng: 73.0,
        time: DateTime(2026, 12, 30, 9, 31, 42),
      ),
    );
  }

  @override
  Future<void> resolve(String uid, String id) async {
    if (job?.id != id) throw const SosFailure('Changed');
    resolves++;
    job = null;
  }
}
