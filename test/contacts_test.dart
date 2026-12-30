import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lifelink/app/theme/app_theme.dart';
import 'package:lifelink/features/auth/domain/auth_repository.dart';
import 'package:lifelink/features/auth/domain/auth_user.dart';
import 'package:lifelink/features/auth/presentation/auth_controller.dart';
import 'package:lifelink/features/contacts/domain/contact_failure.dart';
import 'package:lifelink/features/contacts/domain/contact_validators.dart';
import 'package:lifelink/features/contacts/domain/contacts_repository.dart';
import 'package:lifelink/features/contacts/domain/emergency_contact.dart';
import 'package:lifelink/features/contacts/presentation/contacts_controller.dart';
import 'package:lifelink/features/contacts/presentation/contacts_screen.dart';

class _FakeAuthRepo implements AuthRepository {
  _FakeAuthRepo(this._user);

  final AuthUser? _user;

  @override
  Stream<AuthUser?> authStateChanges() => Stream.value(_user);

  @override
  AuthUser? get currentUser => _user;

  @override
  Future<AuthUser?> reloadUser() async => _user;

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> signOut() async {}

  @override
  Future<AuthUser> signUp({
    required String name,
    required String email,
    required String password,
  }) =>
      throw UnimplementedError();
}

class _InMemoryContactsRepository implements ContactsRepository {
  final _contacts = <String, List<EmergencyContact>>{};
  final _controllers = <String, StreamController<List<EmergencyContact>>>{};
  int _nextId = 1;

  List<EmergencyContact> _sorted(List<EmergencyContact> list) {
    final copy = [...list];
    copy.sort((a, b) {
      if (a.isPrimary != b.isPrimary) return a.isPrimary ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return copy;
  }

  StreamController<List<EmergencyContact>> _controllerFor(String uid) {
    return _controllers.putIfAbsent(
      uid,
      StreamController<List<EmergencyContact>>.broadcast,
    );
  }

  void _emit(String uid) {
    _controllerFor(uid).add(_sorted(_contacts[uid] ?? const []));
  }

  @override
  Stream<List<EmergencyContact>> watchContacts(String uid) async* {
    yield _sorted(_contacts[uid] ?? const []);
    yield* _controllerFor(uid).stream;
  }

  @override
  Future<EmergencyContact> addContact({
    required String uid,
    required String name,
    required String phone,
    required String relationship,
    bool isPrimary = false,
  }) async {
    final list = _contacts.putIfAbsent(uid, () => []);
    final normalized = ContactValidators.normalizePhone(phone);
    if (list.any((c) => c.normalizedPhone == normalized)) {
      throw const ContactFailure(
        'A contact with this phone number already exists.',
        code: 'already-exists',
      );
    }

    final shouldBePrimary = isPrimary || list.isEmpty;
    if (shouldBePrimary) {
      for (var i = 0; i < list.length; i++) {
        list[i] = list[i].copyWith(isPrimary: false);
      }
    }

    final contact = EmergencyContact(
      id: 'c-${_nextId++}',
      ownerUid: uid,
      name: name.trim(),
      phone: phone.trim(),
      relationship: relationship.trim(),
      isPrimary: shouldBePrimary,
      createdAt: DateTime(2026, 12, 19, 15, 0),
      updatedAt: DateTime(2026, 12, 19, 15, 0),
    );
    list.add(contact);
    _emit(uid);
    return contact;
  }

  @override
  Future<void> updateContact({
    required String uid,
    required EmergencyContact contact,
    required String name,
    required String phone,
    required String relationship,
    required bool isPrimary,
  }) async {
    final list = _contacts.putIfAbsent(uid, () => []);
    final normalized = ContactValidators.normalizePhone(phone);
    if (list.any((c) => c.id != contact.id && c.normalizedPhone == normalized)) {
      throw const ContactFailure(
        'Another contact already uses this phone number.',
        code: 'already-exists',
      );
    }

    final idx = list.indexWhere((c) => c.id == contact.id);
    if (idx == -1) {
      throw const ContactFailure('Contact not found.', code: 'not-found');
    }

    if (isPrimary) {
      for (var i = 0; i < list.length; i++) {
        if (i != idx) list[i] = list[i].copyWith(isPrimary: false);
      }
    }

    list[idx] = list[idx].copyWith(
      name: name.trim(),
      phone: phone.trim(),
      relationship: relationship.trim(),
      isPrimary: isPrimary,
      updatedAt: DateTime(2026, 12, 19, 15, 30),
    );
    _emit(uid);
  }

  @override
  Future<void> setPrimaryContact({
    required String uid,
    required String contactId,
  }) async {
    final list = _contacts[uid] ?? const [];
    if (!list.any((c) => c.id == contactId)) {
      throw const ContactFailure('Contact not found.', code: 'not-found');
    }
    for (var i = 0; i < list.length; i++) {
      list[i] = list[i].copyWith(isPrimary: list[i].id == contactId);
    }
    _emit(uid);
  }

  @override
  Future<void> deleteContact({
    required String uid,
    required String contactId,
  }) async {
    final list = _contacts[uid];
    if (list == null) return;
    list.removeWhere((c) => c.id == contactId);
    _emit(uid);
  }

  void dispose() {
    for (final c in _controllers.values) {
      c.close();
    }
  }
}

void main() {
  const testUser = AuthUser(
    uid: 'user-1',
    email: 'waleed@lifelink.app',
    displayName: 'Waleed Ahmed',
    emailVerified: true,
  );

  group('EmergencyContact serialization', () {
    test('toCreateMap contains only allowed fields and never includes role', () {
      const contact = EmergencyContact(
        id: 'c1',
        ownerUid: 'user-1',
        name: '  Ayesha Khan  ',
        phone: '  +92 300 1234567  ',
        relationship: '  Sister  ',
        isPrimary: true,
      );

      final map = contact.toCreateMap(
        createdAtValue: 'SERVER_TS',
        updatedAtValue: 'SERVER_TS',
      );

      expect(map.keys.toSet(), {
        'ownerUid',
        'name',
        'phone',
        'relationship',
        'isPrimary',
        'createdAt',
        'updatedAt',
      });
      expect(map.containsKey('role'), isFalse);
      expect(map['name'], 'Ayesha Khan');
      expect(map['phone'], '+92 300 1234567');
      expect(map['relationship'], 'Sister');
      expect(map['isPrimary'], isTrue);
    });

    test('toUpdateMap excludes ownerUid and createdAt', () {
      final map = EmergencyContact.toUpdateMap(
        name: 'Dr. Ali',
        phone: '03001234567',
        relationship: 'Doctor',
        isPrimary: false,
        updatedAtValue: 'SERVER_TS',
      );

      expect(map.keys.toSet(), {
        'name',
        'phone',
        'relationship',
        'isPrimary',
        'updatedAt',
      });
    });

    test('fromMap parses fields safely and uses fallback owner UID', () {
      final contact = EmergencyContact.fromMap(
        {
          'name': 'Bilal Ahmed',
          'phone': '+923009876543',
          'relationship': 'Brother',
          'isPrimary': true,
        },
        documentId: 'doc-1',
        fallbackOwnerUid: 'user-9',
      );

      expect(contact.id, 'doc-1');
      expect(contact.ownerUid, 'user-9');
      expect(contact.isPrimary, isTrue);
      expect(contact.normalizedPhone, '+923009876543');
    });
  });

  group('ContactValidators', () {
    test('validates name, phone, and relationship', () {
      expect(ContactValidators.validateName(''), isNotNull);
      expect(ContactValidators.validateName('A'), isNotNull);
      expect(ContactValidators.validateName('Ayesha Khan'), isNull);

      expect(ContactValidators.validatePhone(''), isNotNull);
      expect(ContactValidators.validatePhone('12345'), isNotNull);
      expect(ContactValidators.validatePhone('abc1234567'), isNotNull);
      expect(ContactValidators.validatePhone('+92 300-1234567'), isNull);

      expect(ContactValidators.validateRelationship(''), isNotNull);
      expect(ContactValidators.validateRelationship('Family'), isNull);
    });

    test('normalizes phone numbers consistently', () {
      expect(
        ContactValidators.normalizePhone('+92 (300) 123-4567'),
        '+923001234567',
      );
    });
  });

  group('ContactsRepository behavior', () {
    test('prevents duplicate phone numbers and switches primary contact',
        () async {
      final repo = _InMemoryContactsRepository();
      addTearDown(repo.dispose);

      final first = await repo.addContact(
        uid: 'user-1',
        name: 'Ayesha',
        phone: '+92 300 1112222',
        relationship: 'Family',
      );
      expect(first.isPrimary, isTrue);

      await expectLater(
        () => repo.addContact(
          uid: 'user-1',
          name: 'Ayesha Duplicate',
          phone: '+92-300-1112222',
          relationship: 'Friend',
        ),
        throwsA(isA<ContactFailure>()),
      );

      final second = await repo.addContact(
        uid: 'user-1',
        name: 'Bilal',
        phone: '+92 300 3334444',
        relationship: 'Friend',
        isPrimary: true,
      );

      final current = await repo.watchContacts('user-1').first;
      expect(current.first.id, second.id);
      expect(current.first.isPrimary, isTrue);
      expect(current.last.id, first.id);
      expect(current.last.isPrimary, isFalse);
    });
  });

  group('ContactsScreen widget tests', () {
    Widget buildContactsApp({
      required _InMemoryContactsRepository repo,
      PhoneDialer? dialer,
    }) {
      return ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepo(testUser)),
          contactsRepositoryProvider.overrideWithValue(repo),
          if (dialer != null) phoneDialerProvider.overrideWithValue(dialer),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: ContactsScreen()),
        ),
      );
    }

