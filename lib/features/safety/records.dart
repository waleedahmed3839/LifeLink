import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/presentation/user_profile_controller.dart';
import '../sos/domain/sos_request.dart';
import 'common.dart';

typedef RowData = ({String id, Map<String, dynamic> data});
typedef ListKey = ({String path, int? area, String uid});

final rowsProvider = StreamProvider.autoDispose.family<List<RowData>?, ListKey>(
  (ref, key) {
    final db = ref.watch(firestoreProvider);
    Query<Map<String, dynamic>> query = db.collection(key.path);
    if (key.path == 'sos_alerts') {
      query = query.where('ownerUid', isEqualTo: key.uid);
    }
    if (key.area != null) {
      query = query.where('area', whereIn: nearbyAreas(key.area!));
    }
    if (key.path == 'responder_applications') {
      query = query.where('state', isEqualTo: 'pending');
    }
    return query
        .limit(50)
        .snapshots(includeMetadataChanges: true)
        .where((snap) => !snap.metadata.hasPendingWrites)
        .map((snap) {
          if (snap.metadata.isFromCache) return null;
          final rows = snap.docs
              .map((d) => (id: d.id, data: d.data()))
              .where((r) => r.data['createdAt'] is Timestamp)
              .toList();
          rows.sort((a, b) => dateOf(b).compareTo(dateOf(a)));
          return rows;
        });
  },
);
DateTime dateOf(RowData r) => (r.data['createdAt'] as Timestamp).toDate();
final myRecordProvider = StreamProvider.autoDispose
    .family<Map<String, dynamic>?, String>((ref, path) {
      final id = ref.watch(accountIdProvider);
      return ref
          .watch(firestoreProvider)
          .collection(path)
          .doc(id)
          .snapshots()
          .map((s) => s.data());
    });
const reportKinds = {
  'closure': 'Road blocked',
  'flood': 'Water on road',
  'outage': 'Power outage',
  'hazard': 'Path hazard',
  'crowd': 'Heavy crowding',
};
