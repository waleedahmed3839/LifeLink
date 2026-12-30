import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/brand/artwork.dart';
import '../../../core/brand/brand.dart';

class AuthLoadingScreen extends StatelessWidget {
  const AuthLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: context.dim
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: CustomPaint(
          painter: Contours(context.dim),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, box) {
                final w = math.min(
                  460.0,
                  math.min(box.maxWidth, box.maxHeight * .65),
                );
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Align(
                      alignment: const Alignment(0, .08),
                      child: SizedBox(
                        width: w * .91,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox.square(
                                dimension: w * .65,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    for (final scale in [1.0, .83])
                                      Container(
                                        width: w * .65 * scale,
                                        height: w * .65 * scale,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            width: .9,
                                            color: redMark.withValues(
                                              alpha: scale == 1 ? .20 : .38,
                                            ),
                                          ),
                                          gradient: RadialGradient(
                                            colors: [
                                              redMark.withValues(alpha: .045),
                                              redMark.withValues(alpha: 0),
                                            ],
                                          ),
                                        ),
                                      ),
                                    LinkedHeart(width: w * .33),
                                  ],
                                ),
                              ),
                              SizedBox(height: w * .02),
                              Text(
                                'LifeLink',
                                style: type(
                                  w * .126,
                                  weight: FontWeight.w600,
                                  color: context.ink,
                                  tracking: -1.8,
                                ),
                              ),
                              SizedBox(height: w * .022),
                              Text(
                                'Emergency & community assistance',
                                style: type(
                                  w * .046,
                                  color: context.secondaryInk,
                                  tracking: -.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Align(
                      alignment: const Alignment(0, .68),
                      child: SizedBox(
                        width: w * .37,
                        child: TweenAnimationBuilder<double>(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 1200),
                          tween: Tween(begin: 0, end: 1),
                          builder: (context, t, _) => LinearProgressIndicator(
                            value: t,
                            minHeight: 5,
                            color: redMark,
                            borderRadius: BorderRadius.circular(6),
                            backgroundColor: context.edge.withValues(
                              alpha: .52,
                            ),
                            semanticsLabel: 'Opening LifeLink',
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
