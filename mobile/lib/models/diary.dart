import '../l10n/language.dart';

// Interpret only the two shortcuts the tailor supplied. No unit conversion.
class Diary {
  final String text;
  final bool uncertain;
  Diary(this.text, this.uncertain);
  static final printing = RegExp(
    r'\b(ralco|tyres|tread new paths|january|february|march|april|may|june|july|august|september|october|november|december|monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
    caseSensitive: false,
  );
  factory Diary.parse(Map response) {
    bool flag = response['uncertain'] != false;
    final lines = <String>[];
    for (final row in (response['text'] as String).split('\n')) {
      final line = row.trim();
      if (line.isEmpty) continue;
      if (printing.hasMatch(line) ||
          RegExp(r'^(0?[1-9]|[12]\d|3[01])$').hasMatch(line)) {
        flag = true;
        continue;
      }
      lines.add(line);
      if (line.contains('?') ||
          !RegExp(
            r'^(sho|luu|షో|షొ|లు|లూ)(?:\s|[:.–-])',
            caseSensitive: false,
          ).hasMatch(line)) {
        flag = true;
      }
    }
    return Diary(lines.join('\n'), flag);
  }
  String get expanded => text.replaceAllMapped(
    RegExp(
      r'^(sho|luu|షో|షొ|లు|లూ)(?=\s|[:.–-])',
      multiLine: true,
      caseSensitive: false,
    ),
    (m) {
      final short = m[0]!.toLowerCase();
      final shoulder = ['sho', 'షో', 'షొ'].contains(short);
      return '${m[0]} (${shoulder ? tr("భుజం", "Shoulder", "कंधा") : tr("లూజు", "Loose", "ढील")})';
    },
  );
}
