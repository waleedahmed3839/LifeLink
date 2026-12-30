import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifelink/features/auth/domain/auth_user.dart';
import 'package:lifelink/features/auth/presentation/auth_controller.dart';
import 'package:lifelink/features/profile/data/profile_photo.dart';
import 'package:lifelink/features/profile/presentation/profile_avatar.dart';

class _Store extends ProfilePhotoStore {
  Uint8List? chosen;
  Uint8List? current;
  bool shouldFail = false;
  int writes = 0;
  @override
  Future<Uint8List?> choose() async => chosen;
  @override
  Future<Uint8List?> read(String uid) async => current;
  @override
  Future<void> save(String uid, Uint8List bytes) async {
    if (shouldFail) throw const FileSystemException();
    expect(uid, 'alice');
    current = bytes;
    writes++;
  }

  @override
  Future<void> remove(String uid) async {
    expect(uid, 'alice');
    current = null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Initials handle one name, whitespace and joined characters', () {
    expect(initialsFor('  Farooq  Hassan  '), 'FH');
    expect(initialsFor('  Fatima  '), 'F');
    expect(initialsFor('Sana bint Ali'), 'SA');
    expect(initialsFor('👩🏽‍💻 Student'), '👩🏽‍💻S');
    expect(initialsFor(' '), 'LL');
  });

  test(
    'Local thumbnails resize, stay separate by account, and can be removed',
    () async {
      final dir = await Directory.systemTemp.createTemp('lifelink-avatar');
      addTearDown(() => dir.delete(recursive: true));
      final store = ProfilePhotoStore(directory: () async => dir);
      final image = await File('previews/Launcher.png').readAsBytes();
      expect(await store.read('alice'), isNull);
      await store.save('alice', image);
      final photo = await store.read('alice');
      expect(photo, isNotNull);
      expect(await store.read('bob'), isNull);
      final codec = await ui.instantiateImageCodec(photo!);
      final frame = await codec.getNextFrame();
      expect(frame.image.width, 384);
      expect(frame.image.height, 384);
      frame.image.dispose();
      codec.dispose();
      await store.save('bob', image);
      await store.save('alice', image);
      await store.remove('alice');
      expect(await store.read('alice'), isNull);
      expect(await store.read('bob'), isNotNull);
      expect(dir.listSync().length, 1);
    },
  );

  testWidgets(
    'Choosing, cancelling, and removing a photo refreshes both avatars',
    (tester) async {
      final store = _Store();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            photoStoreProvider.overrideWithValue(store),
            authStateProvider.overrideWith(
              (_) => Stream.value(
                const AuthUser(
                  uid: 'alice',
                  email: 'alice@example.org',
                  displayName: 'Alice Ali',
                  emailVerified: true,
                ),
              ),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (_, ref, _) {
                  final user = ref.watch(authStateProvider).asData?.value;
                  if (user == null) return const SizedBox.shrink();
                  return Column(
                    children: [
                      ProfileAvatar(uid: user.uid, name: user.effectiveName),
                      ProfileAvatar(
                        uid: user.uid,
                        name: user.effectiveName,
                        onOpen: () {},
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('AA'), findsNWidgets(2));
      Future<void> change(String label) async {
        await tester.tap(find.byTooltip('Change profile photo'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      await change('Cancel');
      await change('Choose from gallery');
      expect(store.writes, 0);
      store.chosen = File('previews/Launcher.png').readAsBytesSync();
      await change('Choose from gallery');
      expect(store.writes, 1);
      expect(find.byType(Image), findsNWidgets(2));
      await change('Remove photo');
      expect(find.text('AA'), findsNWidgets(2));
      expect(store.current, isNull);
      store.shouldFail = true;
      await change('Choose from gallery');
      expect(find.textContaining('Could not use that photo'), findsOneWidget);
      expect(find.text('AA'), findsNWidgets(2));
    },
  );
}
