import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/brand/artwork.dart';
import '../../../../core/brand/brand.dart';

/// Auth screens share a header. All fields scroll above the keyboard, even
/// with accessibility text scaling or in landscape.
class EntryPage extends StatelessWidget {
  const EntryPage({super.key, required this.child, this.inset = 24});
  final Widget child;
  final double inset;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: context.dim
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: CustomPaint(
          painter: Contours(context.dim, compact: true),
          child: SafeArea(
            top: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final gap = math.max(
                      MediaQuery.paddingOf(context).top + 8,
                      (box.maxWidth * .134).clamp(30.0, 58.0),
                    );
                    return SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.fromLTRB(inset, gap, inset, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: math.max(0.0, 26 - inset),
                            ),
                            child: const BrandHeader(),
                          ),
                          child,
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PrimaryAction extends StatelessWidget {
  const PrimaryAction(
    this.label, {
    super.key,
    required this.onPressed,
    this.busy = false,
  });
  final String label;
  final VoidCallback onPressed;
  final bool busy;
  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(58),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        foregroundColor: Colors.white,
        backgroundColor: crimson,
        disabledBackgroundColor: crimson,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      ),
      child: busy
          ? const SizedBox.square(
              dimension: 23,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
                semanticsLabel: 'Please wait',
              ),
            )
          : Row(
              children: [
                const SizedBox(width: 30),
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: type(22, weight: FontWeight.w600, tracking: -.5),
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 29,
                  color: Colors.white,
                ),
              ],
            ),
    );
  }
}

class AccountLink extends StatelessWidget {
  const AccountLink(this.prompt, this.action, this.onPressed, {super.key});
  final String prompt;
  final String action;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(prompt, style: type(17, color: context.ink, tracking: -.35)),
      TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          foregroundColor: context.linkColor,
          textStyle: type(17, weight: FontWeight.w600, tracking: -.35),
        ),
        child: Text(action),
      ),
    ],
  );
}
