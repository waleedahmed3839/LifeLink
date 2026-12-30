import 'package:flutter_test/flutter_test.dart';
import 'package:lifelink/features/map/domain/location_reading.dart';
import 'package:lifelink/features/sos/presentation/dashboard_actions.dart';

void main() {
  test('Reject invalid phone numbers and empty messages', () {
    expect(draftUri(phone: '123', message: 'hello'), isNull);
    expect(draftUri(phone: '123456789?body=abc', message: 'hi'), isNull);
    expect(draftUri(phone: '', message: '   '), isNull);
  });

  test('An editable Unicode text remains one SMS query parameter', () {
    const message = 'مدد & help + 10%? #1\nPlease call me.';
    final uri = draftUri(phone: '+1 (202) 555-0145', message: message)!;
    expect(uri.path, '+12025550145');
    expect(uri.scheme, 'sms');
    expect(uri.queryParameters, {'body': message});
    expect(uri.hasFragment, isFalse);
  });

  test(
    'A draft cannot silently include a stale, invalid or missing position',
    () {
      final now = DateTime.now();
      for (final reading in [
        const LocationReading(FixStatus.denied),
        LocationReading.fix(lat: 91, lng: 4, time: now),
        LocationReading.fix(lat: 34, lng: 181, time: now),
        LocationReading.fix(
          lat: 34,
          lng: 20,
          time: now.subtract(LocationReading.lifetime),
        ),
        LocationReading.fix(
          lat: 34,
          lng: 20,
          time: now.add(const Duration(hours: 1)),
        ),
      ]) {
        expect(reading.validAt(now), isFalse);
        expect(draftUri(phone: '', message: 'hi', location: reading), isNull);
      }
    },
  );
}
