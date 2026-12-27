import 'package:tailor_book/l10n/messages.dart';

Map<String, String> get labels => {
  'name': Msg.name,
  'phone': Msg.phone,
  'garment': Msg.garment,
  'measurements': Msg.sizes,
  'due': Msg.due,
  'tag': Msg.tag,
  'cover': Msg.cover,
  'location': Msg.location,
  'total': Msg.price,
};
// Keep v1 wire values readable. Persist stable IDs on explicit status changes.
const stages = ['received', 'cutting', 'stitching', 'ready', 'collected'];
const legacyStages = [
  'కొత్తది',
  'కుట్టాలి',
  'కుడుతున్నాను',
  'సిద్ధం',
  'ఇచ్చేశాను',
];
String statusId(String value) {
  final i = legacyStages.indexOf(value);
  return i < 0 ? value : stages[i];
}

String statusLabel(String value) {
  final i = stages.indexOf(statusId(value));
  if (i < 0) return value;
  return tr(
    legacyStages[i],
    ['Received', 'To sew', 'Stitching', 'Ready', 'Collected'][i],
    ['नया', 'सिलना है', 'सिलाई जारी', 'तैयार', 'दिया'][i],
  );
}

String digits(String s) => s
    .replaceAllMapped(
      RegExp('[०-९]'),
      (m) => (m[0]!.codeUnitAt(0) - 0x966).toString(),
    )
    .replaceAllMapped(
      RegExp('[౦-౯]'),
      (m) => (m[0]!.codeUnitAt(0) - 0xc66).toString(),
    );
String norm(String s) => digits(s.toLowerCase())
    .replaceAll(RegExp(r"['’]s\b"), '')
    .replaceAll(RegExp(r'[^a-z0-9\u0900-\u097f\u0c00-\u0c7f]'), '');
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
  bool get open => statusId(this['status']) != stages.last;
  String get whereText => [
    if (title.isNotEmpty) title,
    if (this['cover'].isNotEmpty)
      tr(
        'తెచ్చిన కవర్ వివరాలు. ${this['cover']}',
        'Bag details. ${this['cover']}',
        'थैली की पहचान। ${this['cover']}',
      )
    else
      Msg.noCover,
    if (this['tag'].isNotEmpty)
      tr('ట్యాగ్ ${this['tag']}', 'Tag ${this['tag']}', 'टैग ${this['tag']}'),
    this['location'].isEmpty
        ? Msg.noPlace
        : tr(
            'చివరిగా పెట్టిన చోటు ${this['location']}',
            'Last stored at ${this['location']}',
            'पिछली जगह ${this['location']}',
          ),
  ].join('. ');
  String? validate() {
    if (title.isEmpty && this['phone'].isEmpty && this['tag'].isEmpty) {
      return Msg.identify;
    }
    if (this['phone'].isNotEmpty &&
        (!RegExp(r'^\d{5,15}$').hasMatch(phoneId(this['phone'])) ||
            RegExp(r'[^0-9+() -]').hasMatch(digits(this['phone'])))) {
      return Msg.checkPhone;
    }
    if (this['total'].isNotEmpty && total == null) return Msg.checkPrice;
    if (balance != null && balance! < 0) return Msg.overpaid;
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
  late final int pending = orders.where((o) => o.open).length;
  late final int unknown = orders.where((o) => o.balance == null).length;
  late final List<Order> unpaid = orders
      .where((o) => (o.balance ?? 0) > 0)
      .toList();
  late final accounts = groupAccounts(unpaid);
  int get people => accounts.length;
  late final int outstanding = unpaid.fold(0, (s, o) => s + o.balance!);
  String get report => tr(
    'రావాల్సింది ${rupees(outstanding)} రూపాయలు. $people ఖాతాలు. పూర్తి కానివి $pending. ధర లేనివి $unknown.',
    '${rupees(outstanding)} rupees due across $people accounts. $pending open orders. $unknown without prices.',
    '$people खातों में ${rupees(outstanding)} रुपये बाकी। अधूरे ऑर्डर $pending। बिना कीमत $unknown।',
  );
}

class Account {
  final rows = <Order>[];
  int due = 0;
}

List<Account> groupAccounts(Iterable<Order> rows) {
  final byId = <String, Account>{};
  for (final o in rows) {
    final account = byId.putIfAbsent(o.customer, Account.new);
    account.rows.add(o);
    account.due += o.balance ?? 0;
  }
  return byId.values.toList();
}
