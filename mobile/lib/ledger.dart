import 'dart:convert';
import 'dart:io';

const labels = {
  'name': 'పేరు · Name',
  'phone': 'ఫోన్ · Phone',
  'garment': 'దుస్తులు · Garment',
  'measurements': 'కొలతలు · Measurements & units',
  'due': 'ఇవ్వాల్సిన రోజు · Due date',
  'tag': 'ట్యాగ్ · Bag tag',
  'cover': 'కవర్ గుర్తులు · Colour / print',
  'location': 'పెట్టిన చోటు · Location',
  'total': 'మొత్తం ₹ · Price',
};
const stages = ['కొత్తది', 'కుట్టాలి', 'కుడుతున్నాను', 'సిద్ధం', 'ఇచ్చేశాను'];
String digits(String s) => s.replaceAllMapped(
  RegExp('[౦-౯]'),
  (m) => (m[0]!.codeUnitAt(0) - 0xc66).toString(),
);
String norm(String s) => digits(s.toLowerCase())
    .replaceAll(RegExp(r"['’]s\b"), '')
    .replaceAll(RegExp(r'[^a-z0-9\u0c00-\u0c7f]'), '');
String phoneId(String s) {
  final v = digits(s).replaceAll(RegExp(r'\D'), '');
  return v.length == 12 && v.startsWith('91') ? v.substring(2) : v;
}

int? amount(String s) {
  final v = digits(s.trim()).replaceFirst(RegExp(r'^₹'), '').trim();
  if (!RegExp(r'^\d{1,8}(\.\d{1,2})?$').hasMatch(v)) return null;
  final parts = v.split('.');
  return int.parse(parts[0]) * 100 +
      (parts.length == 1 ? 0 : int.parse(parts.last.padRight(2, '0')));
}

String rupees(int n) =>
    '${n ~/ 100}${n % 100 == 0 ? '' : '.${(n % 100).toString().padLeft(2, '0')}'}';

class Order {
  String id;
  Map<String, String> f;
  List<Map<String, dynamic>> payments;
  List<String> history;
  Order(this.id, this.f, this.payments, this.history);
  factory Order.fresh() =>
      Order(DateTime.now().microsecondsSinceEpoch.toString(), {}, [], []);
  factory Order.from(Map j) => Order(
    j['id'],
    Map<String, String>.from(j['f']),
    [for (final p in j['payments']) Map<String, dynamic>.from(p)],
    List<String>.from(j['history']),
  );
  Map toJson() => {'id': id, 'f': f, 'payments': payments, 'history': history};
  Order copy() => Order.from(toJson());
  String operator [](String k) => f[k] ?? '';
  String get title =>
      [this['name'], this['garment']].where((e) => e.isNotEmpty).join(' · ');
  String get customer =>
      phoneId(this['phone']).isEmpty ? 'order$id' : phoneId(this['phone']);
  int get paid => payments.fold(0, (s, p) => s + (p['paise'] as int));
  int? get total => amount(this['total']);
  int? get balance => total == null ? null : total! - paid;
  bool get open => this['status'] != stages.last;
  String get whereText => [
    if (title.isNotEmpty) title,
    if (this['cover'].isNotEmpty)
      'తెచ్చిన కవర్ వివరాలు. ${this['cover']}'
    else
      'కవర్ గుర్తులు నమోదు కాలేదు',
    if (this['tag'].isNotEmpty) 'ట్యాగ్ ${this['tag']}',
    this['location'].isEmpty
        ? 'పెట్టిన చోటు నమోదు కాలేదు'
        : 'చివరిగా పెట్టిన చోటు ${this['location']}',
  ].join('. ');
  String? validate() {
    if (title.isEmpty && this['phone'].isEmpty && this['tag'].isEmpty) {
      return 'పేరు, ఫోన్ లేదా ట్యాగ్ చెప్పండి';
    }
    if (this['phone'].isNotEmpty &&
        (!RegExp(r'^\d{5,15}$').hasMatch(phoneId(this['phone'])) ||
            RegExp(r'[^0-9+() -]').hasMatch(digits(this['phone'])))) {
      return 'ఫోన్ నంబర్ సరిచూడండి';
    }
    if (this['total'].isNotEmpty && total == null) return 'మొత్తం సరిచూడండి';
    if (balance != null && balance! < 0) return 'చెల్లింపు మొత్తం కంటే ఎక్కువ';
    return null;
  }

