import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr/qr.dart';

import '../../../core/brand/artwork.dart';
import '../../../core/brand/brand.dart';
import '../auth/presentation/user_profile_controller.dart';
import '../contacts/presentation/contacts_controller.dart';
import '../contacts/domain/contact_validators.dart';
import 'common.dart';

const bloodGroups = [
  'Unknown',
  'A+',
  'A−',
  'B+',
  'B−',
  'O+',
  'O−',
  'AB+',
  'AB−',
];
const fields = [
  'Name',
  'Blood group',
  'Allergies',
  'Conditions',
  'Medication',
  'Emergency phone',
];

String cardText(Map<String, String> card, Set<String> selected) => [
  'LifeLink / Self-reported',
  for (final key in fields)
    if (selected.contains(key) && (card[key] ?? '').isNotEmpty)
      '$key: ${card[key]}',
].join('\n');

class MedicalPage extends ConsumerStatefulWidget {
  const MedicalPage({super.key, this.qr = false});
  final bool qr;
  @override
  ConsumerState<MedicalPage> createState() => _MedicalPageState();
}

class _MedicalPageState extends ConsumerState<MedicalPage>
    with WidgetsBindingObserver {
  final editors = {for (final key in fields) key: TextEditingController()};
  final selected = <String>{'Name', 'Blood group'};
  Map<String, String>? data;
  bool waiting = true,
      locked = false,
      error = false,
      editing = false,
      busy = false,
      reveal = false,
      erased = false;
  String group = bloodGroups.first;
  late final String uid;
  @override
  void initState() {
    super.initState();
    uid = ref.read(accountIdProvider);
    WidgetsBinding.instance.addObserver(this);
    load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final c in editors.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && !waiting && mounted) {
      setState(() {
        reveal = false;
        if (ref.read(settingsProvider)['lock'] == true) {
          locked = true;
          data = null;
          editing = false;
          for (final c in editors.values) {
            c.clear();
          }
        }
      });
    }
  }

  bool get valid =>
      mounted && uid.isNotEmpty && ref.read(accountIdProvider) == uid;
  Future<void> load() async {
    setState(() {
      waiting = true;
      error = false;
    });
    try {
      final ok =
          ref.read(settingsProvider)['lock'] != true ||
          await deviceAction('authenticate');
      if (!valid) return;
      if (!ok) {
        locked = true;
        return;
      }
      locked = false;
      final raw = await platform.invokeMethod<String>('readCard', {'uid': uid});
      if (!valid) return;
      data = raw == null
          ? null
          : Map<String, String>.from(jsonDecode(raw) as Map);
      if (data == null && !widget.qr) startEdit();
    } catch (_) {
      error = true;
    } finally {
      if (mounted) setState(() => waiting = false);
    }
  }

  void startEdit() {
    final name =
        ref.read(userProfileProvider).asData?.value?.effectiveName ?? '';
    for (final key in fields) {
      editors[key]!.text = data?[key] ?? (key == 'Name' ? name : '');
    }
    group = data?['Blood group'] ?? bloodGroups.first;
    setState(() {
      editing = true;
      reveal = false;
      erased = false;
    });
  }

  Future<void> save() async {
    final next = {
      for (final e in editors.entries)
        e.key: e.value.text.trim().replaceAll(RegExp(r'[\r\n]+'), ' '),
      'Blood group': group,
    };
    if (next['Name']!.isEmpty) {
      toast(context, 'Enter a name for your card.');
      return;
    }
    final phone = next['Emergency phone']!;
    if (phone.isNotEmpty && ContactValidators.validatePhone(phone) != null) {
      toast(context, 'Check the emergency phone number.');
      return;
    }
    setState(() => busy = true);
    final ok = await deviceAction('writeCard', {
      'uid': uid,
      'value': jsonEncode(next),
    });
    if (!valid) return;
    setState(() {
      busy = false;
      if (ok) {
        data = next;
        editing = false;
      }
    });
    if (!ok && mounted) {
      toast(context, 'Could not save on this phone. Try again.');
    }
  }

  Future<void> remove() async {
    if (!await confirmAction(
          context,
          'Remove Medical ID?',
          'This deletes your saved card on this device.',
          'Remove',
        ) ||
        !valid) {
      return;
    }
    final ok = await deviceAction('removeCard', {'uid': uid});
    if (!valid) return;
    if (ok) {
      for (final e in editors.values) {
        e.clear();
      }
      setState(() {
        data = null;
        reveal = false;
        erased = true;
      });
    } else if (mounted) {
      toast(context, 'The card could not be removed.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(accountIdProvider);
    if (uid != account || uid.isEmpty) return const SizedBox.shrink();
    final card = data;
    final hasData = card != null;
    final doctor = widget.qr ? 'Emergency QR' : 'Medical ID';
    if (waiting || locked || error) {
      return PageFrame(doctor, [
        Note(
          waiting
              ? 'Opening your card…'
              : locked
              ? 'Unlock with your phone screen lock to continue.'
              : 'Could not open local storage. Try again on your Android phone.',
        ),
        if (!waiting)
          FilledButton(
            onPressed: load,
            child: Text(locked ? 'Unlock' : 'Try again'),
          ),
      ]);
    }
    if (editing) {
      final contacts =
          ref
              .watch(contactsProvider)
              .asData
              ?.value
              .where((c) => c.ownerUid == uid)
              .toList() ??
          [];
      final primary =
          contacts.where((c) => c.isPrimary).firstOrNull ??
          contacts.firstOrNull;
      return PageFrame(doctor, [
        const Note(
          'Saved on this phone for this account. Use sample details for the expo.',
          icon: Icons.lock_outline_rounded,
        ),
        for (final key in fields)
          if (key == 'Blood group')
            DropdownButtonFormField<String>(
              initialValue: group,
              decoration: const InputDecoration(labelText: 'Blood group'),
              items: [
                for (final value in bloodGroups)
                  DropdownMenuItem(value: value, child: Text(value)),
              ],
              onChanged: (v) => setState(() => group = v!),
            )
          else
            TextField(
              controller: editors[key],
              maxLength: key == 'Name'
                  ? 80
                  : key == 'Emergency phone'
                  ? 25
                  : 88,
              keyboardType: key == 'Emergency phone'
                  ? TextInputType.phone
                  : TextInputType.text,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: key,
                hintText: key == 'Name' ? 'Name on card' : 'Optional',
                counterText: '',
              ),
            ),
        if (primary != null)
          TextButton.icon(
            onPressed: () => editors['Emergency phone']!.text = primary.phone,
            icon: const Icon(Icons.contact_phone_outlined),
            label: Text('Use ${primary.name} as contact'),
          ),
        FilledButton(
          onPressed: busy ? null : save,
          child: const Text('Save Medical ID'),
        ),
        if (hasData)
          TextButton(
            onPressed: busy ? null : () => setState(() => editing = false),
            child: const Text('Cancel'),
          ),
      ]);
    }
    if (card == null) {
      return PageFrame(doctor, [
        Note(
          erased ? 'Your card was removed.' : 'Create a card first, then choose exactly what the QR code will contain.',
        ),
        FilledButton(
          onPressed: startEdit,
          child: const Text('Create Medical ID'),
        ),
      ]);
    }
    final qrText = cardText(card, selected);
    return PageFrame(doctor, [
      if (!widget.qr) ...[
        Material(
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          color: midnight,
          child: CustomPaint(
            painter: const Contours(true, panel: true),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const LinkedHeart(width: 32),
                      const SizedBox(width: 9),
                      Text(
                        'LifeLink',
                        style: type(
                          20,
                          color: Colors.white,
                          weight: FontWeight.w500,
                        ),
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.medical_information_outlined,
                        color: Colors.white,
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Text(
                    card['Name']!,
                    style: type(
                      28,
                      color: Colors.white,
                      weight: FontWeight.w500,
                      tracking: -.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Blood group   ${card['Blood group']}',
                    style: type(17, color: const Color(0xffd8eaff)),
                  ),
                ],
              ),
            ),
          ),
        ),
        BoxCard([
          for (final key in fields.skip(2)) ...[
            Text(key, style: type(14, color: context.secondaryInk)),
            const SizedBox(height: 4),
            Text(
              card[key]?.isNotEmpty == true ? card[key]! : 'Not provided',
              style: type(18, color: context.ink, weight: FontWeight.w500),
            ),
            if (key != fields.last) const Divider(height: 26),
          ],
        ]),
        const Note(
          'Self-reported details. Check the card before showing it to anyone.',
        ),
        FilledButton.icon(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MedicalPage(qr: true)),
          ),
          icon: const Icon(Icons.qr_code_2),
          label: const Text('Show emergency QR'),
        ),
        OutlinedButton(onPressed: startEdit, child: const Text('Edit card')),
        TextButton(onPressed: remove, child: const Text('Remove from phone')),
      ] else if (!reveal) ...[
        const TitleLine('Choose what to share'),
        const Note(
          'Anyone who scans the code can read and copy the selected details. No internet is needed.',
        ),
        BoxCard([
          for (final key in fields)
            if (card[key]?.isNotEmpty == true)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(key),
                subtitle: Text(card[key]!),
                value: selected.contains(key),
                onChanged: (v) => setState(() {
                  if (v == true) {
                    selected.add(key);
                  } else {
                    selected.remove(key);
                  }
                }),
              ),
        ]),
        FilledButton(
          onPressed: qrText.contains('\n') && utf8.encode(qrText).length <= 1200
              ? () => setState(() => reveal = true)
              : null,
          child: const Text('Generate QR'),
        ),
        if (utf8.encode(qrText).length > 1200)
          const Note('Select fewer fields to fit this code.'),
      ] else ...[
        const TitleLine('Scan to read'),
        Container(
          color: Colors.white,
          child: AspectRatio(
            aspectRatio: 1,
            child: CustomPaint(painter: MedicalQrPainter(qrText)),
          ),
        ),
        OutlinedButton(
          onPressed: () => setState(() => reveal = false),
          child: const Text('Hide QR'),
        ),
        BoxCard([
          Text(qrText, style: type(16, height: 1.6, color: context.ink)),
        ]),
      ],
    ]);
  }
}

class MedicalQrPainter extends CustomPainter {
  MedicalQrPainter(this.text)
    : image = QrImage(
        QrCode.fromData(data: text, errorCorrectLevel: QrErrorCorrectLevel.M),
      );
  final String text;
  final QrImage image;
  @override
  void paint(Canvas canvas, Size size) {
    final n = image.moduleCount;
    final s = size.shortestSide / (n + 8);
    final paint = Paint()
      ..isAntiAlias = false
      ..color = Colors.black;
    for (var row = 0; row < n; row++) {
      for (var col = 0; col < n; col++) {
        if (image.isDark(row, col)) {
          canvas.drawRect(
            Rect.fromLTRB(
              (col + 4) * s,
              (row + 4) * s,
              (col + 5) * s,
              (row + 5) * s,
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(MedicalQrPainter oldDelegate) => oldDelegate.text != text;
}
