import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifelink/app/app.dart';
import 'package:lifelink/features/auth/domain/auth_user.dart';
import 'package:lifelink/features/auth/domain/user_profile.dart';
import 'package:lifelink/features/auth/presentation/auth_controller.dart';
import 'package:lifelink/features/auth/presentation/user_profile_controller.dart';
import 'package:lifelink/features/contacts/presentation/contacts_controller.dart';
import 'package:lifelink/features/map/data/device_location.dart';
import 'package:lifelink/features/map/domain/location_reading.dart';
import 'package:lifelink/features/map/presentation/location_controller.dart';
import 'package:lifelink/features/sos/data/firestore_sos_repository.dart';
import 'package:lifelink/features/sos/domain/sos_request.dart';

import 'sos_fixture.dart';

class _Denied extends DeviceLocation {
  @override
  Future<LocationReading> read() async =>
      const LocationReading(FixStatus.denied);
}

void main() {
  Future<void> tap(WidgetTester tester, String label) async {
    final target = find.text(label);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Future<void> open(
    WidgetTester t,
    TestSosRepository repo, {
    DeviceLocation gps = const TestPosition(),
    Size size = const Size(390, 844),
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(
            (_) => Stream.value(
              const AuthUser(
                uid: 'user',
                email: 'demo@example.org',
                displayName: 'Test User',
                emailVerified: true,
              ),
            ),
          ),
          userProfileProvider.overrideWith(
            (_) => Stream<UserProfile?>.value(null),
          ),
          contactsProvider.overrideWith((_) => Stream.value(const [])),
          deviceLocationProvider.overrideWithValue(gps),
          sosRepositoryProvider.overrideWithValue(repo),
        ],
        child: const LifeLinkApp(),
      ),
    );
    await t.pumpAndSettle();
    await tap(t, 'SOS');
  }

  Future<void> review(WidgetTester t) async {
    await tap(t, 'Personal safety');
    await tap(t, 'Use my location');
    await tap(t, 'Review request');
    expect(find.text('Save SOS request?'), findsOneWidget);
  }

  testWidgets(
    'Save requires a current fix and confirmation, reopen and cancel use the same ID',
    (t) async {
      final repo = TestSosRepository();
      await open(t, repo);
      for (final type in EmergencyType.values) {
        expect(find.text(type.label), findsOneWidget);
      }
      await review(t);
      expect(repo.writes, 0);
      await tap(t, 'Go back');
      expect(repo.writes, 0);
      await tap(t, 'Review request');
      await tap(t, 'Confirm & save');
      expect(find.text('Pending request'), findsOneWidget);
      expect(repo.open!.type, EmergencyType.safety);
      expect(repo.user, 'user');
      await t.pageBack();
      await t.pumpAndSettle();
      await tap(t, 'SOS');
      expect(find.text(repo.open!.id), findsOneWidget);
      expect(repo.writes, 1);
      await tap(t, 'Cancel request');
      await tap(t, 'Keep request');
      expect(repo.cancelled, 0);
      await tap(t, 'Cancel request');
      await tap(t, 'Yes, cancel');
      expect(repo.cancelled, 1);
      expect(find.text('Request cancelled'), findsOneWidget);
      await tap(t, 'New request');
      expect(find.text('What happened?'), findsOneWidget);
    },
  );

  testWidgets(
    'Cannot confirm an expired location while review dialog is open',
    (t) async {
      final repo = TestSosRepository();
      await open(t, repo);
      await review(t);
      await t.pump(const Duration(minutes: 3));
      await tap(t, 'Confirm & save');
      expect(repo.writes, 0);
      expect(find.textContaining('Location expired'), findsOneWidget);
      await tap(t, 'Refresh status');
      expect(find.text('Refresh location'), findsOneWidget);
    },
  );

  testWidgets(
    'Small phone, denied position and larger type retain SMS access',
    (t) async {
      final repo = TestSosRepository();
      t.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await open(t, repo, gps: _Denied(), size: const Size(320, 568));
      await tap(t, 'Fire emergency');
      await tap(t, 'Use my location');
      expect(find.textContaining('Permission declined'), findsOneWidget);
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Review request'),
            )
            .onPressed,
        isNull,
      );
      await tap(t, 'Text a contact');
      expect(find.text('Choose in Messages'), findsOneWidget);
      expect(repo.writes, 0);
    },
  );

  testWidgets('Offline check or write never shows a success receipt', (
    t,
  ) async {
    final repo = TestSosRepository()..offline = true;
    await open(t, repo);
    expect(find.text('No server confirmation.'), findsOneWidget);
    expect(find.text('Text a contact'), findsOneWidget);
    repo.offline = false;
    await tap(t, 'Refresh status');
    await review(t);
    repo.offline = true;
    await tap(t, 'Confirm & save');
    expect(find.text('Pending request'), findsNothing);
    expect(repo.writes, 0);
    repo.offline = false;
    await tap(t, 'Refresh status');
    expect(find.text('What happened?'), findsOneWidget);
  });

  testWidgets(
    'Failed cancellation preserves the previous ID and allows a status check',
    (t) async {
      final repo = TestSosRepository()
        ..user = 'user'
        ..open = const SosReceipt('test-id', EmergencyType.other);
      await open(t, repo);
      await tap(t, 'Cancel request');
      repo.offline = true;
      await tap(t, 'Yes, cancel');
      expect(repo.cancelled, 0);
      expect(find.text('Request cancelled'), findsNothing);
      expect(find.text('Last known request'), findsOneWidget);
      repo.offline = false;
      await tap(t, 'Refresh status');
      expect(find.text('Pending request'), findsOneWidget);
      expect(find.text('test-id'), findsOneWidget);
    },
  );

  testWidgets('Only confirmed SOS updates show acceptance, then resolution', (
    t,
  ) async {
    final updates = StreamController<SosUpdate?>.broadcast();
    final repo = TestSosRepository()
      ..user = 'user'
      ..open = const SosReceipt('test-id', EmergencyType.other)
      ..events = updates.stream;
    await open(t, repo);
    updates.add(null);
    await t.pumpAndSettle();
    expect(find.text('Last known request'), findsOneWidget);
    updates.add(const SosUpdate(SosStage.pending, shared: false));
    await t.pumpAndSettle();
    expect(find.textContaining('Private Step 5'), findsOneWidget);
    updates.add(const SosUpdate(SosStage.accepted, responderName: 'Sara'));
    await t.pumpAndSettle();
    expect(find.text('Request accepted'), findsOneWidget);
    expect(find.textContaining('Sara'), findsOneWidget);
    expect(find.text('Cancel request'), findsOneWidget);
    repo.open = null;
    updates.add(const SosUpdate(SosStage.resolved));
    await t.pumpAndSettle();
    expect(find.text('Request resolved'), findsOneWidget);
    expect(find.text('Cancel request'), findsNothing);
    await tap(t, 'New request');
    expect(find.text('What happened?'), findsOneWidget);
    await updates.close();
  });

  testWidgets(
    'Old pending requests keep the cancellation action after the offer expires',
    (t) async {
      final repo = TestSosRepository()
        ..user = 'user'
        ..open = const SosReceipt('old', EmergencyType.medical)
        ..events = Stream.value(
          SosUpdate(
            SosStage.pending,
            createdAt: DateTime.now().subtract(const Duration(minutes: 31)),
          ),
        );
      await open(t, repo);
      expect(find.text('Window closed'), findsOneWidget);
      expect(find.text('Cancel request'), findsOneWidget);
    },
  );
}
