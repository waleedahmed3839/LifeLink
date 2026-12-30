import 'package:lifelink/features/map/data/device_location.dart';
import 'package:lifelink/features/map/domain/location_reading.dart';
import 'package:lifelink/features/sos/domain/sos_request.dart';

class TestPosition extends DeviceLocation {
  const TestPosition();

  @override
  Future<LocationReading> read() async =>
      LocationReading.fix(lat: 31.0001, lng: 73.0002, time: DateTime.now());
}

class TestSosRepository implements SosRepository {
  SosReceipt? open;
  String? user;
  int writes = 0;
  int cancelled = 0;
  bool offline = false;
  Stream<SosUpdate?>? events;
  @override
  Stream<SosUpdate?> watch(String id) =>
      events ?? Stream.value(const SosUpdate(SosStage.pending));

  @override
  Future<SosReceipt?> current(String uid) async {
    if (offline) throw const SosFailure('No server confirmation.');
    return uid == user ? open : null;
  }

  @override
  Future<SosReceipt> create(
    String uid,
    EmergencyType type,
    LocationReading fix,
  ) async {
    if (offline) throw const SosFailure('No server confirmation.');
    if (!fix.validAt(DateTime.now())) {
      throw const SosFailure('Invalid location');
    }
    if (open == null) {
      writes++;
      user = uid;
      open = SosReceipt('ExampleRequest000001', type);
    }
    return open!;
  }

  @override
  Future<void> cancel(String uid, String id) async {
    if (offline || uid != user || open?.id != id) {
      throw const SosFailure('Cancellation unconfirmed.');
    }
    cancelled++;
    open = null;
  }
}
