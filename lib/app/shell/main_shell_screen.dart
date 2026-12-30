import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/brand/brand.dart';
import '../../features/safety/personal.dart';

class MainShellScreen extends StatelessWidget {
  const MainShellScreen({required this.navigationShell, super.key});
  final StatefulNavigationShell navigationShell;
  static const _items = [
    ('Home', Icons.home_rounded, Icons.home_outlined),
    ('Map', Icons.location_on_rounded, Icons.location_on_outlined),
    ('History', Icons.watch_later_rounded, Icons.access_time_rounded),
    ('Profile', Icons.person_rounded, Icons.person_outline_rounded),
  ];
  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: Column(
        children: [
          const SafetyBanner(),
          Expanded(child: navigationShell),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(12, 4, 12, math.max(26.0, inset + 6)),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Material(
                color: midnight,
                shape: StadiumBorder(
                  side: context.dim
                      ? BorderSide(color: context.edge)
                      : BorderSide.none,
                ),
                clipBehavior: Clip.antiAlias,
                child: SizedBox(
                  height: 76,
                  child: Row(
                    children: [
                      for (var i = 0; i < _items.length; i++)
                        Expanded(child: _item(i)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(int index) {
    final selected = navigationShell.currentIndex == index;
    final (name, activeIcon, inactiveIcon) = _items[index];
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: () => navigationShell.goBranch(index, initialLocation: selected),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 43,
              height: 33,
              decoration: BoxDecoration(
                color: selected ? crimson : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                selected ? activeIcon : inactiveIcon,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(height: 3),
            SizedBox(
              height: 20,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  name,
                  style: type(15, color: Colors.white, tracking: -.2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
