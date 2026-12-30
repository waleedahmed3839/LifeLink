import 'package:lifelink/features/sos/data/firestore_sos_repository.dart';

import 'sos_fixture.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lifelink/app/app.dart';
import 'package:lifelink/features/auth/presentation/auth_loading_screen.dart';
import 'package:lifelink/features/auth/domain/auth_repository.dart';
import 'package:lifelink/features/auth/domain/auth_user.dart';
import 'package:lifelink/features/auth/domain/user_profile.dart';
import 'package:lifelink/features/auth/domain/user_profile_repository.dart';
import 'package:lifelink/features/auth/presentation/auth_controller.dart';
import 'package:lifelink/features/auth/presentation/user_profile_controller.dart';
import 'package:lifelink/features/contacts/domain/contacts_repository.dart';
import 'package:lifelink/features/contacts/domain/emergency_contact.dart';
import 'package:lifelink/features/contacts/presentation/contacts_controller.dart';

import 'package:lifelink/features/sos/presentation/dashboard_actions.dart';
import 'package:lifelink/features/map/presentation/location_controller.dart';
import 'package:lifelink/features/map/domain/location_reading.dart';
import 'package:lifelink/features/map/data/device_location.dart';

class _LocationStub extends DeviceLocation {
  _LocationStub(this.result);
  final LocationReading result;
  int reads = 0;

  @override
  Future<LocationReading> read() async {
    reads++;
    return result;
  }
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({AuthUser? initialUser}) : _currentUser = initialUser;

  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _currentUser;

  void emit(AuthUser? user) {
    _currentUser = user;
    _controller.add(user);
  }

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    final user = AuthUser(
      uid: 'uid-1',
      email: email.trim(),
      displayName: 'Waleed Test',
      emailVerified: true,
    );
    emit(user);
    return user;
  }

  @override
  Future<AuthUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final user = AuthUser(
      uid: 'uid-new',
      email: email.trim(),
      displayName: name.trim(),
      emailVerified: false,
      role: UserRole.user,
    );
    emit(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    emit(null);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<AuthUser?> reloadUser() async => _currentUser;

  void dispose() {
    _controller.close();
  }
}

class _FakeUserProfileRepository implements UserProfileRepository {
  _FakeUserProfileRepository({UserProfile? initialProfile}) {
    if (initialProfile != null) {
      _profiles[initialProfile.uid] = initialProfile;
    }
  }

  final _profiles = <String, UserProfile>{};
  final _controllers = <String, StreamController<UserProfile?>>{};

  StreamController<UserProfile?> _controllerFor(String uid) {
    return _controllers.putIfAbsent(
      uid,
      StreamController<UserProfile?>.broadcast,
    );
  }

  @override
  Stream<UserProfile?> watchProfile(String uid) async* {
    yield _profiles[uid];
    yield* _controllerFor(uid).stream;
  }

  @override
  Future<UserProfile?> getProfile(String uid) async => _profiles[uid];

  @override
  Future<UserProfile> createProfileIfMissing({
    required String uid,
    required String displayName,
    required String email,
  }) async {
    final existing = _profiles[uid];
    if (existing != null) return existing;

    final now = DateTime(2026, 12, 19, 12, 0);
    final profile = UserProfile(
      uid: uid,
      displayName: displayName.trim(),
      email: email.trim(),
      role: UserRole.user,
      createdAt: now,
      updatedAt: now,
    );
    _profiles[uid] = profile;
    _controllerFor(uid).add(profile);
    return profile;
  }

  @override
  Future<void> updateDisplayName({
    required String uid,
    required String displayName,
  }) async {
    final existing = _profiles[uid];
    if (existing == null) return;
    final updated = existing.copyWith(
      displayName: displayName.trim(),
      updatedAt: DateTime(2026, 12, 19, 12, 30),
    );
    _profiles[uid] = updated;
    _controllerFor(uid).add(updated);
  }

