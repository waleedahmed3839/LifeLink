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
import 'package:lifelink/features/map/domain/location_reading.dart';
import 'package:lifelink/features/map/presentation/location_controller.dart';
import 'package:lifelink/features/responder/data/firestore_responder_repository.dart';
import 'package:lifelink/features/responder/domain/response.dart';
import 'package:lifelink/features/sos/data/firestore_sos_repository.dart';
import 'package:lifelink/features/sos/domain/sos_request.dart';
import 'package:lifelink/features/sos/presentation/dashboard_actions.dart';

import 'sos_fixture.dart';
import 'responder_fixture.dart';

void main() {
  test('Area boundaries include adjacent cells and wrap at the date line', () {
    int cell(double lat, double lng) =>
        areaFor(LocationReading.fix(lat: lat, lng: lng, time: DateTime.now()));
    expect(nearbyAreas(cell(31, 73)), hasLength(9));
    expect(nearbyAreas(cell(31, 73)), contains(cell(30.999, 72.999)));
    expect(nearbyAreas(cell(0, -180)), contains(cell(0, 179.999)));
    expect(cell(90, 180), 161999999);
    expect(nearbyAreas(0), hasLength(6));
    expect(
      nearbyAreas(cell(90, 180)).every((v) => v >= 0 && v < 162000000),
      isTrue,
    );
  });
  Future<void> tap(WidgetTester t, String label) async {
    final target = find.text(label).first;
    await t.ensureVisible(target);
    await t.pumpAndSettle();
    await t.tap(target);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  }

  Uri? opened;
  Future<void> open(
    WidgetTester t,
    TestResponderRepository repo, {
    bool approved = true,
    bool compact = false,
    TestSosRepository? owner,
  }) async {
    t.view.physicalSize = compact ? const Size(320, 568) : const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    if (compact) {
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    }
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(
            (_) => Stream.value(
              const AuthUser(
                uid: 'user',
                email: 'demo@example.org',
                displayName: 'Test',
                emailVerified: true,
              ),
            ),
          ),
          userProfileProvider.overrideWith(
            (_) => Stream.value(
              UserProfile(
                uid: 'user',
                email: 'demo@example.org',
                displayName: 'Sara',
                role: approved ? UserRole.responder : UserRole.user,
              ),
            ),
          ),
          contactsProvider.overrideWith((_) => Stream.value(const [])),
          deviceLocationProvider.overrideWithValue(const TestPosition()),
          sosRepositoryProvider.overrideWithValue(owner ?? TestSosRepository()),
          responderRepositoryProvider.overrideWithValue(repo),
          openExternalProvider.overrideWithValue((uri) async {
            opened = uri;
            return true;
          }),
        ],
        child: const LifeLinkApp(),
      ),
    );
    await t.pumpAndSettle();
    await tap(t, 'Profile');
    if (approved) await tap(t, 'Responder dashboard');
  }

  testWidgets('Standard profile has no dashboard and starts no listener', (
    t,
  ) async {
    final repo = TestResponderRepository();
    await open(t, repo, approved: false);
    expect(find.text('Responder dashboard'), findsNothing);
    expect(repo.listens, 0);
  });
  testWidgets(
    'Go online, decline locally, accept with confirmation, map and resolve',
    (t) async {
      final repo = TestResponderRepository();
      await open(t, repo);
      expect(repo.listens, 0);
      await tap(t, 'Go online');
      expect(find.text('Fire emergency'), findsNothing);
      expect(find.text('Road accident'), findsOneWidget);
      expect(find.text('Open Google Maps'), findsNothing);
      await tap(t, 'Decline');
      expect(find.text('Road accident'), findsNothing);
      await tap(t, 'Show declined requests');
      await tap(t, 'Accept');
      await tap(t, 'Go back');
      expect(repo.accepts, 0);
      await tap(t, 'Accept');
      await tap(t, 'Confirm acceptance');
      expect(repo.acceptedBy, 'Sara');
      expect(repo.accepts, 1);
      expect(find.text('Your assignment'), findsOneWidget);
      expect(find.text('Accept'), findsNothing);
      await tap(t, 'Open Google Maps');
      expect(opened?.queryParameters['query'], '31.00000,73.00000');
      await tap(t, 'Mark resolved');
      await tap(t, 'Yes, resolve');
      expect(repo.resolves, 1);
      expect(find.text('Go online'), findsOneWidget);
      expect(find.text('Open Google Maps'), findsNothing);
    },
  );
  testWidgets('Small display, self exclusion, lost race, offline', (t) async {
    final repo = TestResponderRepository()..unavailable = true;
    final owner = TestSosRepository()
      ..user = 'user'
      ..open = const SosReceipt('b', EmergencyType.medical);
    await open(t, repo, compact: true, owner: owner);
    await tap(t, 'Go online');
    expect(find.text('Medical emergency'), findsNothing);
    await tap(t, 'Accept');
    await tap(t, 'Confirm acceptance');
    expect(find.textContaining('no longer available'), findsOneWidget);
    expect(find.text('Open Google Maps'), findsNothing);
    await tap(t, 'Go offline');
    expect(find.text('Accept'), findsNothing);
  });
  testWidgets(
    'Reopens assignment, hides coordinates on disconnect and cancellation',
    (t) async {
      final updates = StreamController<Duty?>.broadcast();
      final repo = TestResponderRepository()..updates = updates.stream;
      repo.job = Assignment(
        'abc',
        EmergencyType.accident,
        await const TestPosition().read(),
      );
      await open(t, repo);
      updates.add(
        Duty(
          Assignment(
            'abc',
            EmergencyType.accident,
            await const TestPosition().read(),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Open Google Maps'), findsOneWidget);
      updates.add(null);
      await t.pumpAndSettle();
      expect(find.text('Open Google Maps'), findsNothing);
      updates.add(const Duty(null));
      await t.pumpAndSettle();
      expect(find.text('Go online'), findsOneWidget);
      await updates.close();
    },
  );
}
