import 'package:characters/characters.dart';

import '../lib/fixtures.dart';

void main() {
  for (final sample in samples) {
    var offset = 0;
    final boundaries = [offset];
    for (final cluster in sample.characters) {
      offset += cluster.length;
      boundaries.add(offset);
    }
    final codePoints = sample.runes.map((rune) {
      return 'U+${rune.toRadixString(16).toUpperCase().padLeft(4, '0')}';
    });
    print('$sample | ${codePoints.join(' ')} | $boundaries');
  }
}
