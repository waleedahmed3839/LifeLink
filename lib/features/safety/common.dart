import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/theme_controller.dart';
import '../../../core/brand/brand.dart';
import '../auth/presentation/auth_controller.dart';
import '../sos/presentation/widgets/request_panels.dart';

const platform = MethodChannel('lifelink/device');
final accountIdProvider = Provider<String>(
  (ref) => ref.watch(authStateProvider).asData?.value?.uid ?? '',
);
final settingsProvider = NotifierProvider<Settings, Map<String, bool>>(
  Settings.new,
);

class Settings extends Notifier<Map<String, bool>> {
  @override
  Map<String, bool> build() {
    final uid = ref.watch(accountIdProvider);
    final store = ref.watch(preferencesProvider);
    return {
      for (final key in ['alerts', 'lock', 'roman', 'urdu', 'push'])
        key: store?.getBool('ll.$uid.$key') ?? false,
    };
  }

  Future<bool> change(String key, bool value) async {
    final uid = ref.read(accountIdProvider);
    final store = ref.read(preferencesProvider);
    if (uid.isEmpty) return false;
    if (store != null && !await store.setBool('ll.$uid.$key', value)) {
      return false;
    }
    if (!ref.mounted || ref.read(accountIdProvider) != uid) return false;
    state = {...state, key: value};
    return true;
  }
}

Future<bool> deviceAction(String action, [Map<String, dynamic>? args]) async {
  try {
    return await platform.invokeMethod<bool>(action, args) ?? false;
  } catch (_) {
    return false;
  }
}

Future<void> localNotice(WidgetRef ref, String kind) async {
  if (ref.read(settingsProvider)['alerts'] == true) {
    await deviceAction('notify', {'kind': kind});
  }
}

void toast(BuildContext context, String text) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

Future<bool> confirmAction(
  BuildContext context,
  String title,
  String detail,
  String button,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Text(detail),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Go back'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(90, 48)),
            onPressed: () => Navigator.pop(c, true),
            child: Text(button),
          ),
        ],
      ),
    ) ??
    false;

class PageFrame extends StatelessWidget {
  const PageFrame(this.title, this.children, {super.key, this.action});
  final String title;
  final List<Widget> children;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const CloseButton(),
      title: Text(
        title,
        style: type(
          21,
          tracking: -.6,
          color: context.ink,
          weight: FontWeight.w500,
        ),
      ),
      actions: [?action, const ThemeSwitch(), const SizedBox(width: 10)],
    ),
    body: SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 496),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final child in children)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: child,
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class BoxCard extends StatelessWidget {
  const BoxCard(this.children, {super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => RequestPanel(
    child: Padding(
      padding: const EdgeInsets.all(17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

class Note extends StatelessWidget {
  const Note(this.text, {super.key, this.icon = Icons.info_outline_rounded});
  final String text;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 20, color: context.linkColor),
      const SizedBox(width: 9),
      Expanded(
        child: Text(
          text,
          style: type(14, height: 1.4, color: context.secondaryInk),
        ),
      ),
    ],
  );
}

class TitleLine extends StatelessWidget {
  const TitleLine(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: type(21, weight: FontWeight.w500, tracking: -.5, color: context.ink),
  );
}

class NextRow extends StatelessWidget {
  const NextRow(this.icon, this.title, this.tap, {super.key, this.detail});
  final IconData icon;
  final String title;
  final String? detail;
  final VoidCallback? tap;
  @override
  Widget build(BuildContext context) => RequestPanel(
    child: ListTile(
      leading: Icon(icon, color: context.linkColor),
      onTap: tap,
      title: Text(
        title,
        style: type(16.5, color: context.ink, weight: FontWeight.w500),
      ),
      subtitle: detail == null
          ? null
          : Text(detail!, style: type(14, color: context.secondaryInk)),
      trailing: const Icon(Icons.chevron_right_rounded),
    ),
  );
}

String clockLabel(DateTime time) {
  final t = time.toLocal();
  String pad(int v) => v.toString().padLeft(2, '0');
  return '${pad(t.day)}/${pad(t.month)}   ${pad(t.hour)}:${pad(t.minute)}';
}

final displayNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

enum TextLanguage {
  english(
    'English',
    'SOS! I need urgent help. Please call me now.',
    'Hi, could you help me when you are free?',
  ),
  roman(
    'Roman Urdu',
    'SOS! Mujhe foran madad chahiye. Please abhi call karein.',
    'Salam, jab aap farigh hon to kya meri madad kar sakte hain?',
  ),
  urdu(
    'اردو',
    'مجھے فوری مدد چاہیے۔ براہ کرم ابھی کال کریں۔',
    'السلام علیکم، کیا آپ فارغ ہو کر میری مدد کر سکتے ہیں؟',
  );

  const TextLanguage(this.label, this.urgent, this.general);
  final String label, urgent, general;
}

final messageLanguageProvider = Provider<TextLanguage>((ref) {
  final prefs = ref.watch(settingsProvider);
  return prefs['urdu'] == true
      ? TextLanguage.urdu
      : prefs['roman'] == true
      ? TextLanguage.roman
      : TextLanguage.english;
});
