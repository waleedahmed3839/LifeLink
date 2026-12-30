import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/brand/brand.dart';
import '../../sos/presentation/dashboard_actions.dart';
import '../../sos/domain/sos_request.dart';
import '../../sos/presentation/widgets/request_panels.dart';
import '../../safety/common.dart';
import '../../safety/records.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(activitiesProvider);
    final uid = ref.watch(accountIdProvider);
    final query = (uid: uid, path: 'sos_alerts', area: null as int?);
    final records = ref.watch(rowsProvider(query));
    final rows = records.asData?.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'History',
          style: type(23, color: context.ink, weight: FontWeight.w500),
        ),
        actions: const [ThemeSwitch(), SizedBox(width: 12)],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              const TitleLine('My SOS requests'),
              const SizedBox(height: 12),
              if (records.hasError)
                NextRow(
                  Icons.refresh,
                  'Retry SOS history',
                  () => ref.invalidate(rowsProvider(query)),
                  detail: 'Check internet and Step 7 rules.',
                )
              else if (rows == null)
                const Note('Waiting for the server…')
              else if (rows.isEmpty)
                const Note('Your SOS requests will appear here.')
              else
                for (final r in rows.take(50)) ...[
                  RequestPanel(
                    child: ListTile(
                      leading: Icon(
                        emergencyIcon(
                          EmergencyType.values.byName(r.data['category']),
                        ),
                        color: context.linkColor,
                      ),
                      title: Text(
                        EmergencyType.values.byName(r.data['category']).label,
                      ),
                      subtitle: Text(
                        '${clockLabel(dateOf(r))}${r.data["responderName"] == null ? "" : "\n${r.data["responderName"]}"}',
                      ),
                      trailing: Text(
                        r.data['status'],
                        style: type(
                          14,
                          color:
                              ['pending', 'accepted'].contains(r.data['status'])
                              ? context.linkColor
                              : context.secondaryInk,
                        ),
                      ),
                      onTap: ['pending', 'accepted'].contains(r.data['status'])
                          ? () => context.push(AppRoutes.request)
                          : null,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              const SizedBox(height: 18),
              Row(
                children: [
                  const Expanded(child: TitleLine('This session')),
                  if (events.isNotEmpty)
                    TextButton(
                      onPressed: ref.read(activitiesProvider.notifier).clear,
                      child: const Text('Clear'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              const Text('Opening a draft does not confirm delivery.'),
              const SizedBox(height: 14),
              if (events.isEmpty)
                const RequestPanel(
                  child: ListTile(
                    leading: Icon(Icons.history_rounded),
                    title: Text('No activity yet'),
                  ),
                ),
              for (final event in events)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: RequestPanel(
                    child: ListTile(
                      leading: Icon(switch (event.kind) {
                        DashboardAction.map => Icons.map_outlined,
                        DashboardAction.sos => Icons.sos_rounded,
                        DashboardAction.community => Icons.people_alt_outlined,
                      }),
                      title: Text(event.kind.label),
                      subtitle: Text(
                        TimeOfDay.fromDateTime(event.time).format(context),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
