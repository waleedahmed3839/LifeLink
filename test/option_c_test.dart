import 'package:lifelink/features/sos/data/firestore_sos_repository.dart';

import 'sos_fixture.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lifelink/app/app.dart';
import 'package:lifelink/app/theme/theme_controller.dart';
import 'package:lifelink/features/auth/domain/auth_user.dart';
import 'package:lifelink/features/auth/domain/user_profile.dart';
import 'package:lifelink/features/auth/presentation/auth_controller.dart';
import 'package:lifelink/features/auth/presentation/user_profile_controller.dart';
import 'package:lifelink/core/brand/brand.dart';
import 'package:lifelink/features/contacts/presentation/contacts_controller.dart';

void main() {
  Future<SharedPreferences> launch(
    WidgetTester tester, {
    bool verified = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    const account = AuthUser(
      uid: 'user',
      email: 'demo@example.org',
      displayName: 'Farooq Hassan',
      emailVerified: true,
    );
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          sosRepositoryProvider.overrideWithValue(TestSosRepository()),
          preferencesProvider.overrideWithValue(prefs),
          contactsProvider.overrideWith((ref) => Stream.value(const [])),
          authStateProvider.overrideWith(
            (ref) => Stream<AuthUser?>.value(verified ? account : null),
          ),
          userProfileProvider.overrideWith(
            (ref) => Stream<UserProfile?>.value(null),
          ),
        ],
        child: const LifeLinkApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
    return prefs;
  }

  void mobile(WidgetTester tester, Size size) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(top: 32, bottom: 24);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
  }

  Future<void> hit(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  testWidgets(
    'Restore the chosen theme in a new app and keep active login fields',
    (tester) async {
      mobile(tester, const Size(384, 810));
      final prefs = await launch(tester);
      await hit(tester, find.text('Sign in'));
      await tester.enterText(
        find.byType(TextFormField).first,
        'demo@example.org',
      );
      await hit(tester, find.byTooltip('Use dark mode'));
      expect(prefs.getString('lifelink.theme'), 'dark');
      expect(find.text('demo@example.org'), findsOneWidget);
      expect(find.byTooltip('Use light mode'), findsOneWidget);
      await hit(tester, find.text('Register'));
      expect(find.byTooltip('Use light mode'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(4));
      await prefs.reload();
      await launch(tester, verified: true);
      expect(find.text('Hi, Farooq'), findsOneWidget);
      expect(
        Theme.of(tester.element(find.text('SOS'))).brightness,
        Brightness.dark,
      );
      await hit(tester, find.byTooltip('Use light mode'));
      expect(prefs.getString('lifelink.theme'), 'light');
      await prefs.reload();
      await launch(tester);
      expect(find.byTooltip('Use dark mode'), findsOneWidget);
    },
  );

  testWidgets(
    'Dark mode follows system on first run and the first tap switches to light',
    (tester) async {
      mobile(tester, const Size(320, 568));
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final prefs = await launch(tester);
      expect(find.byTooltip('Use light mode'), findsOneWidget);
      await hit(tester, find.byType(ThemeSwitch));
      expect(prefs.getString('lifelink.theme'), 'light');
      expect(
        Theme.of(tester.element(find.text('Stay connected.'))).brightness,
        Brightness.light,
      );
    },
  );

  testWidgets(
    'Small phone, keyboard and larger text allow register and password toggles',
    (tester) async {
      mobile(tester, const Size(320, 568));
      tester.platformDispatcher.textScaleFactorTestValue = 1.35;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await launch(tester);
      await hit(tester, find.text('Get started'));
      await hit(tester, find.byType(ThemeSwitch));
      tester.view.viewInsets = const FakeViewPadding(bottom: 225);
      await tester.pumpAndSettle();
      await hit(tester, find.byTooltip('Show password').last);
      await hit(tester, find.widgetWithText(FilledButton, 'Register'));
      expect(find.text('Please enter your full name.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Both help sheets inherit the saved dark palette', (
    tester,
  ) async {
    mobile(tester, const Size(360, 740));
    await launch(tester, verified: true);
    await hit(tester, find.byType(ThemeSwitch));
    for (final label in ['SOS', 'Community']) {
      await hit(tester, find.text(label));
      if (label == 'SOS') await hit(tester, find.text('Text a contact'));
      final sheet = tester.element(find.text('Choose in Messages'));
      expect(Theme.of(sheet).brightness, Brightness.dark);
      await hit(tester, find.byType(CloseButton));
      if (label == 'SOS') {
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    }
  });

  testWidgets('Profile shows the selected theme on return from Home', (
    tester,
  ) async {
    mobile(tester, const Size(384, 810));
    final prefs = await launch(tester, verified: true);
    await hit(tester, find.text('Profile'));
    expect(find.text('FH'), findsOneWidget);
    await tester.ensureVisible(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out').hitTestable(), findsOneWidget);
    await hit(tester, find.byTooltip('Use dark mode'));
    expect(prefs.getString('lifelink.theme'), 'dark');
    await hit(tester, find.text('Home'));
    await hit(tester, find.byTooltip('Open profile'));
    expect(
      Theme.of(tester.element(find.text('Edit profile'))).brightness,
      Brightness.dark,
    );
    await hit(tester, find.byTooltip('Use light mode'));
    expect(prefs.getString('lifelink.theme'), 'light');
    await hit(tester, find.text('Edit profile'));
    expect(find.text('Cloud Profile Not Found'), findsOneWidget);
  });
}
