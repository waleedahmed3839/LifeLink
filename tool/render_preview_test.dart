// Flutter renders real widgets for review and exports the Android legacy icons.
import 'dart:async';
import 'dart:io';
import 'dart:convert';

import 'package:lifelink/features/safety/common.dart';
import 'package:lifelink/features/contacts/presentation/contacts_controller.dart';
import 'package:lifelink/features/safety/records.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifelink/app/app.dart';
import 'package:lifelink/core/brand/brand.dart';
import 'package:lifelink/features/auth/domain/auth_user.dart';
import 'package:lifelink/features/auth/domain/user_profile.dart';
import 'package:lifelink/features/auth/presentation/auth_controller.dart';
import 'package:lifelink/features/auth/presentation/user_profile_controller.dart';

import 'package:lifelink/features/sos/data/firestore_sos_repository.dart';
import 'package:lifelink/features/map/presentation/location_controller.dart';

import 'package:lifelink/features/responder/data/firestore_responder_repository.dart';
import 'package:lifelink/features/sos/domain/sos_request.dart';

import '../test/sos_fixture.dart';
import '../test/responder_fixture.dart';

const names = [
  'Splash',
  'Welcome',
  'Sign in',
  'Register',
  'Home',
  'Profile',
  'SOS',
  'Pending',
  'Responder',
  'Assignment',
  'Accepted',
  'MedicalID',
  'QR',
  'Safety',
  'Admin',
];
const modes = ['light', 'dark'];
const preview = 'build/option-c';
const sample = AuthUser(
  uid: 'test',
  email: 'demo@example.org',
  displayName: 'Farooq Hassan',
  emailVerified: true,
);

Future<void> save(ui.Image image, String fileName) async {
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File(fileName);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes!.buffer.asUint8List());
}

