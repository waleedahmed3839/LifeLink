import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/brand/artwork.dart';
import '../../../core/brand/brand.dart';
import 'auth_controller.dart';
import 'entry/entry_page.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void open(String route) {
      ref.read(authControllerProvider.notifier).clearMessages();
      context.push(route);
    }

    return EntryPage(
      inset: 19,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final h = MediaQuery.sizeOf(context).height;
          final illustration = (h - 525).clamp(w * .42, w * .84);
          final heading = type(
            (w * .115).clamp(28.0, 41.0),
            weight: FontWeight.w500,
            color: context.ink,
            tracking: -1.35,
            height: 1.12,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Center(
                child: SizedBox(
                  width: illustration * 1.41,
                  height: illustration,
                  child: CustomPaint(painter: WelcomeArt(context.dim)),
                ),
              ),
              const SizedBox(height: 11),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('Stay connected.', style: heading),
              ),
              Text(
                'Feel safer.',
                style: heading.copyWith(
                  color: context.dim ? const Color(0xffff4357) : crimson,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 19),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  'Share your location and send an SOS text to someone you trust.',
                  textAlign: TextAlign.center,
                  style: type(
                    18,
                    color: context.secondaryInk,
                    tracking: -.35,
                    height: 1.35,
                  ),
                ),
              ),
              SizedBox(height: (h * .055).clamp(22.0, 50.0)),
              PrimaryAction(
                'Get started',
                onPressed: () => open(AppRoutes.signUp),
              ),
              const SizedBox(height: 6),
              AccountLink(
                'Already have an account?',
                'Sign in',
                () => open(AppRoutes.login),
              ),
            ],
          );
        },
      ),
    );
  }
}
