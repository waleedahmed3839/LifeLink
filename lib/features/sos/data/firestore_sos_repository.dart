import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../auth/presentation/user_profile_controller.dart';
import '../../map/domain/location_reading.dart';
import '../domain/sos_request.dart';

final sosRepositoryProvider = Provider<SosRepository>(
  (ref) => FirestoreSosRepository(ref.watch(firestoreProvider)),
);

final sosUpdateProvider = StreamProvider.autoDispose.family<SosUpdate?, String>(
  (ref, id) => ref.watch(sosRepositoryProvider).watch(id),
);

class FirestoreSosRepository implements SosRepository {
  const FirestoreSosRepository(this.db);
  final FirebaseFirestore db;

  DocumentReference<Map<String, dynamic>> _active(String uid) =>
      db.collection('sos_active').doc(uid);
  CollectionReference<Map<String, dynamic>> get _alerts =>
      db.collection(AppConstants.sosAlertsCollection);

  SosReceipt? _receipt(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) return null;
    final id = data['requestId'];
    final type = EmergencyType.values.asNameMap()[data['category']];
    if (id is! String ||
        !RegExp(r'^[a-zA-Z0-9]{20}$').hasMatch(id) ||
        type == null) {
      throw const SosFailure(
        'Could not read this request. Check your account.',
      );
    }
    return SosReceipt(id, type);
  }

  Future<T> _check<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied' || e.code == 'unauthenticated') {
        throw const SosFailure(
          'SOS access denied. Check email verification and Firestore rules.',
        );
      }
      throw const SosFailure(
        'Server confirmation unavailable. Check your connection and retry.',
      );
    } on TimeoutException {
      throw const SosFailure(
        'No server confirmation yet. Refresh before trying again.',
      );
    }
  }

  @override
  Stream<SosUpdate?> watch(String id) => _alerts
      .doc(id)
      .snapshots(includeMetadataChanges: true)
      .where((doc) => !doc.metadata.hasPendingWrites)
      .map((doc) {
        final data = doc.data();
        if (doc.metadata.isFromCache || data == null) return null;
        return SosUpdate(
          SosStage.values.byName(data['status'] as String),
          responderName: data['responderName'] as String?,
          shared: data['share'] == 'nearby',
          createdAt: (data['createdAt'] as Timestamp).toDate(),
        );
      });

  @override
  Future<SosReceipt?> current(String uid) => _check(() async {
    final doc = await _active(uid)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 10));
    return _receipt(doc);
  });

  @override
  Future<SosReceipt> create(
    String uid,
    EmergencyType type,
    LocationReading fix,
  ) {
    final alert = _alerts.doc();
    final active = _active(uid);
    // The user-specific document serializes taps, retries and concurrent devices.
    // Transactions need the server and cannot queue a new SOS while offline.
    return _check(
      () => db.runTransaction<SosReceipt>(
        (tx) async {
          final existing = _receipt(await tx.get(active));
          if (existing != null) return existing;
          if (!fix.validAt(DateTime.now())) {
            throw const SosFailure(
              'Location expired. Get a new position and retry.',
            );
          }
          final now = FieldValue.serverTimestamp();
          tx.set(alert, {
            'ownerUid': uid,
            'category': type.name,
            'status': 'pending',
            'share': 'nearby',
            'location': GeoPoint(fix.latitude!, fix.longitude!),
            'measuredAt': Timestamp.fromDate(fix.measuredAt!),
            'createdAt': now,
            'updatedAt': now,
          });
          tx.set(active, {
            'requestId': alert.id,
            'category': type.name,
            'createdAt': now,
          });
          tx.set(db.collection('sos_queue').doc(alert.id), {
            'area': areaFor(fix),
            'category': type.name,
            'createdAt': now,
          });
          return SosReceipt(alert.id, type);
        },
        timeout: const Duration(seconds: 15),
        maxAttempts: 3,
      ),
    );
  }

  @override
  Future<void> cancel(String uid, String id) => _check(
    () => db.runTransaction<void>(
      (tx) async {
        final active = _active(uid);
        final existing = _receipt(await tx.get(active));
        if (existing?.id != id) {
          throw const SosFailure(
            'Request changed. Refresh to check your current request.',
          );
        }
        final data = (await tx.get(_alerts.doc(id))).data();
        if (data == null) {
          throw const SosFailure('Refresh to check the request.');
        }
        if (data['status'] == 'accepted') {
          tx.delete(
            db.collection('sos_jobs').doc(data['responderUid'] as String),
          );
        } else if (data['share'] == 'nearby') {
          tx.delete(db.collection('sos_queue').doc(id));
        }
        tx.update(_alerts.doc(id), {
          'status': 'cancelled',
          'location': FieldValue.delete(),
          'measuredAt': FieldValue.delete(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        tx.delete(active);
      },
      timeout: const Duration(seconds: 15),
      maxAttempts: 3,
    ),
  );
}
