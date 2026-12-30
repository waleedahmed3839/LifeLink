import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/brand/brand.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/profile_photo.dart';

String initialsFor(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (words.isEmpty) return 'LL';
  return [
    words.first,
    if (words.length > 1) words.last,
  ].map((word) => word.characters.first).join().toUpperCase();
}

enum _PhotoAction { choose, remove }

/// In the header this opens Profile. On Profile it opens the photo picker.
class ProfileAvatar extends ConsumerStatefulWidget {
  const ProfileAvatar({
    required this.uid,
    required this.name,
    this.onOpen,
    super.key,
  });
  final String? uid;
  final String name;
  final VoidCallback? onOpen;

  @override
  ConsumerState<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends ConsumerState<ProfileAvatar> {
  bool _busy = false;

  Future<void> _change(String uid, bool hasPhoto) async {
    final action = await showModalBottomSheet<_PhotoAction>(
      context: context,
      showDragHandle: true,
      useRootNavigator: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  'Profile photo',
                  style: type(23, color: ctx.ink, weight: FontWeight.w500),
                ),
                subtitle: const Text('Saved on this device for this account.'),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from gallery'),
                onTap: () => Navigator.pop(ctx, _PhotoAction.choose),
              ),
              if (hasPhoto)
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('Remove photo'),
                  textColor: ctx.linkColor,
                  iconColor: ctx.linkColor,
                  onTap: () => Navigator.pop(ctx, _PhotoAction.remove),
                ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null || widget.uid != uid) return;
    final store = ref.read(photoStoreProvider);
    setState(() => _busy = true);
    try {
      if (action == _PhotoAction.remove) {
        await store.remove(uid);
      } else {
        final bytes = await store.choose();
        if (!mounted ||
            bytes == null ||
            ref.read(authStateProvider).asData?.value?.uid != uid) {
          return;
        }
        await store.save(uid, bytes);
      }
      if (mounted) ref.invalidate(profilePhotoProvider(uid));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            action == _PhotoAction.remove
                ? 'Unable to remove this photo.'
                : 'Could not use that photo. Try a smaller JPG or PNG.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final small = widget.onOpen != null;
    final uid = widget.uid;
    final bytes = uid == null
        ? null
        : ref.watch(profilePhotoProvider(uid)).asData?.value;
    final size = small ? 46.0 : 84.0;
    final fallback = Padding(
      padding: const EdgeInsets.all(5),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          initialsFor(widget.name),
          style: type(
            small ? 19 : 32,
            color: small ? context.ink : const Color(0xff0d2035),
            weight: small ? FontWeight.w500 : FontWeight.w400,
          ),
        ),
      ),
    );
    return Tooltip(
      message: small ? 'Open profile' : 'Change profile photo',
      child: Semantics(
        button: true,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap:
              widget.onOpen ??
              (_busy || uid == null ? null : () => _change(uid, bytes != null)),
          child: Stack(
            children: [
              Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.dim
                      ? (small
                            ? const Color(0xff44596e)
                            : const Color(0xffa6c4df))
                      : const Color(0xffcce4f6),
                ),
                child: bytes == null
                    ? fallback
                    : Image.memory(
                        bytes,
                        fit: BoxFit.cover,
                        width: size,
                        height: size,
                        errorBuilder: (_, _, _) => fallback,
                      ),
              ),
              if (!small)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 30,
                    height: 30,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: crimson,
                      shape: BoxShape.circle,
                      border: Border.all(color: context.cardFill, width: 1.5),
                    ),
                    child: _busy
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          )
                        : const Icon(
                            Icons.photo_camera_outlined,
                            size: 17,
                            color: Colors.white,
                          ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
