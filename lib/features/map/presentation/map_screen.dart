import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../sos/presentation/dashboard_actions.dart';
import '../domain/location_reading.dart';
import 'location_controller.dart';

class MapScreen extends ConsumerWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fix = ref.watch(locationProvider);
    final status = fix.status;
    final ready = fix.validAt(DateTime.now());
    final busy = status == FixStatus.locating;
    final settings = status == FixStatus.blocked || status == FixStatus.off;
    final theme = Theme.of(context);
    final note = switch (status) {
      FixStatus.denied => 'Location permission was declined. You can try again or continue without location.',
      FixStatus.blocked =>
        'Allow location for LifeLink in your phone settings, then try again.',
      FixStatus.off => 'Turn on device location in settings, then try again.',
      FixStatus.unavailable =>
        'Your position was unavailable. Try again with a clearer signal.',
      FixStatus.expired =>
        'The last position expired. Refresh before using it.',
      FixStatus.ready when ready => 'Opening Google Maps shares this position with Google. Refresh if you have moved.',
      _ => 'Get your current position once. It expires after two minutes. No background tracking.',
    };
    void problem(String text) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(text)));
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Map')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Icon(
                      Icons.my_location_rounded,
                      color: theme.colorScheme.primary,
                      size: 34,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    ready ? fix.coordinates : 'Your location',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  Text(note),
                  const SizedBox(height: 24),
                  if (ready) ...[
                    FilledButton.icon(
                      onPressed: () async {
                        if (!fix.validAt(DateTime.now())) {
                          ref.read(locationProvider.notifier).clear();
                          return;
                        }
                        final ok = await ref
                            .read(activitiesProvider.notifier)
                            .open(fix.mapsLink, DashboardAction.map);
                        if (!ok) {
                          problem('Could not open Google Maps on this phone.');
                        }
                      },
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: const Text('Open Google Maps'),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (settings) ...[
                    FilledButton(
                      onPressed: () async {
                        try {
                          if (!await ref
                              .read(deviceLocationProvider)
                              .openSettings(status)) {
                            problem(
                              'Open Settings on your phone to change location access.',
                            );
                          }
                        } catch (_) {
                          problem('Could not open location settings.');
                        }
                      },
                      child: const Text('Open settings'),
                    ),
                    const SizedBox(height: 8),
                  ],
                  OutlinedButton(
                    onPressed: busy
                        ? null
                        : ref.read(locationProvider.notifier).locate,
                    child: Text(
                      ready
                          ? 'Refresh location'
                          : settings
                          ? 'Try again'
                          : fix.label,
                    ),
                  ),
                  if (ready)
                    TextButton(
                      onPressed: ref.read(locationProvider.notifier).clear,
                      child: const Text('Clear location'),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