  void pay(int paise) {
    if (paise <= 0 || balance != null && paise > balance!) {
      throw ArgumentError('Invalid payment');
    }
    payments.add({'paise': paise, 'time': DateTime.now().toIso8601String()});
  }
}

class Summary {
  final List<Order> orders;
  Summary(this.orders);
  int get pending => orders.where((o) => o.open).length;
  int get unknown => orders.where((o) => o.balance == null).length;
  List<Order> get unpaid => orders.where((o) => (o.balance ?? 0) > 0).toList();
  int get people => unpaid.map((o) => o.customer).toSet().length;
  int get outstanding => unpaid.fold(0, (s, o) => s + o.balance!);
  String get report =>
      'రావాల్సింది ${rupees(outstanding)} రూపాయలు. $people ఖాతాలు. ఇంకా $pending ఆర్డర్లు పూర్తి కాలేదు. ${unknown > 0 ? 'ధర లేని ఆర్డర్లు $unknown.' : ''}';
}

const aliases = {
  'name': 'పేరు|name',
  'phone': 'ఫోన్ నంబర్|ఫోన్|phone|mobile',
  'tag': 'ట్యాగ్|టాగ్|tag',
  'location': 'పెట్టిన చోటు|చోటు|లొకేషన్|location|rack location',
  'garment': 'దుస్తులు|garment',
  'measurements': 'కొలతలు|కొలత|measurements?',
  'due': 'తేదీ|డేట్|due date|due',
  'total': 'మొత్తం|ధర|total|price',
  'paid': 'కట్టారు|అడ్వాన్స్|చెల్లింపు|paid|advance',
  'cover': 'కవర్|cover|bag',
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
  r'కొత్త\s*ఆర్డ|న్యూ ఆర్డర్|కొత్త order|new ఆర్డర్|new order|take an order|(?:quote|kotha|kotta|koththa) order|ఆర్డర్ తీసు',
  caseSensitive: false,
).hasMatch(s);
bool wantsDues(String s) => RegExp(
  r'బాకీ|బాకి|బాకీలు|బకాయ|బ్యాలెన్స్|రావాలి|రావాల్సి|బ్యాలన్స్|ఆట్స్టాండింగ్|బాలెన్స్|\b(?:dues?|pending|owes?|owed|outstanding|balance|ba+ki+)\b',
  caseSensitive: false,
).hasMatch(s);
bool wantsCover(String s) => RegExp(
  r'ఎక్కడ|ఎలా.*(పెట్టా|స్టోర్|ఉంచా)|ఏ.*కవర్|కవర్.*తెచ్చ|where|how.*stor|(?:which|what).*?(?:bag|cover)',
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

class Book {
  final Directory dir;
  Book(this.dir);
  File get file => File('${dir.path}/book.json');
  List<Order> load() {
    if (!file.existsSync()) return [];
    return [
      for (final j in jsonDecode(file.readAsStringSync()) as List)
        Order.from(j),
    ];
  }

  void save(List<Order> orders) {
    final tmp = File('${file.path}.tmp');
    tmp.writeAsStringSync(jsonEncode(orders), flush: true);
    tmp.renameSync(file.path);
  }

  Future<void> commit(
    Order draft,
    List<Order> orders,
    Set<String> pending,
  ) async {
    final next = draft.copy();
    final created = <File>[];
    try {
      for (final key in pending) {
        final path =
            '${dir.path}/${draft.id}-$key-${DateTime.now().microsecondsSinceEpoch}.jpg';
        created.add(File(path));
        next.f[key] = (await File(draft[key]).copy(path)).path;
      }
      save([next, ...orders.where((v) => v.id != draft.id)]);
    } catch (_) {
      for (final copy in created) {
        try {
          if (copy.existsSync()) copy.deleteSync();
        } on FileSystemException catch (_) {}
      }
      rethrow;
    }
  }
}
