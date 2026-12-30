import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/brand/brand.dart';
import '../../../map/domain/location_reading.dart';
import '../../../map/presentation/location_controller.dart';
import '../../domain/sos_request.dart';

class RequestPanel extends StatelessWidget {
  const RequestPanel({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Material(
    color: context.cardFill,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: context.edge),
    ),
    child: child,
  );
}

class DemoNotice extends StatelessWidget {
  const DemoNotice({super.key});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(Icons.info_outline_rounded, color: context.linkColor, size: 21),
      const SizedBox(width: 9),
      Expanded(
        child: Text(
          'Demo only. LifeLink does not contact emergency services.',
          style: type(14, height: 1.35, color: context.secondaryInk),
        ),
      ),
    ],
  );
}

IconData emergencyIcon(EmergencyType type) => switch (type) {
  EmergencyType.medical => Icons.medical_services_outlined,
  EmergencyType.accident => Icons.car_crash_outlined,
  EmergencyType.fire => Icons.local_fire_department_outlined,
  EmergencyType.safety => Icons.shield_outlined,
  EmergencyType.other => Icons.more_horiz_rounded,
};

class CategoryPicker extends StatelessWidget {
  const CategoryPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });
  final EmergencyType? selected;
  final ValueChanged<EmergencyType>? onChanged;
  @override
  Widget build(BuildContext context) => RequestPanel(
    child: Column(
      children: [
        for (final item in EmergencyType.values) ...[
          if (item.index > 0)
            Divider(
              indent: 16,
              endIndent: 16,
              color: context.edge.withValues(alpha: .6),
            ),
          Semantics(
            checked: selected == item,
            inMutuallyExclusiveGroup: true,
            child: InkWell(
              onTap: onChanged == null ? null : () => onChanged!(item),
              child: Ink(
                color: selected == item
                    ? context.linkColor.withValues(alpha: .07)
                    : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        emergencyIcon(item),
                        color: selected == item
                            ? context.linkColor
                            : context.ink,
                        size: 25,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          item.label,
                          style: type(17, color: context.ink, tracking: -.25),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(
                        selected == item
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked,
                        color: selected == item
                            ? context.linkColor
                            : context.edge,
                        size: 23,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class RequestLocation extends ConsumerWidget {
  const RequestLocation({super.key, required this.fix, required this.enabled});
  final LocationReading fix;
  final bool enabled;

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    final status = fix.status;
    if (status == FixStatus.off || status == FixStatus.blocked) {
      try {
        if (await ref.read(deviceLocationProvider).openSettings(status)) return;
      } catch (_) {
        // The device may have no matching settings page.
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enable location in your phone settings.'),
          ),
        );
      }
    } else {
      await ref.read(locationProvider.notifier).locate();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ready = fix.validAt(DateTime.now());
    final locating = fix.status == FixStatus.locating;
    final settings =
        fix.status == FixStatus.off || fix.status == FixStatus.blocked;
    final action = ready
        ? 'Refresh location'
        : settings
        ? 'Open settings'
        : fix.status == FixStatus.ready
        ? 'Refresh location'
        : fix.label;
    final note = ready
        ? fix.coordinates
        : switch (fix.status) {
            FixStatus.off => 'Location is off. Turn it on, then retry.',
            FixStatus.blocked => 'Allow location in Settings, then retry.',
            FixStatus.denied =>
              'Permission declined. You can still text a contact.',
            FixStatus.unavailable =>
              'Position unavailable. Try again or use a text.',
            FixStatus.ready ||
            FixStatus.expired => 'Location expired. Refresh before saving.',
            _ => 'A current position is required to save.',
          };
    return RequestPanel(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(15, 14, 12, 5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.location_on_outlined, color: context.linkColor),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Your location',
                    style: type(
                      18,
                      weight: FontWeight.w500,
                      color: context.ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(note, style: type(15, color: context.secondaryInk)),
            Wrap(
              children: [
                TextButton.icon(
                  onPressed: enabled && !locating
                      ? () => _refresh(context, ref)
                      : null,
                  icon: Icon(
                    settings
                        ? Icons.settings_outlined
                        : Icons.my_location_rounded,
                    size: 18,
                  ),
                  label: Text(action),
                ),
                if (settings)
                  TextButton(
                    onPressed: enabled
                        ? ref.read(locationProvider.notifier).locate
                        : null,
                    child: const Text('Retry'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ReceiptPanel extends StatefulWidget {
  const ReceiptPanel({super.key, required this.receipt, required this.update});
  final SosReceipt receipt;
  final SosUpdate? update;

  @override
  State<ReceiptPanel> createState() => _ReceiptPanelState();
}

class _ReceiptPanelState extends State<ReceiptPanel> {
  Timer? _expiry;
  SosUpdate? get update => widget.update;
  SosReceipt get receipt => widget.receipt;
  DateTime? get deadline =>
      update?.stage == SosStage.pending && update?.shared == true
      ? update?.createdAt?.add(offerLifetime)
      : null;
  bool get expired => deadline != null && !DateTime.now().isBefore(deadline!);

  void scheduleExpiry() {
    _expiry?.cancel();
    final end = deadline;
    if (end != null && !expired) {
      _expiry = Timer(end.difference(DateTime.now()), () {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void initState() {
    super.initState();
    scheduleExpiry();
  }

  @override
  void didUpdateWidget(ReceiptPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.update != update) scheduleExpiry();
  }

  @override
  void dispose() {
    _expiry?.cancel();
    super.dispose();
  }

  String get description {
    final current = update;
    if (current == null) {
      return 'Waiting for server confirmation. Check your connection.';
    }
    if (current.closed) {
      return 'This demo has ended. The location was removed from the request.';
    }
    if (current.stage == SosStage.accepted) {
      return '${current.responderName} accepted this demo request and can now view the saved location.';
    }
    if (!current.shared) {
      return 'Private Step 5 request. Cancel it and create a new one to share it with demo responders.';
    }
    if (expired) {
      return 'The 30-minute acceptance window has closed. Cancel this request to remove its location before starting another.';
    }
    return 'Demo responders can accept for 30 minutes after creation. No one has accepted yet.';
  }

  @override
  Widget build(BuildContext context) => RequestPanel(
    child: Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          const SizedBox(height: 10),
          CircleAvatar(
            radius: 33,
            backgroundColor: context.edge.withValues(alpha: .22),
            child: Icon(
              switch (update?.stage) {
                SosStage.accepted => Icons.handshake_outlined,
                SosStage.resolved => Icons.task_alt_rounded,
                SosStage.cancelled => Icons.cancel_outlined,
                _ => Icons.schedule_rounded,
              },
              color: context.ink,
              size: 35,
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            child: Text(
              switch (update?.stage) {
                SosStage.accepted => 'Request accepted',
                SosStage.resolved => 'Request resolved',
                SosStage.cancelled => 'Request cancelled',
                SosStage.pending =>
                  expired ? 'Window closed' : 'Pending request',
                null => 'Last known request',
              },
              textAlign: TextAlign.center,
              style: type(
                25,
                weight: FontWeight.w500,
                color: context.ink,
                tracking: -.6,
              ),
            ),
          ),
          const SizedBox(height: 9),
          Text(
            receipt.type.label,
            style: type(18, color: context.secondaryInk),
          ),
          const SizedBox(height: 22),
          Divider(color: context.edge),
          const SizedBox(height: 17),
          Text('Request ID', style: type(14, color: context.secondaryInk)),
          const SizedBox(height: 5),
          SelectableText(
            receipt.id,
            textAlign: TextAlign.center,
            style: type(16, color: context.ink, weight: FontWeight.w500),
          ),
          const SizedBox(height: 18),
          Text(
            description,
            textAlign: TextAlign.center,
            style: type(15, height: 1.4, color: context.secondaryInk),
          ),
        ],
      ),
    ),
  );
}
