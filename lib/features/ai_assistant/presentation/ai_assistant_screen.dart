import 'package:flutter/material.dart';

import '../../../core/brand/brand.dart';
import '../../safety/common.dart';
import '../../sos/domain/sos_request.dart';
import '../../sos/presentation/widgets/request_panels.dart';

// This matcher only helps locate the right menu item. It never diagnoses, ranks
// severity, places a call, or selects an option without confirmation.
const keywords = {
  EmergencyType.accident: [
    'accident',
    'crash',
    'collision',
    'bike',
    'traffic',
    'takkar',
    'hadsa',
    'hadsa hua',
    'حادثہ',
    'ٹکر',
  ],
  EmergencyType.fire: [
    'fire',
    'smoke',
    'burning',
    'flames',
    'aag',
    'dhua',
    'dhuan',
    'آگ',
    'دھواں',
  ],
  EmergencyType.medical: [
    'medical',
    'faint',
    'unconscious',
    'bleeding',
    'ambulance',
    'injury',
    'injured',
    'behosh',
    'khoon',
    'tabiyat',
    'خون',
    'بے ہوش',
    'ایمبولینس',
  ],
  EmergencyType.safety: [
    'unsafe',
    'stalking',
    'followed',
    'threat',
    'robbery',
    'attack',
    'harassment',
    'peecha',
    'khatra',
    'chori',
    'خطرہ',
    'پیچھا',
    'چوری',
  ],
};
List<EmergencyType> suggestedTypes(String text) {
  final cleaned =
      ' ${text.toLowerCase().replaceAll(RegExp(r"[^a-z\u0600-\u06ff]+"), " ").trim()} ';
  return [
    for (final e in keywords.entries)
      if (e.value.any((word) => cleaned.contains(' $word '))) e.key,
  ];
}

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});
  @override
  State<AiAssistantScreen> createState() => _CategoryHelp();
}

class _CategoryHelp extends State<AiAssistantScreen> {
  String text = '';
  @override
  Widget build(BuildContext context) {
    final matches = suggestedTypes(text);
    return PageFrame('Category helper', [
      const TitleLine('Describe what happened'),
      const Note(
        'Use English, Urdu or Roman Urdu. This offline keyword search only suggests a category. Your words stay on this screen.',
      ),
      TextField(
        maxLength: 200,
        maxLines: 3,
        decoration: const InputDecoration(
          labelText: 'What did you see?',
          hintText: 'For example, bike ki takkar hui',
        ),
        onChanged: (v) => setState(() => text = v),
      ),
      if (text.trim().isNotEmpty) ...[
        if (matches.isEmpty)
          const Text(
            'No matching category. Pick one from the SOS menu or use Other emergency.',
          ),
        for (final t in matches.isEmpty ? [EmergencyType.other] : matches)
          NextRow(
            emergencyIcon(t),
            t.label,
            () => Navigator.of(context).pop(t),
            detail: 'Select on the SOS screen',
          ),
        Text(
          'Check the category and location before you confirm. Nothing is sent from this screen.',
          style: type(15, color: context.secondaryInk, height: 1.4),
        ),
      ],
    ]);
  }
}
