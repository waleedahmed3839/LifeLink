import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifelink/app/app.dart';
import 'package:lifelink/features/auth/domain/auth_user.dart';
import 'package:lifelink/features/auth/domain/user_profile.dart';
import 'package:lifelink/features/auth/presentation/auth_controller.dart';
import 'package:lifelink/features/auth/presentation/user_profile_controller.dart';
import 'package:lifelink/features/contacts/presentation/contacts_controller.dart';
import 'package:lifelink/features/map/presentation/location_controller.dart';
import 'package:lifelink/features/safety/common.dart';
import 'package:lifelink/features/safety/medical.dart';
import 'package:lifelink/features/safety/live.dart';
import 'package:lifelink/features/safety/records.dart';
import 'package:lifelink/features/safety/personal.dart';
import 'package:lifelink/features/sos/data/firestore_sos_repository.dart';
import 'package:lifelink/features/sos/domain/sos_request.dart';

import 'sos_fixture.dart';

import 'package:lifelink/features/ai_assistant/presentation/ai_assistant_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <String>[];
  String? card;
  bool unlocked = true;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  setUp(() {
    calls.clear();
    card = null;
    unlocked = true;
    messenger.setMockMethodCallHandler(platform, (call) async {
      calls.add(call.method);
      switch (call.method) {
        case 'readCard':
          return card;
        case 'writeCard':
          card = call.arguments['value'];
          return true;
        case 'removeCard':
          card = null;
          return true;
        case 'authenticate':
          return unlocked;
        default:
          return true;
      }
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(platform, null));
  Future<void> tap(WidgetTester t, String label) async {
    final target = find.text(label).first;
    await t.ensureVisible(target);
    await t.pumpAndSettle();
    await t.tap(target);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  }

  Future<void> open(
    WidgetTester t, {
    bool admin = false,
    bool live = false,
    bool small = false,
  }) async {
    t.view.physicalSize = small ? const Size(320, 568) : const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final repo = TestSosRepository()
      ..user = 'user'
      ..open = const SosReceipt('abc', EmergencyType.fire)
      ..events = Stream.value(
        const SosUpdate(SosStage.accepted, responderName: 'Sara'),
      );
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(
            (_) => Stream.value(
              const AuthUser(
                uid: 'user',
                email: 'user@example.org',
                displayName: 'Test',
                emailVerified: true,
              ),
            ),
          ),
          userProfileProvider.overrideWith(
            (_) => Stream.value(
              UserProfile(
                uid: 'user',
                displayName: 'Test',
                email: 'user@example.org',
                role: admin ? UserRole.admin : UserRole.user,
              ),
            ),
          ),
          sosRepositoryProvider.overrideWithValue(repo),
          deviceLocationProvider.overrideWithValue(const TestPosition()),
          contactsProvider.overrideWith((_) => Stream.value(const [])),
          rowsProvider.overrideWith((_, key) => Stream.value(<RowData>[])),
          pinWriterProvider.overrideWithValue((id, uid, fix, active) async {
            if (active()) calls.add('pin:$id:$uid');
          }),
        ],
        child: const LifeLinkApp(),
      ),
    );
    await t.pumpAndSettle();
    await tap(t, live ? 'SOS' : 'Profile');
  }

  test('QR excludes unselected fields and timer does not underflow', () {
    expect(
      cardText(
        {'Name': 'Anna', 'Medication': 'private', 'Conditions': 'hidden'},
        {'Name'},
      ),
      'LifeLink / Self-reported\nName: Anna',
    );
    expect(countdown(30100, DateTime.fromMillisecondsSinceEpoch(0)), '00:31');
    expect(countdown(0, DateTime.now()), '00:00');
  });
  testWidgets('Medical ID can be created, read back and deleted with consent', (
    t,
  ) async {
    await open(t);
    await tap(t, 'Medical ID');
    await t.enterText(find.byType(TextField).at(1), 'Sample allergy');
    await tap(t, 'Save Medical ID');
    expect(jsonDecode(card!)['Allergies'], 'Sample allergy');
    await tap(t, 'Show emergency QR');
    await tap(t, 'Generate QR');
    expect(find.textContaining('Sample allergy'), findsNothing);
    await tap(t, 'Hide QR');
    await tap(t, 'Allergies');
    await tap(t, 'Generate QR');
    expect(find.textContaining('Sample allergy'), findsOneWidget);
    await t.tap(find.byType(CloseButton));
    await t.pumpAndSettle();
    await tap(t, 'Remove from phone');
    await tap(t, 'Remove');
    expect(card, isNull);
  });
  testWidgets(
    'Lock denial prevents card read and a private QR is never rendered',
    (t) async {
      await open(t);
      await tap(t, 'Privacy & security');
      await tap(t, 'Lock Medical ID and QR');
      await t.tap(find.byType(CloseButton));
      await t.pumpAndSettle();
      unlocked = false;
      await tap(t, 'Emergency QR');
      expect(find.text('Unlock'), findsOneWidget);
      expect(calls, isNot(contains('readCard')));
    },
  );
  testWidgets('Timer starts and ends without transmitting a message', (
    t,
  ) async {
    await open(t, small: true);
    await tap(t, 'Personal safety');
    await tap(t, '1 min');
    await tap(t, 'Start timer');
    expect(calls, contains('schedule'));
    await tap(t, 'I’m safe • End check-in');
    expect(calls, contains('cancel'));
    expect(find.text('Start timer'), findsOneWidget);
    await tap(t, 'Journey');
    await tap(t, 'Start journey');
    await tap(t, 'Track walking distance');
    expect(find.textContaining('1 GPS readings'), findsOneWidget);
    await tap(t, 'I’m safe • End check-in');
  });
  testWidgets('Local notification requires opt in and test is user initiated', (
    t,
  ) async {
    await open(t);
    await tap(t, 'Notifications');
    expect(calls, isEmpty);
    await tap(t, 'Phone alerts');
    await tap(t, 'Test notification');
    expect(calls, containsAllInOrder(['permission', 'notify']));
  });
  testWidgets('GPS publishing is opt in and ends on leaving the screen', (
    t,
  ) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await open(t, live: true);
    expect(calls, isEmpty);
    await tap(t, 'Share live location');
    expect(calls.where((e) => e == 'pin:abc:user'), hasLength(1));
    await t.pump(const Duration(seconds: 13));
    await t.pumpAndSettle();
    expect(calls.where((e) => e == 'pin:abc:user'), hasLength(2));
    await t.pageBack();
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 14));
    expect(calls.where((e) => e == 'pin:abc:user'), hasLength(2));
  });
  testWidgets('Admin opens only for the operator role', (t) async {
    await open(t, admin: true);
    await tap(t, 'Admin dashboard');
    expect(find.text('Responder applications'), findsOneWidget);
    expect(find.text('No reports.'), findsOneWidget);
  });

  test('Local SOS category helper supports three input styles and ambiguous matches', () {
    expect(suggestedTypes('collision and smoke'), [
      EmergencyType.accident,
      EmergencyType.fire,
    ]);
    expect(suggestedTypes('road par takkar hui'), [EmergencyType.accident]);
    expect(suggestedTypes('آگ لگ گئی'), [EmergencyType.fire]);
    expect(suggestedTypes('unspecified'), isEmpty);
  });
  testWidgets('Urdu draft selection stays local until explicitly opened', (
    t,
  ) async {
    await open(t);
    await tap(t, 'Language');
    await tap(t, 'اردو');
    await t.tap(find.byType(CloseButton));
    await t.pumpAndSettle();
    await tap(t, 'Home');
    await tap(t, 'Community');
    expect(find.text(TextLanguage.urdu.general), findsOneWidget);
    expect(calls, isEmpty);
  });
}
