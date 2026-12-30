import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/brand/brand.dart';
import '../../auth/presentation/user_profile_controller.dart';
import '../../map/presentation/location_controller.dart';
import '../../safety/common.dart';
import '../../safety/records.dart';
import '../../sos/domain/sos_request.dart';
import '../../sos/presentation/widgets/request_panels.dart';

class IncidentsScreen extends ConsumerStatefulWidget {
  const IncidentsScreen({super.key});
  @override
  ConsumerState<IncidentsScreen> createState() => _Reports();
}

class _Reports extends ConsumerState<IncidentsScreen> {
  String chosen = 'closure';
  int? area;
  bool busy = false;
  String? message;
  Future<void> locate() async {
    setState(() => busy = true);
    await ref.read(locationProvider.notifier).locate();
    if (!mounted) return;
    final fix = ref.read(locationProvider);
    setState(() {
      busy = false;
      area = fix.validAt(DateTime.now()) ? areaFor(fix) : null;
      message = area == null
          ? 'Enable GPS and allow location in the Map tab.'
          : null;
    });
  }

  Future<void> post(String uid, String? previous, bool remove) async {
    final local = area;
    if (local == null || busy) return;
    if (!remove &&
        !await confirmAction(
          context,
          'Post this report?',
          '${reportKinds[chosen]}. Signed-in members can see the type, approximate area and time. Any previous report of yours will be replaced.',
          'Post',
        )) {
      return;
    }
    if (!mounted || ref.read(accountIdProvider) != uid) return;
    setState(() => busy = true);
    try {
      final db = ref.read(firestoreProvider),
          reports = db.collection('community_reports');
      final doc = reports.doc();
      await db.runTransaction<void>((tx) async {
        final owner = db.collection('report_keys').doc(uid);
        final old = (await tx.get(owner)).data()?['id'] as String?;
        if (old != previous) throw StateError('Changed');
        if (old != null && (await tx.get(reports.doc(old))).exists) {
          tx.delete(reports.doc(old));
        }
        if (!remove) {
          tx.set(doc, {
            'area': local,
            'kind': chosen,
            'createdAt': FieldValue.serverTimestamp(),
          });
          tx.set(owner, {'id': doc.id});
        }
      });
      message = remove ? 'Your report was removed.' : 'Report posted.';
    } catch (_) {
      message = 'Could not confirm. Check your connection and Step 7 rules.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(accountIdProvider);
    final key = (path: 'community_reports', area: area, uid: uid);
    final items = area == null ? null : ref.watch(rowsProvider(key));
    final mine = area == null
        ? null
        : ref.watch(myRecordProvider('report_keys'));
    final id = mine?.asData?.value?['id'] as String?;
    final recent = items?.asData?.value
        ?.where((r) => DateTime.now().difference(dateOf(r)).inHours < 24)
        .toList();
    return PageFrame('Community reports', [
      const Note(
        'Unverified reports from nearby members in the past 24 hours. Use SOS separately for demo requests.',
      ),
      OutlinedButton.icon(
        onPressed: busy ? null : locate,
        icon: const Icon(Icons.my_location),
        label: Text(area == null ? 'Find nearby reports' : 'Refresh area'),
      ),
      if (message != null) Note(message!),
      if (area != null) ...[
        BoxCard([
          const TitleLine('Report a local issue'),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: chosen,
            items: [
              for (final e in reportKinds.entries)
                DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: busy ? null : (v) => setState(() => chosen = v!),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: busy || mine?.asData == null
                ? null
                : () => post(uid, id, false),
            child: const Text('Review report'),
          ),
        ]),
        const TitleLine('Near you'),
        if (items?.hasError == true)
          const Note('Check your connection and Step 7 rules.')
        else if (recent == null)
          const Text('Checking nearby reports…')
        else if (recent.isEmpty)
          const Text('No reports in this area yet.')
        else
          for (final r in recent)
            RequestPanel(
              child: ListTile(
                leading: Icon(
                  Icons.campaign_outlined,
                  color: context.linkColor,
                ),
                title: Text(reportKinds[r.data['kind']] ?? 'Report'),
                subtitle: Text(
                  '${r.id == id ? "Your report" : "Nearby"} • ${clockLabel(dateOf(r))}',
                ),
                trailing: r.id == id
                    ? IconButton(
                        tooltip: 'Delete my report',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: busy ? null : () => post(uid, id, true),
                      )
                    : null,
              ),
            ),
      ],
    ]);
  }
}