void caption(
  Canvas canvas,
  Offset point,
  String text, {
  double size = 19,
  Color color = midnight,
}) {
  final t = TextPainter(
    text: TextSpan(
      text: text,
      style: type(size, color: color, weight: FontWeight.w500),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  t.paint(canvas, point - Offset(t.width / 2, 0));
  t.dispose();
}

void drawPhone(Canvas c, ui.Image image, Rect dest) {
  final r = RRect.fromRectAndRadius(dest, Radius.circular(dest.width * .066));
  c.drawShadow(Path()..addRRect(r), const Color(0x4429425d), 7, false);
  c.save();
  c.clipRRect(r);
  c.drawImageRect(
    image,
    Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    dest,
    Paint()..filterQuality = FilterQuality.high,
  );
  c.restore();
}

Future<void> board(List<List<ui.Image>> images, {int? page}) async {
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  final single = page != null;
  final double width = single ? 850 : 40 + 320.0 * names.length;
  final double height = single ? 904 : 1480;
  final scale = single ? 1.5 : 1.0;
  c.scale(scale);
  c.drawColor(const Color(0xffdeedf9), BlendMode.src);
  if (single) {
    for (final mode in [0, 1]) {
      final x = 30 + mode * 406.0;
      caption(
        c,
        Offset(x + 192, 16),
        '${(page + 1).toString().padLeft(2, '0')}   ${mode == 0 ? "Light" : "Dark"} Mode',
        size: 26,
      );
      drawPhone(c, images[mode][page], Rect.fromLTWH(x, 64, 384, 810));
    }
  } else {
    caption(c, Offset(width / 2, 24), 'LifeLink     /     Option C', size: 26);
    for (var i = 0; i < names.length; i++) {
      final x = 32 + i * 320.0;
      caption(
        c,
        Offset(x + 148, 80),
        '${(i + 1).toString().padLeft(2, '0')}   ${names[i]}',
      );
      for (final mode in [0, 1]) {
        drawPhone(
          c,
          images[mode][i],
          Rect.fromLTWH(x, 124 + 661.0 * mode, 296, 624.375),
        );
      }
    }
  }
  final pic = rec.endRecording();
  final image = await pic.toImage(
    (width * scale).round(),
    (height * scale).round(),
  );
  await save(
    image,
    '$preview/${single ? "${(page + 1).toString().padLeft(2, '0')}-${names[page].replaceAll(" ", "")}" : "Overview"}.png',
  );
  image.dispose();
  pic.dispose();
}

Future<void> icon(int size, String filename) async {
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.scale(size / 384);
  c.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 384, 384),
      const Radius.circular(84),
    ),
    Paint()..color = midnight,
  );
  c.translate(50, 76);
  const HeartMark(Colors.white).paint(c, const Size(284, 232));
  final pic = rec.endRecording();
  final image = await pic.toImage(size, size);
  await save(image, filename);
  image.dispose();
  pic.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('DMSans');
    for (final face in ['400Regular', '500Medium', '600SemiBold']) {
      font.addFont(rootBundle.load('assets/fonts/DMSans_$face.ttf'));
    }
    await font.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  testWidgets('Render the entry flow, Home, Profile and SOS in both themes', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(384, 810);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 16);
    addTearDown(tester.view.reset);
    final previous = debugDisableShadows;
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = previous);
    final all = <List<ui.Image>>[];
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    for (final mode in modes) {
      tester.platformDispatcher.platformBrightnessTestValue = mode == 'dark'
          ? Brightness.dark
          : Brightness.light;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(platform, (call) async {
        if (call.method == 'readCard') {
          return jsonEncode({
            'Name': 'Farooq Hassan',
            'Blood group': 'O+',
            'Allergies': 'Sample allergy',
            'Conditions': '',
            'Medication': '',
            'Emergency phone': '',
          });
        }
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(platform, null));
      final imgs = <ui.Image>[];
      late GlobalKey capture;
      final reply = StreamController<SosUpdate?>.broadcast();
      final repo = TestSosRepository()..events = reply.stream;
      Future<void> open(
        bool verified, {
        bool responder = false,
        bool admin = false,
      }) async {
        capture = GlobalKey();
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              displayNowProvider.overrideWithValue(
                () => DateTime(2026, 12, 30, 9, 32),
              ),
              contactsProvider.overrideWith((_) => Stream.value(const [])),
              rowsProvider.overrideWith((_, key) {
                final stamp = Timestamp.fromDate(DateTime(2026, 12, 30, 9, 30));
                return Stream.value(<RowData>[
                  (
                    id: 'example',
                    data: {
                      'createdAt': stamp,
                      'category': 'accident',
                      'kind': 'closure',
                      'name': 'Sara Ahmed',
                      'email': 'sara@example.org',
                    },
                  ),
                ]);
              }),
              sosRepositoryProvider.overrideWithValue(
                responder ? TestSosRepository() : repo,
              ),
              responderRepositoryProvider.overrideWithValue(
                TestResponderRepository(),
              ),
              deviceLocationProvider.overrideWithValue(const TestPosition()),
              authStateProvider.overrideWith(
                (_) => Stream<AuthUser?>.value(verified ? sample : null),
              ),
              userProfileProvider.overrideWith(
                (_) => Stream.value(
                  UserProfile(
                    role: admin
                        ? UserRole.admin
                        : responder
                        ? UserRole.responder
                        : UserRole.user,
                    uid: 'test',
                    email: 'demo@example.org',
                    displayName: 'Farooq Hassan',
                  ),
                ),
              ),
            ],
            child: RepaintBoundary(key: capture, child: const LifeLinkApp()),
          ),
        );
        await tester.pump();
      }

      Future<void> shoot(String label) async {
        expect(find.text(label), findsOneWidget);
        expect(tester.takeException(), isNull);
        final boundary =
            capture.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          imgs.add(await boundary.toImage(pixelRatio: 2));
        });
      }

      await open(false);
      await tester.pump(const Duration(milliseconds: 710));
      await shoot('Emergency & community assistance');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      await shoot('Stay connected.');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      await shoot('Welcome back');
      await tester.tap(find.text('Register'));
      await tester.pumpAndSettle();
      await shoot('Create account');
      await open(true);
      await tester.pumpAndSettle();
      await shoot('Hi, Farooq');
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Sign out').hitTestable(), findsOneWidget);
      await shoot('Edit profile');
      for (final label in ['Home', 'SOS', 'Road accident', 'Use my location']) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      await shoot('What happened?');
      for (final label in ['Review request', 'Confirm & save']) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      reply.add(const SosUpdate(SosStage.pending));
      await tester.pumpAndSettle();
      await shoot('Pending request');
      reply.add(
        const SosUpdate(SosStage.accepted, responderName: 'Sara Ahmed'),
      );
      await tester.pumpAndSettle();
      await shoot('Request accepted');
      final receipt = imgs.removeLast();
      await reply.close();
      await open(true, responder: true);
      await tester.pumpAndSettle();
      for (final label in ['Profile', 'Responder dashboard', 'Go online']) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      await shoot('Incoming requests');
      await tester.tap(find.text('Accept').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm acceptance'));
      await tester.pumpAndSettle();
      await shoot('Your assignment');
      imgs.add(receipt);
      Future<void> press(String label) async {
        final target = find.text(label).first;
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await open(true);
      await tester.pumpAndSettle();
      await press('Profile');
      await press('Medical ID');
      await shoot('Edit card');
      await press('Show emergency QR');
      await press('Generate QR');
      await shoot('Scan to read');
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      await press('Personal safety');
      await shoot('Start timer');
      await open(true, admin: true);
      await tester.pumpAndSettle();
      await press('Profile');
      await press('Admin dashboard');
      await shoot('Responder applications');
      all.add(imgs);
      await tester.pumpWidget(const SizedBox.shrink());
    }
    debugDisableShadows = previous;
    await tester.runAsync(() async {
      await board(all);
      for (var page = 0; page < names.length; page++) {
        await board(all, page: page);
      }
      for (final img in all.expand((e) => e)) {
        img.dispose();
      }
    });
  });

  testWidgets('Export Logo 01 for Android legacy launchers', (tester) async {
    await tester.runAsync(() async {
      await icon(512, '$preview/Launcher.png');
      for (final pair in {
        'mdpi': 48,
        'hdpi': 72,
        'xhdpi': 96,
        'xxhdpi': 144,
        'xxxhdpi': 192,
      }.entries) {
        await icon(
          pair.value,
          'android/app/src/main/res/mipmap-${pair.key}/ic_launcher.png',
        );
      }
    });
  });
}
