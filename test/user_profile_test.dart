import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:lifelink/features/auth/domain/auth_user.dart';
import 'package:lifelink/features/auth/domain/profile_failure.dart';
import 'package:lifelink/features/auth/domain/user_profile.dart';
import 'package:lifelink/features/auth/domain/user_profile_repository.dart';

class _InMemoryUserProfileRepository implements UserProfileRepository {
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

    final now = DateTime.utc(2026, 12, 19, 10, 0);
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
    if (existing == null) {
      throw const ProfileFailure('Profile not found.', code: 'not-found');
    }
    final updated = existing.copyWith(
      displayName: displayName.trim(),
      updatedAt: DateTime.utc(2026, 12, 19, 11, 0),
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

void main() {
  group('UserProfile serialization & role protection', () {
    test('toCreateMap forces role to "user" even if object has elevated role',
        () {
      const profile = UserProfile(
        uid: 'uid-1',
        displayName: '  Waleed Ahmed  ',
        email: '  waleed@lifelink.app  ',
        role: UserRole.admin,
      );

      final map = profile.toCreateMap(
        createdAtValue: 'SERVER_TS',
        updatedAtValue: 'SERVER_TS',
      );

      expect(map.keys.toSet(), {
        'uid',
        'displayName',
        'email',
        'role',
        'createdAt',
        'updatedAt',
      });
      expect(map['uid'], 'uid-1');
      expect(map['displayName'], 'Waleed Ahmed');
      expect(map['email'], 'waleed@lifelink.app');
      expect(map['role'], 'user');
    });

    test('toUpdateDisplayNameMap only includes displayName and updatedAt', () {
      final map = UserProfile.toUpdateDisplayNameMap(
        displayName: '  Updated Name  ',
        updatedAtValue: 'SERVER_TS',
      );

      expect(map.keys.toSet(), {'displayName', 'updatedAt'});
      expect(map['displayName'], 'Updated Name');
    });

    test('fromMap parses valid data and safely falls back on unknown role', () {
      final createdAt = DateTime.utc(2026, 12, 19);
      final profile = UserProfile.fromMap(
        {
          'uid': 'uid-99',
          'displayName': 'Test User',
          'email': 'test@lifelink.app',
          'role': 'super-admin-hacker',
          'createdAt': createdAt,
          'updatedAt': createdAt,
        },
        fallbackUid: 'fallback-uid',
      );

      expect(profile.uid, 'uid-99');
      expect(profile.role, UserRole.user);
      expect(profile.createdAt, createdAt);
    });
  });

  group('ProfileFailure', () {
    test('maps Firestore codes to friendly messages', () {
      expect(
        ProfileFailure.fromCode('permission-denied').message,
        contains('security rules'),
      );
      expect(
        ProfileFailure.fromCode('unavailable').message,
        contains('internet connection'),
      );
    });
  });

  group('UserProfileRepository behavior', () {
    test('createProfileIfMissing does not overwrite existing profile', () async {
      final repo = _InMemoryUserProfileRepository();
      addTearDown(repo.dispose);

      final first = await repo.createProfileIfMissing(
        uid: 'u1',
        displayName: 'Original Name',
        email: 'u1@lifelink.app',
      );
      final second = await repo.createProfileIfMissing(
        uid: 'u1',
        displayName: 'Duplicate Attempt',
        email: 'other@lifelink.app',
      );

      expect(second.displayName, first.displayName);
      expect(second.email, first.email);
      expect(second.createdAt, first.createdAt);
    });

    test('updateDisplayName updates only displayName and updatedAt', () async {
      final repo = _InMemoryUserProfileRepository();
      addTearDown(repo.dispose);

      final initial = await repo.createProfileIfMissing(
        uid: 'u2',
        displayName: 'First Name',
        email: 'u2@lifelink.app',
      );
      await repo.updateDisplayName(uid: 'u2', displayName: 'New Name');
      final updated = await repo.getProfile('u2');

      expect(updated?.displayName, 'New Name');
      expect(updated?.uid, initial.uid);
      expect(updated?.email, initial.email);
      expect(updated?.role, UserRole.user);
      expect(updated?.createdAt, initial.createdAt);
    });
  });
}
