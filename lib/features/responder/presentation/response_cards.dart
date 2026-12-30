import 'package:flutter/material.dart';

import '../../../core/brand/artwork.dart';
import '../../../core/brand/brand.dart';
import '../../sos/presentation/widgets/request_panels.dart';
import '../domain/response.dart';

ButtonStyle get _primary => FilledButton.styleFrom(
  backgroundColor: crimson,
  foregroundColor: Colors.white,
  minimumSize: const Size.fromHeight(50),
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
  textStyle: type(16, weight: FontWeight.w500),
);

class AvailabilityCard extends StatelessWidget {
  const AvailabilityCard({
    super.key,
    required this.online,
    required this.onLocate,
    required this.onStop,
  });
  final bool online;
  final VoidCallback? onLocate, onStop;

  @override
  Widget build(BuildContext context) => Material(
    color: context.dim ? const Color(0xff1d344a) : midnight,
    clipBehavior: Clip.antiAlias,
    borderRadius: BorderRadius.circular(22),
    child: Stack(
      children: [
        const Positioned.fill(
          child: Opacity(
            opacity: .6,
            child: CustomPaint(painter: Contours(true, panel: true)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: online
                          ? const Color(0xff74e9c2)
                          : const Color(0xffb3c5d7),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      online ? 'You’re online' : 'You’re offline',
                      textAlign: TextAlign.center,
                      style: type(
                        26,
                        weight: FontWeight.w500,
                        tracking: -.8,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                online
                    ? 'Using your last location. Refresh if you move.'
                    : 'Use your location once to find requests in your area.',
                textAlign: TextAlign.center,
                style: type(15, height: 1.4, color: const Color(0xffd6e8fa)),
              ),
              const SizedBox(height: 15),
              if (online)
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 5,
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(110, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        side: const BorderSide(color: Color(0xff91adc8)),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: onLocate,
                      icon: const Icon(Icons.my_location_rounded, size: 18),
                      label: Text('Refresh area', style: type(15)),
                    ),
                    TextButton(
                      onPressed: onStop,
                      child: Text(
                        'Go offline',
                        style: type(
                          15,
                          color: Colors.white,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                )
              else
                FilledButton.icon(
                  style: _primary,
                  onPressed: onLocate,
                  icon: const Icon(Icons.radar),
                  label: const Text('Go online'),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class ResponseEmpty extends StatelessWidget {
  const ResponseEmpty({
    super.key,
    required this.icon,
    required this.label,
    required this.detail,
  });
  final IconData icon;
  final String label, detail;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 26),
    child: Column(
      children: [
        Icon(icon, size: 40, color: context.secondaryInk),
        const SizedBox(height: 15),
        Text(
          label,
          style: type(20, color: context.ink, weight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Text(
          detail,
          textAlign: TextAlign.center,
          style: type(16, height: 1.4, color: context.secondaryInk),
        ),
      ],
    ),
  );
}

class OfferCard extends StatelessWidget {
  const OfferCard({
    super.key,
    required this.offer,
    required this.sameArea,
    required this.now,
    required this.onDecline,
    required this.onAccept,
  });
  final Offer offer;
  final bool sameArea;
  final DateTime now;
  final VoidCallback? onDecline, onAccept;
  @override
  Widget build(BuildContext context) {
    final minutes = now.difference(offer.createdAt).inMinutes;
    return RequestPanel(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: context.linkColor.withValues(alpha: .10),
                  child: Icon(
                    emergencyIcon(offer.type),
                    size: 26,
                    color: context.linkColor,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offer.type.label,
                        style: type(
                          20,
                          weight: FontWeight.w500,
                          color: context.ink,
                          tracking: -.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${sameArea ? "Your area" : "Nearby area"}  ·  ${minutes < 1 ? "Just now" : "$minutes min ago"}',
                        style: type(15, color: context.secondaryInk),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(color: context.edge.withValues(alpha: .6)),
            const SizedBox(height: 11),
            Row(
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 18,
                  color: context.secondaryInk,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Exact location appears after acceptance.',
                    style: type(14, height: 1.35, color: context.secondaryInk),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 17),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.ink,
                      side: BorderSide(color: context.edge),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 12,
                      ),
                      minimumSize: const Size.fromHeight(50),
                    ),
                    onPressed: onDecline,
                    child: Text(
                      'Decline',
                      style: type(16, weight: FontWeight.w500),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: _primary,
                    onPressed: onAccept,
                    child: const Text('Accept'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class AssignmentCard extends StatelessWidget {
  const AssignmentCard({
    super.key,
    required this.job,
    required this.onMap,
    required this.onResolve,
  });
  final Assignment job;
  final VoidCallback? onMap, onResolve;
  @override
  Widget build(BuildContext context) => RequestPanel(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          CircleAvatar(
            radius: 32,
            backgroundColor: context.linkColor.withValues(alpha: .09),
            child: Icon(
              Icons.handshake_outlined,
              color: context.linkColor,
              size: 34,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Your assignment',
            textAlign: TextAlign.center,
            style: type(
              25,
              tracking: -.6,
              weight: FontWeight.w500,
              color: context.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            job.type.label,
            textAlign: TextAlign.center,
            style: type(18, color: context.secondaryInk),
          ),
          const SizedBox(height: 16),
          Divider(color: context.edge),
          const SizedBox(height: 12),
          Text('Saved location', style: type(15, color: context.secondaryInk)),
          const SizedBox(height: 5),
          Text(
            job.location.coordinates,
            style: type(
              19,
              tracking: -.25,
              color: context.ink,
              weight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'GPS reading at ${job.location.measuredAt!.toLocal().hour.toString().padLeft(2, '0')}:${job.location.measuredAt!.toLocal().minute.toString().padLeft(2, '0')}:${job.location.measuredAt!.second.toString().padLeft(2, '0')}. New positions appear here when shared. Opening Maps shares this pin with Google.',
            style: type(14, height: 1.4, color: context.secondaryInk),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            style: _primary,
            onPressed: onMap,
            icon: const Icon(Icons.map_outlined),
            label: const Text('Open Google Maps'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: onResolve,
            child: Text(
              'Mark resolved',
              style: type(16, weight: FontWeight.w500),
            ),
          ),
        ],
      ),
    ),
  );
}
