import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'asat_insertion_formatter.dart';
import 'fixtures.dart';

void main() => runApp(const MaterialApp(home: EditingProbe()));

class EditingProbe extends StatefulWidget {
  const EditingProbe({super.key});

  @override
  State<EditingProbe> createState() => _EditingProbeState();
}

class _EditingProbeState extends State<EditingProbe> {
  final controller = TextEditingController();
  final focusNode = FocusNode();
  final asatFormatter = AsatInsertionFormatter();
  bool correctAsatInsertion = false;
  String lastEdit = 'No keyboard edit captured';
  late final traceFormatter = TextInputFormatter.withFunction(traceEdit);

  TextEditingValue traceEdit(
    TextEditingValue before,
    TextEditingValue incoming,
  ) {
    final result = correctAsatInsertion
        ? asatFormatter.formatEditUpdate(before, incoming)
        : incoming;
    String summary(TextEditingValue value) =>
        '${value.text} · caret ${value.selection.baseOffset} → '
        '${value.selection.extentOffset} · composing '
        '${value.composing.start} → ${value.composing.end}';
    final trace = [
      'Before: ${summary(before)}',
      'Keyboard: ${summary(incoming)}',
      'Applied (${correctAsatInsertion ? "on" : "off"}): ${summary(result)}',
    ].join('\n');
    debugPrint('A-thet edit\n$trace');
    setState(() => lastEdit = trace);
    return result;
  }

  @override
  void initState() {
    super.initState();
    controller.addListener(logValue);
    focusNode.addListener(asatFormatter.reset);
  }

  void logValue() {
    if (correctAsatInsertion) {
      asatFormatter.observeEditingValue(controller.value);
    }
    debugPrint(describeEditingValue(controller.value));
  }

  @override
  void dispose() {
    controller.dispose();
    focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Myanmar editing probe')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Listener(
          onPointerDown: (_) => asatFormatter.reset(),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            inputFormatters: [traceFormatter],
            minLines: 3,
            maxLines: 8,
            decoration: const InputDecoration(labelText: 'Test text'),
          ),
        ),
        SwitchListTile(
          title: const Text('Correct a-thet editing'),
          value: correctAsatInsertion,
          onChanged: (value) {
            asatFormatter.reset();
            setState(() => correctAsatInsertion = value);
          },
        ),
        SelectableText(lastEdit),
        for (final (prefix, suffix) in [
          ('အသတ်', 'တွေ'),
          ('သက်', 'သက်ကြီး'),
          ('သက်မသက်', 'ကြီး'),
          ('သက်သက်', 'ကြီး'),
          ('နေကောင်း', 'လား'),
          ('ကယ်', 'လိုရီ'),
        ])
          OutlinedButton(
            onPressed: () {
              asatFormatter.reset();
              controller.value = TextEditingValue(
                text: prefix + suffix,
                selection: TextSelection.collapsed(offset: prefix.length),
              );
              focusNode.requestFocus();
            },
            child: Text('Place caret after $prefix'),
          ),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton(
              onPressed: () {
                asatFormatter.reset();
                controller.clear();
              },
              child: const Text('Clear'),
            ),
            for (final sample in [
              ...samples,
              '\u1031',
              'အသတ်တွေ',
              'သက်သက်ကြီး',
            ])
              OutlinedButton(
                onPressed: () {
                  asatFormatter.reset();
                  controller.value = TextEditingValue(
                    text: sample,
                    selection: TextSelection.collapsed(offset: sample.length),
                  );
                },
                child: Text(sample),
              ),
          ],
        ),
        ValueListenableBuilder(
          valueListenable: controller,
          builder: (context, value, _) =>
              SelectableText(describeEditingValue(value)),
        ),
      ],
    ),
  );
}

String describeEditingValue(TextEditingValue value) {
  final offsets = [0];
  for (final cluster in value.text.characters) {
    offsets.add(offsets.last + cluster.length);
  }
  String hex(int number) =>
      number.toRadixString(16).toUpperCase().padLeft(4, '0');
  final caret = value.selection.extentOffset;
  final units = value.text.codeUnits;
  final String nearby;
  if (caret >= 0 && caret <= units.length) {
    final start = (caret - 4).clamp(0, units.length);
    final end = (caret + 4).clamp(0, units.length);
    nearby = [
      for (var index = start; index <= end; index++) ...[
        if (index == caret) '|',
        if (index < end) '$index:${hex(units[index])}',
      ],
    ].join(' ');
  } else {
    nearby = 'none';
  }
  return [
    'Selection: ${value.selection.baseOffset} → ${value.selection.extentOffset}'
        ' · ${value.selection.affinity.name}',
    'Composing: ${value.composing.start} → ${value.composing.end}',
    'UTF-16 near caret: $nearby',
    'Code points: ${value.text.runes.map((rune) => 'U+${hex(rune)}').join(' ')}',
    'UTF-16 units: ${value.text.codeUnits.map(hex).join(' ')}',
    'Grapheme boundaries (UTF-16): $offsets',
  ].join('\n');
}
