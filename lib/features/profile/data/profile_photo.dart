import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

final photoStoreProvider = Provider((ref) => const ProfilePhotoStore());

final profilePhotoProvider = FutureProvider.autoDispose
    .family<Uint8List?, String>((ref, uid) async {
      try {
        return await ref.watch(photoStoreProvider).read(uid);
      } catch (_) {
        // A storage outage must not block Home or hide the user's initials.
        return null;
      }
    });

/// Account-specific, local thumbnails. Never store the original gallery path
/// or send image data to the user's Firestore document.
class ProfilePhotoStore {
  const ProfilePhotoStore({this.directory = getApplicationSupportDirectory});
  final Future<Directory> Function() directory;

  Future<File> _file(String uid) async {
    final dir = await directory();
    final key = base64Url.encode(utf8.encode(uid));
    return File('${dir.path}/lifelink-avatar-$key.png');
  }

  Future<Uint8List?> read(String uid) async {
    final file = await _file(uid);
    return await file.exists() ? file.readAsBytes() : null;
  }

  Future<void> remove(String uid) async {
    final file = await _file(uid);
    if (await file.exists()) await file.delete();
  }

  Future<Uint8List?> choose() async {
    final selected = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 768,
      maxHeight: 768,
      requestFullMetadata: false,
    );
    if (selected == null) return null;
    if (await selected.length() > 16 * 1024 * 1024) {
      throw const FormatException('Choose a photo under 16 MB.');
    }
    return selected.readAsBytes();
  }

  Future<void> save(String uid, Uint8List bytes) async {
    // Re-encode just the first frame, limiting dimensions and omitting EXIF.
    final codec = await ui.instantiateImageCodecWithSize(
      await ui.ImmutableBuffer.fromUint8List(bytes),
      getTargetSize: (width, height) => width > height
          ? ui.TargetImageSize(width: width.clamp(1, 384))
          : ui.TargetImageSize(height: height.clamp(1, 384)),
    );
    try {
      final frame = await codec.getNextFrame();
      try {
        final data = await frame.image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        if (data == null) throw const FormatException('Invalid photo');
        final file = await _file(uid);
        final staged = File('${file.path}.tmp');
        await staged.writeAsBytes(data.buffer.asUint8List(), flush: true);
        await staged.rename(file.path);
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }
}