    testWidgets('shows empty state and adds a new trusted contact',
        (WidgetTester tester) async {
      final repo = _InMemoryContactsRepository();
      addTearDown(repo.dispose);

      await tester.pumpWidget(buildContactsApp(repo: repo));
      await tester.pumpAndSettle();

      expect(find.text('No Trusted Contacts Yet'), findsOneWidget);

      await tester.tap(find.text('Add Trusted Contact'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'Ayesha Khan',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Phone Number'),
        '+92 300 1234567',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Relationship'),
        'Family',
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Add Contact'));
      await tester.pumpAndSettle();

      expect(find.text('Ayesha Khan'), findsOneWidget);
      expect(find.text('Primary'), findsOneWidget);
      expect(find.text('+92 300 1234567'), findsOneWidget);
    });

    testWidgets('calls phone dialer and deletes contact after confirmation',
        (WidgetTester tester) async {
      final repo = _InMemoryContactsRepository();
      addTearDown(repo.dispose);
      final contact = await repo.addContact(
        uid: testUser.uid,
        name: 'Dr. Ali',
        phone: '+92 321 5556666',
        relationship: 'Doctor',
      );

      String? dialedPhone;
      await tester.pumpWidget(
        buildContactsApp(
          repo: repo,
          dialer: (phone) async {
            dialedPhone = phone;
            return true;
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Call'));
      await tester.pumpAndSettle();
      expect(dialedPhone, contact.phone);

      await tester.tap(find.byTooltip('Contact options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await tester.pumpAndSettle();

      expect(find.text('No Trusted Contacts Yet'), findsOneWidget);
    });
  });
}