  void dispose() {
    for (final c in _controllers.values) {
      c.close();
    }
  }
}

class _FakeContactsRepository implements ContactsRepository {
  @override
  Stream<List<EmergencyContact>> watchContacts(String uid) =>
      Stream.value(const []);

  @override
  Future<EmergencyContact> addContact({
    required String uid,
    required String name,
    required String phone,
    required String relationship,
    bool isPrimary = false,
  }) => throw UnimplementedError();

  @override
  Future<void> deleteContact({
    required String uid,
    required String contactId,
  }) async {}

  @override
  Future<void> setPrimaryContact({
    required String uid,
    required String contactId,
  }) async {}

  @override
  Future<void> updateContact({
    required String uid,
    required EmergencyContact contact,
    required String name,
    required String phone,
    required String relationship,
    required bool isPrimary,
  }) async {}
}

void main() {
  const verifiedUser = AuthUser(
    uid: 'user-1',
    email: 'waleed@lifelink.app',
    displayName: 'Waleed Ahmed',
    emailVerified: true,
  );

  final verifiedProfile = UserProfile(
    uid: 'user-1',
    email: 'waleed@lifelink.app',
    displayName: 'Waleed Ahmed',
    role: UserRole.user,
    createdAt: DateTime(2026, 12, 19, 10, 0),
    updatedAt: DateTime(2026, 12, 19, 10, 5),
  );

  const unverifiedUser = AuthUser(
    uid: 'user-2',
    email: 'new@lifelink.app',
    displayName: 'New Member',
    emailVerified: false,
  );

  Widget buildApp({
    required _FakeAuthRepository authRepo,
    required _FakeUserProfileRepository profileRepo,
    OpenExternal? open,
    DeviceLocation? gps,
    List<EmergencyContact>? contacts,
  }) {
    return ProviderScope(
      overrides: [
        sosRepositoryProvider.overrideWithValue(TestSosRepository()),
        if (open != null) openExternalProvider.overrideWithValue(open),
        if (gps != null) deviceLocationProvider.overrideWithValue(gps),
        if (contacts != null)
          contactsProvider.overrideWith((_) => Stream.value(contacts)),
        authRepositoryProvider.overrideWithValue(authRepo),
        userProfileRepositoryProvider.overrideWithValue(profileRepo),
        contactsRepositoryProvider.overrideWithValue(_FakeContactsRepository()),
      ],
      child: const LifeLinkApp(),
    );
  }

  Future<void> openWelcome(
    WidgetTester tester, {
    Size size = const Size(390, 844),
  }) async {
    final authRepo = _FakeAuthRepository();
    final profileRepo = _FakeUserProfileRepository();
    addTearDown(authRepo.dispose);
    addTearDown(profileRepo.dispose);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      buildApp(authRepo: authRepo, profileRepo: profileRepo),
    );
    await tester.pump();
    expect(find.byType(AuthLoadingScreen), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
    expect(find.text('Stay connected.'), findsOneWidget);
  }

  Future<void> tapText(WidgetTester tester, String label) async {
    final target = find.text(label);
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('Cold launch opens welcome, then sign in', (tester) async {
    await openWelcome(tester);
    await tapText(tester, 'Sign in');
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('SOS'), findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Get started'), findsOneWidget);
  });

  testWidgets('Get started opens signup and switches cleanly to login', (
    tester,
  ) async {
    await openWelcome(tester);
    await tapText(tester, 'Get started');
    expect(find.byType(TextFormField), findsNWidgets(4));
    await tapText(tester, 'Sign in');
    expect(find.byType(TextFormField), findsNWidgets(2));
    await tapText(tester, 'Register');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Get started'), findsOneWidget);
  });

  testWidgets('Signup validates confirmation and opens verification', (
    tester,
  ) async {
    await openWelcome(tester);
    await tapText(tester, 'Get started');
    final fields = find.byType(TextFormField);
    for (final (i, value) in [
      'Demo User',
      'demo@example.org',
      'abc12345',
      'mismatch',
    ].indexed) {
      await tester.enterText(fields.at(i), value);
    }
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match.'), findsOneWidget);
    await tester.enterText(fields.at(3), 'abc12345');
    await tester.pumpAndSettle();
    final submit = find.widgetWithText(FilledButton, 'Register');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Verify Your Email'), findsOneWidget);
    expect(find.text('demo@example.org'), findsOneWidget);
  });

  testWidgets('Small-screen reset and password visibility retain login state', (
    tester,
  ) async {
    await openWelcome(tester, size: const Size(320, 568));
    await tapText(tester, 'Sign in');
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'demo@example.org');
    await tester.enterText(fields.last, 'abc12345');
    final eye = find.byTooltip('Show password');
    await tester.ensureVisible(eye);
    await tester.tap(eye);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Hide password'), findsOneWidget);
    await tapText(tester, 'Forgot password?');
    expect(find.text('Reset Password'), findsOneWidget);
    await tapText(tester, 'Back to Sign In');
    expect(find.text('demo@example.org'), findsOneWidget);
    await tapText(tester, 'Sign in');
    expect(find.text('SOS'), findsOneWidget);
  });

  testWidgets('Signup remains reachable with a keyboard inset', (tester) async {
    await openWelcome(tester, size: const Size(360, 640));
    await tapText(tester, 'Get started');
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    await tester.pumpAndSettle();
    final target = find.byType(TextFormField).last;
    await tester.ensureVisible(target);
    await tester.enterText(target, 'test123');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Passwords do not match.'), findsOneWidget);
  });

  testWidgets('Unverified users are redirected to Verify Email screen', (
    WidgetTester tester,
  ) async {
    final authRepo = _FakeAuthRepository(initialUser: unverifiedUser);
    final profileRepo = _FakeUserProfileRepository();
    addTearDown(authRepo.dispose);
    addTearDown(profileRepo.dispose);

    await tester.pumpWidget(
      buildApp(authRepo: authRepo, profileRepo: profileRepo),
    );
    await tester.pumpAndSettle();

    expect(find.text('Verify Your Email'), findsOneWidget);
    expect(find.text('new@lifelink.app'), findsOneWidget);
    expect(find.text('Resend Verification Email'), findsOneWidget);
  });

  testWidgets('Verified users see SOS landing screen and bottom navigation', (
    WidgetTester tester,
  ) async {
    final authRepo = _FakeAuthRepository(initialUser: verifiedUser);
    final profileRepo = _FakeUserProfileRepository(
      initialProfile: verifiedProfile,
    );
    addTearDown(authRepo.dispose);
    addTearDown(profileRepo.dispose);

    await tester.pumpWidget(
      buildApp(authRepo: authRepo, profileRepo: profileRepo),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Waleed'), findsOneWidget);
    expect(find.text('WA'), findsOneWidget);
    for (final label in [
      'SOS',
      'Map',
      'Home',
      'Contacts',
      'Community',
      'Profile',
      'History',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.byTooltip('Location ready'), findsNothing);
  });

  testWidgets('Navigate between tabs and open contacts from Home', (
    WidgetTester tester,
  ) async {
    final authRepo = _FakeAuthRepository(initialUser: verifiedUser);
    final profileRepo = _FakeUserProfileRepository(
      initialProfile: verifiedProfile,
    );
    addTearDown(authRepo.dispose);
    addTearDown(profileRepo.dispose);
    await tester.pumpWidget(
      buildApp(authRepo: authRepo, profileRepo: profileRepo),
    );
    await tester.pumpAndSettle();
    await tapText(tester, 'Map');
    expect(find.text('Your location'), findsOneWidget);
    await tapText(tester, 'History');
    expect(find.text('No activity yet'), findsOneWidget);
    await tapText(tester, 'Profile');
    expect(find.text('Edit profile'), findsOneWidget);
    await tapText(tester, 'Emergency contacts');
    expect(find.text('Trusted Emergency Contacts'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Edit profile'), findsOneWidget);
    await tapText(tester, 'Home');
    await tapText(tester, 'Contacts');
    expect(find.text('Trusted Emergency Contacts'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('SOS'), findsOneWidget);
  });

  Future<_FakeAuthRepository> dashboard(
    WidgetTester tester, {
    required _LocationStub gps,
    required OpenExternal open,
    List<EmergencyContact>? contacts,
    Size size = const Size(384, 810),
  }) async {
    final authRepo = _FakeAuthRepository(initialUser: verifiedUser);
    final profileRepo = _FakeUserProfileRepository(
      initialProfile: verifiedProfile,
    );
    addTearDown(authRepo.dispose);
    addTearDown(profileRepo.dispose);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      buildApp(
        authRepo: authRepo,
        profileRepo: profileRepo,
        open: open,
        gps: gps,
        contacts: contacts,
      ),
    );
    await tester.pumpAndSettle();
    return authRepo;
  }

  testWidgets('Closing an SOS or community sheet opens no external app', (
    tester,
  ) async {
    final calls = <Uri>[];
    final gps = _LocationStub(const LocationReading(FixStatus.denied));
    await dashboard(
      tester,
      gps: gps,
      open: (uri) async {
        calls.add(uri);
        return true;
      },
    );
    for (final label in ['SOS', 'Community']) {
      await tapText(tester, label);
      if (label == 'SOS') await tapText(tester, 'Text a contact');
      expect(
        find.text(label == 'SOS' ? 'SOS by text' : 'Community help'),
        findsOneWidget,
      );
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      if (label == 'SOS') {
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    }
    expect(calls, isEmpty);
    expect(gps.reads, 0);
    await tapText(tester, 'History');
    expect(find.text('No activity yet'), findsOneWidget);
  });

  testWidgets(
    'Location is optional if denied, and draft history resets on logout',
    (tester) async {
      final calls = <Uri>[];
      final gps = _LocationStub(const LocationReading(FixStatus.denied));
      final repo = await dashboard(
        tester,
        gps: gps,
        open: (uri) async {
          calls.add(uri);
          return true;
        },
        size: const Size(320, 568),
      );
      expect(gps.reads, 0);
      await tapText(tester, 'Use my location');
      expect(gps.reads, 1);
      expect(find.byTooltip('Location ready'), findsNothing);
      await tapText(tester, 'SOS');
      await tapText(tester, 'Text a contact');
      expect(calls, isEmpty);
      await tapText(tester, 'Choose in Messages');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(calls.single.scheme, 'sms');
      expect(calls.single.queryParameters['body'], isNot(contains('https')));
      await tapText(tester, 'History');
      expect(find.text('SOS draft opened'), findsOneWidget);
      repo.emit(null);
      await tester.pumpAndSettle();
      repo.emit(verifiedUser);
      await tester.pumpAndSettle();
      await tapText(tester, 'History');
      expect(find.text('No activity yet'), findsOneWidget);
    },
  );

  testWidgets(
    'A fresh fix can be attached to a single saved contact by choice',
    (tester) async {
      final calls = <Uri>[];
      final gps = _LocationStub(
        LocationReading.fix(lat: 12.3, lng: 45.6, time: DateTime.now()),
      );
      await dashboard(
        tester,
        gps: gps,
        open: (uri) async {
          calls.add(uri);
          return true;
        },
        contacts: const [
          EmergencyContact(
            id: 'test',
            ownerUid: 'user-1',
            name: 'My Friend',
            phone: '+1 202 555 0145',
            relationship: 'Friend',
          ),
          EmergencyContact(
            id: 'other',
            ownerUid: 'other',
            name: 'Other account',
            phone: '+1 202 555 0135',
            relationship: 'Friend',
          ),
        ],
      );
      await tapText(tester, 'Use my location');
      expect(find.byTooltip('Location ready'), findsOneWidget);
      await tapText(tester, 'SOS');
      await tapText(tester, 'Text a contact');
      expect(find.text('Other account'), findsNothing);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse,
      );
      await tapText(tester, 'Include a map link');
      await tapText(tester, 'My Friend');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(calls.single.path, '+12025550145');
      expect(
        calls.single.queryParameters['body'],
        contains('https://www.google.com/maps'),
      );
      await tapText(tester, 'Map');
      await tapText(tester, 'Open Google Maps');
      expect(calls.last.queryParameters['query'], '12.30000,45.60000');
      await tapText(tester, 'Clear location');
      await tapText(tester, 'Home');
      expect(find.byTooltip('Location ready'), findsNothing);
      await tapText(tester, 'History');
      expect(find.text('Map opened'), findsOneWidget);
      await tapText(tester, 'Clear');
      expect(find.text('No activity yet'), findsOneWidget);
    },
  );

  testWidgets('A failed Messages launch is visible and creates no event', (
    tester,
  ) async {
    final gps = _LocationStub(const LocationReading(FixStatus.off));
    await dashboard(tester, gps: gps, open: (uri) async => false);
    await tapText(tester, 'Community');
    await tester.enterText(
      find.byType(TextField),
      'Can you help me find my bag?',
    );
    await tapText(tester, 'Choose in Messages');
    expect(
      find.text('Could not open Messages. No alert was sent.'),
      findsOneWidget,
    );
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    await tapText(tester, 'History');
    expect(find.text('No activity yet'), findsOneWidget);
  });

  testWidgets(
    'Short screens and a long display name keep the controls reachable',
    (tester) async {
      final gps = _LocationStub(const LocationReading(FixStatus.denied));
      final repo = await dashboard(
        tester,
        gps: gps,
        open: (uri) async => false,
      );
      repo.emit(
        const AuthUser(
          uid: 'long',
          email: 'example@example.org',
          displayName: 'Alexandriaabcdefghijklmnopqrst Long',
          emailVerified: true,
        ),
      );
      await tester.pumpAndSettle();
      for (final size in [
        const Size(320, 568),
        const Size(360, 640),
        const Size(412, 915),
        const Size(844, 390),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        expect(find.text('AL'), findsOneWidget);
        await tester.ensureVisible(find.text('SOS'));
        await tester.pumpAndSettle();
        expect(find.text('SOS').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'Account screen shows Firestore profile, edits name, and signs out',
    (WidgetTester tester) async {
      final authRepo = _FakeAuthRepository(initialUser: verifiedUser);
      final profileRepo = _FakeUserProfileRepository(
        initialProfile: verifiedProfile,
      );
      addTearDown(authRepo.dispose);
      addTearDown(profileRepo.dispose);

      await tester.pumpWidget(
        buildApp(authRepo: authRepo, profileRepo: profileRepo),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Open profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Account settings'));
      await tester.pumpAndSettle();

      expect(find.text('Account & Security'), findsOneWidget);
      expect(find.text('Waleed Ahmed'), findsWidgets);
      expect(find.text('user-1'), findsOneWidget);
      expect(find.text('User'), findsOneWidget);
      expect(find.text('Email Verified'), findsOneWidget);

      // Edit display name
      await tester.tap(find.byTooltip('Edit Display Name'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Waleed Updated');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('Waleed Updated'), findsWidgets);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Waleed Updated'), findsOneWidget);
      await tapText(tester, 'Home');
      expect(find.text('WU'), findsOneWidget);
      await tapText(tester, 'Profile');
      await tapText(tester, 'Sign out');
      await tapText(tester, 'Cancel');
      expect(find.text('Edit profile'), findsOneWidget);
      await tapText(tester, 'Sign out');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign Out'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
    },
  );

  testWidgets('Account screen handles missing Firestore profile gracefully', (
    WidgetTester tester,
  ) async {
    final authRepo = _FakeAuthRepository(initialUser: verifiedUser);
    final profileRepo = _FakeUserProfileRepository();
    addTearDown(authRepo.dispose);
    addTearDown(profileRepo.dispose);

    await tester.pumpWidget(
      buildApp(authRepo: authRepo, profileRepo: profileRepo),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Open profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Account settings'));
    await tester.pumpAndSettle();

    expect(find.text('Cloud Profile Not Found'), findsOneWidget);
    await tester.tap(find.text('Create Profile Record'));
    await tester.pumpAndSettle();

    expect(find.text('user-1'), findsOneWidget);
    expect(find.text('Cloud Profile Not Found'), findsNothing);
  });

  testWidgets('Profile validates names and uses the same name on Home', (
    tester,
  ) async {
    await dashboard(
      tester,
      gps: _LocationStub(const LocationReading(FixStatus.denied)),
      open: (_) async => false,
    );
    await tapText(tester, 'Profile');
    expect(find.text('WA'), findsOneWidget);
    await tapText(tester, 'Edit profile');
    await tester.enterText(find.byType(TextFormField), ' ');
    await tapText(tester, 'Save');
    expect(find.text('Please enter your full name.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '  Ali Khan ');
    await tapText(tester, 'Save');
    expect(find.text('Ali Khan'), findsOneWidget);
    expect(find.text('AK'), findsOneWidget);
    await tapText(tester, 'Home');
    expect(find.text('Hi, Ali'), findsOneWidget);
    expect(find.text('AK'), findsOneWidget);
  });

  testWidgets('Profile shortcuts open and close without sending alerts', (
    tester,
  ) async {
    final opened = <Uri>[];
    await dashboard(
      tester,
      gps: _LocationStub(const LocationReading(FixStatus.denied)),
      open: (uri) async {
        opened.add(uri);
        return true;
      },
    );
    await tapText(tester, 'Profile');
    for (final label in [
      'Medical ID',
      'Emergency QR',
      'Personal safety',
      'Privacy & security',
      'Notifications',
      'Language',
    ]) {
      await tapText(tester, label);
      expect(find.byType(CloseButton), findsOneWidget);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
    }
    expect(opened, isEmpty);
    await tapText(tester, 'Personal safety');
    await tapText(tester, 'Manage contacts');
    expect(find.text('Trusted Emergency Contacts'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapText(tester, 'Privacy & security');
    await tapText(tester, 'Account & Security');
    expect(find.text('Email Verified'), findsOneWidget);
  });

  testWidgets(
    'Profile scrolls safely for long names, larger text and landscape',
    (tester) async {
      final repo = await dashboard(
        tester,
        gps: _LocationStub(const LocationReading(FixStatus.denied)),
        open: (_) async => false,
      );
      repo.emit(
        const AuthUser(
          uid: 'long',
          email: 'sample@example.org',
          displayName: 'Alexandria Long Multiline Name That Needs Space',
          emailVerified: true,
        ),
      );
      await tester.pumpAndSettle();
      await tapText(tester, 'Profile');
      tester.platformDispatcher.textScaleFactorTestValue = 1.45;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final size in [
        const Size(320, 568),
        const Size(412, 915),
        const Size(844, 390),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        expect(find.text('AS'), findsOneWidget);
        for (final label in [
          'Edit profile',
          'Emergency QR',
          'Language',
          'Sign out',
        ]) {
          await tester.ensureVisible(find.text(label));
          await tester.pumpAndSettle();
          expect(find.text(label).hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      }
    },
  );

  testWidgets('Sign Up screen validates fields and has no role picker', (
    WidgetTester tester,
  ) async {
    await openWelcome(tester);
    await tapText(tester, 'Sign in');
    await tapText(tester, 'Register');

    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);
    expect(find.text('Admin'), findsNothing);
    expect(find.text('Responder'), findsNothing);

    await tester.scrollUntilVisible(
      find.widgetWithText(FilledButton, 'Register'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Register'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter your full name.'), findsOneWidget);
  });
}
