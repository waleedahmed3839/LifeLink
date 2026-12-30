import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../auth/presentation/user_profile_controller.dart';
import '../../map/domain/location_reading.dart';
import '../../sos/domain/sos_request.dart';
import '../domain/response.dart';

final responderRepositoryProvider = Provider<ResponderRepository>(
  (ref) => FirestoreResponderRepository(ref.watch(firestoreProvider)),
);
final dutyProvider = StreamProvider.autoDispose.family<Duty?, String>(
  (ref, uid) => ref.watch(responderRepositoryProvider).duty(uid),
);
final assignedPinProvider = StreamProvider.autoDispose
    .family<Assignment?, ({String id, String uid})>(
      (ref, key) =>
          ref.watch(responderRepositoryProvider).follow(key.id, key.uid),
    );
typedef NearbyQuery = ({String uid, int area});
final offersProvider = StreamProvider.autoDispose
    .family<List<Offer>?, NearbyQuery>(
      (ref, query) =>
          ref.watch(responderRepositoryProvider).requests(query.area),
    );

class FirestoreResponderRepository implements ResponderRepository {
  const FirestoreResponderRepository(this.db);
  final FirebaseFirestore db;
  CollectionReference<Map<String, dynamic>> get _alerts =>
      db.collection(AppConstants.sosAlertsCollection);
  CollectionReference<Map<String, dynamic>> get _queue =>
      db.collection('sos_queue');
  DocumentReference<Map<String, dynamic>> _job(String uid) =>
      db.collection('sos_jobs').doc(uid);

  static const _changed = SosFailure(
    'This request is no longer available. Refresh to check your assignment.',
  );
  static const _limit = Duration(seconds: 15);

  @override
  Stream<Assignment?> follow(String id, String uid) => _alerts
      .doc(id)
      .snapshots(includeMetadataChanges: true)
      .where((doc) => !doc.metadata.hasPendingWrites)
      .map((doc) {
        final d = doc.data();
        if (doc.metadata.isFromCache ||
            d == null ||
            d['responderUid'] != uid ||
            d['status'] != 'accepted') {
          return null;
        }
        final p = d['location'] as GeoPoint;
        return Assignment(
          id,
          EmergencyType.values.byName(d['category'] as String),
          LocationReading.fix(
            lat: p.latitude,
            lng: p.longitude,
            time: (d['measuredAt'] as Timestamp).toDate(),
          ),
        );
      });
  @override
  Stream<Duty?> duty(String uid) =>
      _job(uid)
          .snapshots(includeMetadataChanges: true)
          .where((job) => !job.metadata.hasPendingWrites)
          .asyncMap((job) async {
            if (job.metadata.isFromCache) return null;
            if (!job.exists) return const Duty(null);
            final id = job.get('requestId') as String;
            // A server read is permitted only after the assignment commits.
            final doc = await _alerts
                .doc(id)
                .get(const GetOptions(source: Source.server))
                .timeout(_limit);
            final data = doc.data();
            if (doc.metadata.isFromCache ||
                data == null ||
                data['responderUid'] != uid ||
                data['status'] != 'accepted') {
              throw _changed;
            }
            final point = data['location'] as GeoPoint;
            return Duty(
              Assignment(
                id,
                EmergencyType.values.byName(data['category'] as String),
                LocationReading.fix(
                  lat: point.latitude,
                  lng: point.longitude,
                  time: (data['measuredAt'] as Timestamp).toDate(),
                ),
              ),
            );
          });

  @override
  Stream<List<Offer>?> requests(int area) => _queue
      .where('area', whereIn: nearbyAreas(area))
      .limit(50)
      .snapshots(includeMetadataChanges: true)
      .where((s) => !s.metadata.hasPendingWrites)
      .map((s) {
        if (s.metadata.isFromCache) return null;
        return s.docs
            .map(
              (doc) => Offer(
                doc.id,
                EmergencyType.values.byName(doc.get('category') as String),
                doc.get('area') as int,
                (doc.get('createdAt') as Timestamp).toDate(),
              ),
            )
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      });

  @override
  Future<void> accept(String uid, String displayName, String id) =>
      db.runTransaction<void>(
        (tx) async {
          final job = _job(uid);
          final offer = _queue.doc(id);
          if ((await tx.get(job)).exists) {
            throw const SosFailure('Finish your existing assignment first.');
          }
          final doc = await tx.get(offer);
          if (!doc.exists ||
              !DateTime.now().isBefore(
                (doc.get('createdAt') as Timestamp).toDate().add(offerLifetime),
              )) {
            throw _changed;
          }
          final now = FieldValue.serverTimestamp();
          tx.update(_alerts.doc(id), {
            'status': 'accepted',
            'responderUid': uid,
            'responderName': displayName,
            'acceptedAt': now,
            'updatedAt': now,
          });
          tx.delete(offer);
          tx.set(job, {'requestId': id});
        },
        timeout: _limit,
        maxAttempts: 3,
      );

  @override
  Future<void> resolve(String uid, String id) => db.runTransaction<void>(
    (tx) async {
      final alert = _alerts.doc(id);
      final data = (await tx.get(alert)).data();
      if (data == null ||
          data['status'] != 'accepted' ||
          data['responderUid'] != uid) {
        throw _changed;
      }
      tx.update(alert, {
        'status': 'resolved',
        'updatedAt': FieldValue.serverTimestamp(),
        'location': FieldValue.delete(),
        'measuredAt': FieldValue.delete(),
      });
      tx.delete(db.collection('sos_active').doc(data['ownerUid'] as String));
      tx.delete(_job(uid));
    },
    timeout: _limit,
    maxAttempts: 3,
  );
}
