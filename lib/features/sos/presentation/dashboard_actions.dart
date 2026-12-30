import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../auth/presentation/auth_controller.dart';
import '../../contacts/domain/contact_validators.dart';
import '../../map/domain/location_reading.dart';

enum DashboardAction {
  sos('SOS draft opened'),
  community('Community draft opened'),
  map('Map opened');

  const DashboardAction(this.label);
  final String label;
}

/// Only the kind of hand-off and its time are kept, for this login session.
/// The OS does not tell LifeLink whether the user actually sent an SMS.
typedef Activity = ({DashboardAction kind, DateTime time});
typedef OpenExternal = Future<bool> Function(Uri uri);

final openExternalProvider = Provider<OpenExternal>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

final activitiesProvider = NotifierProvider<SessionActivity, List<Activity>>(
  SessionActivity.new,
);

class SessionActivity extends Notifier<List<Activity>> {
  @override
  List<Activity> build() {
    ref.watch(authStateProvider.select((u) => u.asData?.value?.uid));
    return const [];
  }

  void clear() => state = const [];

  Future<bool> open(Uri uri, DashboardAction action) async {
    final uid = ref.read(authStateProvider).asData?.value?.uid;
    if (uid == null) return false;
    try {
      final opened = await ref.read(openExternalProvider)(uri);
      if (!ref.mounted ||
          !opened ||
          uid != ref.read(authStateProvider).asData?.value?.uid) {
        return false;
      }
      state = [(kind: action, time: DateTime.now()), ...state.take(49)];
      return true;
    } catch (_) {
      return false;
    }
  }
}

Uri? draftUri({
  required String phone,
  required String message,
  LocationReading? location,
}) {
  if (phone.isNotEmpty && ContactValidators.validatePhone(phone) != null) {
    return null;
  }
  final body = message.trim();
  if (body.isEmpty) return null;
  if (location != null && !location.validAt(DateTime.now())) return null;
  final text = location == null
      ? body
      : '$body\nMy location: ${location.mapsLink}';
  return Uri(
    scheme: 'sms',
    path: ContactValidators.normalizePhone(phone),
    query: 'body=${Uri.encodeComponent(text)}',
  );
}
