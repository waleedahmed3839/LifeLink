import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/brand/brand.dart';

class SosButton extends StatefulWidget {
  const SosButton({super.key, required this.onPressed, required this.diameter});
  final VoidCallback onPressed;
  final double diameter;

  @override
  State<SosButton> createState() => _SosButtonState();
}

class _SosButtonState extends State<SosButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1550),
  );
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _pulse.stop();
      _pulse.value = 1;
      return;
    }
    _pulse.forward(from: 0);
    _timer = Timer.periodic(
      const Duration(seconds: 4),
      (_) => _pulse.forward(from: 0),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.diameter;
    final isDark = context.dim;
    return SizedBox.square(
      dimension: d * 1.29,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final scale in [1.29, 1.14])
            Container(
              width: d * scale,
              height: d * scale,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  width: .85,
                  color: redMark.withValues(alpha: isDark ? .94 : .66),
                ),
              ),
            ),
          AnimatedBuilder(
            animation: _pulse,
            builder: (_, child) {
              final t = Curves.easeOut.transform(_pulse.value);
              return Transform.scale(
                scale: 1 + .28 * t,
                child: Container(
                  width: d,
                  height: d,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: crimson.withValues(alpha: .20 * (1 - t)),
                  ),
                ),
              );
            },
          ),
          SizedBox.square(
            dimension: d,
            child: Semantics(
              button: true,
              hint: 'Open SOS options. No message is sent by tapping.',
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      blurRadius: d * .21,
                      color: crimson.withValues(alpha: isDark ? .17 : .22),
                    ),
                  ],
                ),
                child: Material(
                  color: crimson,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: widget.onPressed,
                    customBorder: const CircleBorder(),
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: d * .11),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'SOS',
                            style: type(
                              d * .33,
                              color: Colors.white,
                              weight: FontWeight.w500,
                              tracking: -1.2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
