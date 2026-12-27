import 'order.dart';

const aliases = {
  'name': 'పేరు|नाम|name',
  'phone': 'ఫోన్ నంబర్|ఫోన్|फोन|फ़ोन|phone|mobile',
  'tag': 'ట్యాగ్|టాగ్|टैग|tag',
  'location': 'పెట్టిన చోటు|చోటు|లొకేషన్|जगह|location|rack location',
  'garment': 'దుస్తులు|कपड़ा|garment',
  'measurements': 'కొలతలు|కొలత|नाप|measurements?',
  'due': 'తేదీ|డేట్|तारीख|due date|due',
  'total': 'మొత్తం|ధర|कीमत|total|price',
  'paid': 'కట్టారు|అడ్వాన్స్|చెల్లింపు|भुगतान|paid|advance',
  'cover': 'కవర్|थैली|cover|bag',
};
Map<String, String> localFields(String note) {
  final matches = RegExp(
    '(?:^|[ ,;\\n])(${aliases.values.join('|')})(?:[: ]+)',
    caseSensitive: false,
  ).allMatches(note).toList();
  final out = <String, String>{};
  for (var i = 0; i < matches.length; i++) {
    final m = matches[i];
    final key = aliases.keys.firstWhere(
      (k) =>
          RegExp('^(?:${aliases[k]})\$', caseSensitive: false).hasMatch(m[1]!),
    );
    final value = note
        .substring(
          m.end,
          i + 1 < matches.length ? matches[i + 1].start : note.length,
        )
        .trim()
        .replaceFirst(RegExp(r'[,;.]$'), '');
    if (value.isNotEmpty && !value.contains('?')) out[key] = value;
  }
  return out;
}

bool wantsNew(String s) => RegExp(
  r'नया ऑर्डर|नया आर्डर|नया ऑर्डर लें|కొత్త\s*ఆర్డ|న్యూ ఆర్డర్|కొత్త order|new ఆర్డర్|new order|take an order|(?:quote|kotha|kotta|koththa) order|ఆర్డర్ తీసు',
  caseSensitive: false,
).hasMatch(s);
bool wantsDues(String s) => RegExp(
  r'बकाया|बाकी|बाक़ी|उधार|బాకీ|బాకి|బాకీలు|బకాయ|బ్యాలెన్స్|రావాలి|రావాల్సి|బ్యాలన్స్|ఆట్స్టాండింగ్|బాలెన్స్|\b(?:dues?|pending|owes?|owed|outstanding|balance|ba+ki+)\b',
  caseSensitive: false,
).hasMatch(s);
bool wantsCover(String s) => RegExp(
  r'कहाँ|कौन सी थैली|ఎక్కడ|ఎలా.*(పెట్టా|స్టోర్|ఉంచా)|ఏ.*కవర్|కవర్.*తెచ్చ|where|how.*stor|(?:which|what).*?(?:bag|cover)',
  caseSensitive: false,
).hasMatch(s);

// Use a loose second pass for names spoken in Telugu but saved in Latin script.
// Never use this key for customer accounting or record merges.
String sound(String text) {
  const pairs = {
    'క': 'k',
    'ఖ': 'k',
    'గ': 'g',
    'ఘ': 'g',
    'చ': 'c',
    'జ': 'j',
    'ట': 't',
    'ఠ': 't',
    'డ': 'd',
    'ణ': 'n',
    'త': 't',
    'థ': 't',
    'ద': 'd',
    'ధ': 'd',
    'న': 'n',
    'ప': 'p',
    'ఫ': 'f',
    'బ': 'b',
    'భ': 'b',
    'మ': 'm',
    'య': 'y',
    'ర': 'r',
    'ల': 'l',
    'వ': 'v',
    'శ': 's',
    'ష': 's',
    'స': 's',
    'హ': 'h',
    'ళ': 'l',
    'ం': 'n',
  };
  return norm(text)
      .split('')
      .map((c) => pairs[c] ?? c)
      .join()
      .replaceAllMapped(RegExp('([scdtbgkp])h'), (m) => m[1]!)
      .replaceAll(RegExp('[^b-df-hj-np-tv-xz]'), '');
}

List<Order> find(List<Order> orders, String query) {
  final q = norm(query);
  if (q.isEmpty) return query.trim().isEmpty ? orders : [];
  final ranked = <Order, int>{};
  final spoken = query.split(RegExp(r'\s+')).map(sound).toSet();
  final byName = <Order>{};
  for (final o in orders) {
    int score = 0;
    for (final k in ['name', 'phone', 'tag', 'garment', 'cover', 'location']) {
      final v = norm(o[k]);
      if (v.isEmpty) continue;
      final weight = ['name', 'phone', 'tag'].contains(k) ? 10 : 2;
      if (k == 'name' &&
          o[k].split(RegExp(r'\s+')).any((part) {
            final key = sound(part);
            return norm(part).length >= 3 &&
                (q.contains(norm(part)) ||
                    (key.length >= 2 && spoken.contains(key)));
          })) {
        byName.add(o);
        score += 10;
        continue;
      }
      if (v.contains(q) || q.contains(v)) {
        score += weight;
        continue;
      }
      if (o[k]
          .split(RegExp(r'[\s,]+'))
          .map(norm)
          .any((w) => w.length >= 3 && q.contains(w))) {
        score += weight;
      }
    }
    if (score > 0) ranked[o] = score;
  }
  if (byName.isNotEmpty && wantsCover(query)) {
    ranked.removeWhere((o, _) => !byName.contains(o));
  }
  return ranked.keys.toList()..sort((a, b) => ranked[b]!.compareTo(ranked[a]!));
}

// Normalized values are built once per saved snapshot. Voice uses ranked find().
class SearchIndex {
  final List<Order> orders;
  final List<List<String>> values;
  SearchIndex(this.orders)
    : values = [
        for (final o in orders)
          [
            for (final key in [
              'name',
              'phone',
              'garment',
              'cover',
              'location',
              'tag',
            ])
              norm(o[key]),
          ],
      ];
  List<Order> search(String raw) {
    if (raw.trim().isEmpty) return orders;
    final q = norm(raw);
    if (q.isEmpty) return [];
    return [
      for (int i = 0; i < orders.length; i++)
        if (values[i].any((v) => v.contains(q))) orders[i],
    ];
  }
}
