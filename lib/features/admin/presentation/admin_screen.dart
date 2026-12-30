import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/brand/brand.dart';
import '../../auth/domain/auth_user.dart';
import '../../auth/presentation/user_profile_controller.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../safety/common.dart';
import '../../safety/records.dart';
import '../../sos/domain/sos_request.dart';
import '../../sos/presentation/widgets/request_panels.dart';

class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});
  Future<void> review(
    BuildContext context,
    WidgetRef ref,
    RowData row,
    bool allow,
  ) async {
    final action = allow ? 'Approve' : 'Decline';
    if (!await confirmAction(
          context,
          '$action ${row.data['name']}?',
          allow
              ? 'Only approve a trusted test account you have verified. This grants access to incoming requests and the exact positions of accepted requests.'
              : 'This account will remain a regular user.',
          action,
        ) ||
        !context.mounted) {
      return;
    }
    final db = ref.read(firestoreProvider);
    try {
      final batch = db.batch();
      final now = FieldValue.serverTimestamp();
      batch.update(db.collection('responder_applications').doc(row.id), {
        'state': allow ? 'approved' : 'declined',
        'reviewedAt': now,
      });
      if (allow) {
        batch.update(db.collection('users').doc(row.id), {
          'role': 'responder',
          'updatedAt': now,
        });
      }
      await batch.commit().timeout(const Duration(seconds: 12));
      if (context.mounted) {
        toast(context, allow ? 'Responder approved.' : 'Request declined.');
      }
    } catch (_) {
      if (context.mounted) {
        toast(context, 'Review was not confirmed. Refresh to check.');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).asData?.value;
    final id = ref.watch(accountIdProvider);
    if (profile?.uid != id ||
        profile?.role != UserRole.admin ||
        ref.watch(authStateProvider).asData?.value?.emailVerified != true) {
      return const PageFrame('Admin', [
        Note('Administrator access is required.'),
      ]);
    }
    AsyncValue<List<RowData>?> rows(String path) =>
        ref.watch(rowsProvider((path: path, area: null, uid: id)));
    final queue = rows('sos_queue'),
        forms = rows('responder_applications'),
        reports = rows('community_reports');
    final now = ref.watch(displayNowProvider)();
    final open = queue.asData?.value
        ?.where((r) => dateOf(r).add(offerLifetime).isAfter(now))
        .toList();
    final applications = forms.asData?.value;
    final posts = reports.asData?.value;
    return PageFrame('Admin dashboard', [
      const Note(
        'Demo oversight • Up to 50 entries per list. No private SOS coordinates are shown.',
      ),
      if ([queue, forms, reports].any((s) => s.hasError))
        const Note(
          'Could not load all records. Check the role and Step 7 rules.',
        ),
      Material(
        color: midnight,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              for (final v in [
                ('Pending', open?.length),
                ('Applications', applications?.length),
                ('Reports', posts?.length),
              ])
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        '${v.$2 ?? "–"}',
                        style: type(
                          30,
                          color: Colors.white,
                          weight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        v.$1,
                        textAlign: TextAlign.center,
                        style: type(13, color: Colors.white),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      const TitleLine('Responder applications'),
      if (applications?.isEmpty == true)
        const Text('No applications to review.'),
      for (final item in applications ?? <RowData>[])
        BoxCard([
          Text(
            item.data['name'],
            style: type(18, weight: FontWeight.w500, color: context.ink),
          ),
          Text(item.data['email']),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: () => review(context, ref, item, false),
                child: const Text('Decline'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(116, 48)),
                onPressed: () => review(context, ref, item, true),
                child: const Text('Approve'),
              ),
            ],
          ),
        ]),
      const TitleLine('Pending SOS'),
      if (open?.isEmpty == true) const Text('No open offers.'),
      for (final item in open ?? <RowData>[])
        RequestPanel(
          child: ListTile(
            leading: Icon(Icons.sos_rounded, color: context.linkColor),
            title: Text(
              EmergencyType.values.byName(item.data['category']).label,
            ),
            subtitle: Text(clockLabel(dateOf(item))),
          ),
        ),
      const TitleLine('Community reports'),
      if (posts?.isEmpty == true) const Text('No reports.'),
      for (final item in posts ?? <RowData>[])
        RequestPanel(
          child: ListTile(
            title: Text(reportKinds[item.data['kind']] ?? 'Report'),
            subtitle: Text(clockLabel(dateOf(item))),
            trailing: IconButton(
              tooltip: 'Remove report',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (!await confirmAction(
                      context,
                      'Remove this report?',
                      'This removes it from the community list.',
                      'Remove',
                    ) ||
                    !context.mounted) {
                  return;
                }
                try {
                  await ref
                      .read(firestoreProvider)
                      .collection('community_reports')
                      .doc(item.id)
                      .delete();
                } catch (_) {
                  if (context.mounted) {
                    toast(context, 'Could not remove report.');
                  }
                }
              },
            ),
          ),
        ),
    ]);
  }
}

class ApplicationPage extends ConsumerWidget {
  const ApplicationPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(accountIdProvider);
    final profile = ref.watch(userProfileProvider).asData?.value;
    if (uid.isEmpty || profile == null || profile.uid != uid) {
      return const PageFrame('Responder access', [
        Note('Sign in to continue.'),
      ]);
    }
    final form = ref.watch(myRecordProvider('responder_applications'));
    final state = form.asData?.value?['state'];
    final active = profile.role == UserRole.responder;
    return PageFrame('Responder access', [
      const Note(
        'An administrator reviews each application. This demo role is for trusted participants only.',
      ),
      if (form.hasError)
        const Note('Check the Step 7 rules and your connection.')
      else if (form.isLoading)
        const Text('Checking status…')
      else if (active || state == 'approved')
        const TitleLine('Access approved')
      else if (state == null) ...[
        BoxCard([
          const TitleLine('Apply as a responder'),
          const SizedBox(height: 10),
          Text(profile.displayName),
          Text(profile.email),
          const SizedBox(height: 12),
          const Text(
            'The administrator will see this name and email address. You can withdraw before approval.',
          ),
        ]),
        FilledButton(
          onPressed: () async {
            try {
              await ref
                  .read(firestoreProvider)
                  .collection('responder_applications')
                  .doc(uid)
                  .set({
                    'state': 'pending',
                    'name': profile.displayName,
                    'email': profile.email,
                    'createdAt': FieldValue.serverTimestamp(),
                  });
            } catch (_) {
              if (context.mounted) {
                toast(
                  context,
                  'Could not submit. Check your account and rules.',
                );
              }
            }
          },
          child: const Text('Send application'),
        ),
      ] else ...[
        TitleLine(
          state == 'pending' ? 'Waiting for review' : 'Application declined',
        ),
        OutlinedButton(
          onPressed: () async {
            try {
              await ref
                  .read(firestoreProvider)
                  .collection('responder_applications')
                  .doc(uid)
                  .delete();
            } catch (_) {
              if (context.mounted) {
                toast(context, 'Could not remove the application.');
              }
            }
          },
          child: Text(state == 'pending' ? 'Withdraw application' : 'Dismiss'),
        ),
      ],
    ]);
  }
}
