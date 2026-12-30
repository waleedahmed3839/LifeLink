import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../auth/domain/auth_user.dart';
import '../auth/presentation/user_profile_controller.dart';
import '../sos/presentation/widgets/request_panels.dart';
import 'common.dart';
import 'personal.dart';

Future<bool> updatePushArea(WidgetRef ref, int? area) async {
  final uid = ref.read(accountIdProvider);
  if (uid.isEmpty) return false;
  final doc = ref.read(firestoreProvider).collection('push_devices').doc(uid);
  try {
    final token = await platform
        .invokeMethod<String>('token')
        .timeout(const Duration(seconds: 10));
    if (token == null ||
        !ref.context.mounted ||
        uid != ref.read(accountIdProvider)) {
      return false;
    }
    await doc
        .set({
          'token': token,
          'area': area,
          'updatedAt': FieldValue.serverTimestamp(),
        })
        .timeout(const Duration(seconds: 10));
    if (!ref.context.mounted || uid != ref.read(accountIdProvider)) {
      return false;
    }
    return await deviceAction('enablePush', {'uid': uid});
  } catch (_) {
    return false;
  }
}

class PrivacyPage extends ConsumerWidget {
  const PrivacyPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lock = ref.watch(settingsProvider)['lock']!;
    final role = ref.watch(userProfileProvider).asData?.value?.role;
    return PageFrame('Privacy & security', [
      RequestPanel(
        child: SwitchListTile(
          value: lock,
          title: const Text('Lock Medical ID and QR'),
          subtitle: const Text(
            'Use your Android screen lock when opening the card or returning from another app.',
          ),
          onChanged: (v) async {
            final verified = await deviceAction('authenticate');
            if (!context.mounted) return;
            if (!verified) {
              toast(
                context,
                'Set up a screen lock on your phone and confirm it.',
              );
              return;
            }
            await ref.read(settingsProvider.notifier).change('lock', v);
          },
        ),
      ),
      const Note(
        'Medical ID stays on this device after sign-out. To delete it, open Medical ID and choose Remove from phone.',
      ),
      NextRow(
        Icons.manage_accounts_outlined,
        'Account & Security',
        () => context.replace(AppRoutes.account),
      ),
      if (role == UserRole.user)
        NextRow(
          Icons.health_and_safety_outlined,
          'Apply as a responder',
          () => context.push(AppRoutes.apply),
        ),
      const Note(
        'Live updates stop when you leave the SOS screen. Cancel or resolve the request to remove the last position from the alert.',
        icon: Icons.share_location,
      ),
    ]);
  }
}

class NotificationPage extends ConsumerStatefulWidget {
  const NotificationPage({super.key});
  @override
  ConsumerState<NotificationPage> createState() => _Notifications();
}

class _Notifications extends ConsumerState<NotificationPage> {
  bool busy = false;
  String? feedback;
  Future<void> change(bool push, bool enabled) async {
    setState(() {
      busy = true;
      feedback = null;
    });
    final uid = ref.read(accountIdProvider);
    try {
      if (enabled && !await deviceAction('permission')) {
        feedback = 'Allow LifeLink notifications in phone settings.';
        return;
      }
      if (!mounted || ref.read(accountIdProvider) != uid) return;
      if (push) {
        if (enabled) {
          if (!await updatePushArea(ref, null)) {
            feedback = 'Could not register. Check Google Play services, your network and Step 7 rules.';
            return;
          }
          feedback = 'Device registered. Remote delivery also needs the sender service.';
        } else {
          await deviceAction('disablePush');
          if (!mounted) return;
          await ref.read(settingsProvider.notifier).change('push', false);
          await ref
              .read(firestoreProvider)
              .collection('push_devices')
              .doc(uid)
              .delete()
              .timeout(const Duration(seconds: 8));
        }
      } else {
        final active = ref.read(checkProvider);
        if (!enabled) {
          await deviceAction('cancel', {'uid': uid});
        } else if (active != null) {
          await deviceAction('schedule', {'uid': uid, 'time': active.end});
        }
      }
      if (mounted && uid == ref.read(accountIdProvider)) {
        await ref
            .read(settingsProvider.notifier)
            .change(push ? 'push' : 'alerts', enabled);
      }
    } catch (_) {
      feedback = 'Could not confirm the server update. Check your connection.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(settingsProvider);
    return PageFrame('Notifications', [
      RequestPanel(
        child: SwitchListTile(
          title: const Text('Phone alerts'),
          subtitle: const Text(
            'Check-in reminders and SOS updates while the matching screen is open.',
          ),
          value: prefs['alerts']!,
          onChanged: busy ? null : (v) => change(false, v),
        ),
      ),
      OutlinedButton.icon(
        icon: const Icon(Icons.notifications_active_outlined),
        onPressed: busy || !prefs['alerts']!
            ? null
            : () async {
                final ok = await deviceAction('notify', {'kind': 'test'});
                if (context.mounted) {
                  toast(
                    context,
                    ok
                        ? 'Test sent to the notification tray.'
                        : 'Allow notifications in Android settings.',
                  );
                }
              },
        label: const Text('Test notification'),
      ),
      RequestPanel(
        child: SwitchListTile(
          title: const Text('Remote push • optional'),
          subtitle: const Text(
            'Register this phone with Firebase. Going online registers your approximate area for nearby alerts for up to 30 minutes. Go offline to clear it.',
          ),
          value: prefs['push']!,
          onChanged: busy ? null : (v) => change(true, v),
        ),
      ),
      const Note(
        'Remote push needs the separate LifeLink sender service. The two-phone dashboard works without it. Turn push off and back on to refresh registration.',
      ),
      if (busy) const LinearProgressIndicator(),
      if (feedback != null) Note(feedback!),
    ]);
  }
}

class LanguagePage extends ConsumerWidget {
  const LanguagePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(messageLanguageProvider);
    return PageFrame('Language', [
      const TitleLine('Message language'),
      const Note(
        'Choose the language of SOS and community text drafts. Menus stay in English. You can edit every draft before sending.',
      ),
      for (final v in TextLanguage.values)
        RequestPanel(
          child: ListTile(
            title: Text(v.label),
            subtitle: Text(
              v.urgent,
              textDirection: v == TextLanguage.urdu
                  ? TextDirection.rtl
                  : TextDirection.ltr,
            ),
            trailing: Icon(
              language == v ? Icons.check_circle : Icons.radio_button_unchecked,
            ),
            onTap: () async {
              final settings = ref.read(settingsProvider.notifier);
              await settings.change('roman', v == TextLanguage.roman);
              if (context.mounted) {
                await settings.change('urdu', v == TextLanguage.urdu);
              }
            },
          ),
        ),
    ]);
  }
}
