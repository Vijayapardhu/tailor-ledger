import 'ledger.dart';

bool isApproval(String words) => const {
  'ok',
  'okay',
  'ఓకే',
  'ఓకె',
  'సరే',
  'అవును',
  'కరెక్ట్',
  'సరిగ్గా ఉంది',
  'సరైనవి',
  'yes',
  'correct',
}.map(norm).contains(norm(words));

bool isNewCustomer(String words) => RegExp(
  r'new customer|కొత్త కస్టమర్|కొత్త వాళ్ళు|కొత్త నంబర్|కొత్త కస్టమరు|న్యూ కస్టమర్|new number',
  caseSensitive: false,
).hasMatch(words);

List<String> _tokens(String text) => digits(text.toLowerCase())
    .replaceAll(RegExp(r"['’]s\b"), '')
    .split(RegExp(r'[^a-z0-9\u0c00-\u0c7f]+'))
    .where((s) => s.isNotEmpty)
    .toList();

class Answer {
  final String message;
  final List<Order> orders;
  final bool global;
  final bool choose;
  const Answer(
    this.message,
    this.orders, {
    this.global = false,
    this.choose = false,
  });
}

// A spoken name only selects candidate accounts. Ledger amounts always come
// from stored paise amounts and exact account IDs, never model output.
List<Order> customerMatches(List<Order> orders, String words) {
  final tokens = _tokens(words)
      .where(
        (t) => !const {
          'the',
          'they',
          'which',
          'what',
          'where',
          'is',
          'her',
          'was',
          'cover',
          'bag',
          'brought',
          'did',
          'bring',
          'కవర్',
          'ఎక్కడ',
          'తెచ్చింది',
          'తెచ్చారు',
          'ఏ',
          'ఉంది',
          'ఏది',
        }.contains(t),
      )
      .toList();
  final phone = phoneId(words);
  if (phone.length >= 5) {
    return orders.where((o) => phoneId(o['phone']) == phone).toList();
  }
  final exact = <String>{}, close = <String>{};
  for (final order in orders) {
    final id = order.customer;
    final parts = _tokens(order['name']);
    for (final part in parts) {
      if (part.length < 2) continue;
      if (tokens.any(
        (t) =>
            t == part ||
            t == '$partకి' ||
            t == '$partకు' ||
            t == '$partగారి' ||
            t == '$partది',
      )) {
        exact.add(id);
      } else if (sound(part).length >= 2 &&
          tokens.any(
            (t) =>
                sound(t.replaceFirst(RegExp(r'(కి|కు|గారి|ది)$'), '')) ==
                sound(part),
          )) {
        close.add(id);
      }
    }
  }
  final ids = exact.isEmpty ? close : exact;
  return orders.where((o) => ids.contains(o.customer)).toList();
}

Answer accountAnswer(List<Order> account) {
  if (account.isEmpty) {
    return const Answer(
      'ఆ పేరుతో ఖాతా దొరకలేదు. పేరు లేదా ఫోన్ నంబర్ మళ్ళీ చెప్పండి.',
      [],
    );
  }
  if (account.map((o) => o.customer).toSet().length > 1) {
    return Answer(
      'ఒకేలా వినిపించే పేర్లు ఉన్నాయి. ఫోన్ నంబర్ చూసి ఎంచుకోండి.',
      account,
      choose: true,
    );
  }
  final name = account.first['name'].isEmpty ? 'ఈ ఖాతా' : account.first['name'];
  final s = Summary(account);
  final known = s.unknown == account.length
      ? 'బాకీ లెక్కించడానికి ధర నమోదు కాలేదు.'
      : s.unknown == 0 && s.outstanding == 0
      ? 'బాకీ లేదు.'
      : 'నమోదైన ధరల ప్రకారం బాకీ ${rupees(s.outstanding)} రూపాయలు.';
  return Answer(
    '$name. $known${s.unknown > 0 && s.unknown < account.length ? ' మరో ${s.unknown} ఆర్డర్ల ధర తెలియదు.' : ''}',
    account,
  );
}

Answer balanceAnswer(List<Order> orders, String question) {
  const common = {
    'ఎంత',
    'ఎంతుంది',
    'ఎంతున్నాయి',
    'ఎన్ని',
    'ఎవరెవరు',
    'ఎవరికి',
    'ఎంతగా',
    'అందరి',
    'అందరూ',
    'నా',
    'నాకు',
    'మొత్తం',
    'చెప్పు',
    'చెప్పండి',
    'మిగిలింది',
    'ఉంది',
    'ఉన్నాయి',
    'డబ్బు',
    'డబ్బులు',
    'ఎంతవరకు',
    'ఎంతెంత',
    'కస్టమర్లు',
    'how',
    'much',
    'is',
    'are',
    'what',
    'the',
    'do',
    'i',
    'money',
    'total',
    'all',
    'my',
    'customers',
    'please',
    'me',
    'tell',
    'in',
    'there',
    'have',
    'left',
    'na',
    'entha',
    'undi',
  };
  final specific = _tokens(
    question,
  ).where((t) => !wantsDues(t) && !common.contains(t));
  if (specific.isEmpty) {
    return Answer(Summary(orders).report, Summary(orders).unpaid, global: true);
  }
  final matches = customerMatches(orders, specific.join(' '));
  final result = accountAnswer(matches);
  if (matches.isNotEmpty &&
      !result.choose &&
      !matches.any(
        (o) =>
            _tokens(o['name']).any(specific.contains) ||
            phoneId(question) == o.customer,
      )) {
    return Answer('పేరు సరిచూడండి. ${result.message}', matches);
  }
  return result;
}

List<Order> coverMatches(List<Order> orders, String words) {
  final named = customerMatches(orders, words);
  final candidates = named.isEmpty ? find(orders, words) : named;
  final q = norm(words);
  final withGarment = candidates
      .where((o) => o['garment'].isNotEmpty && q.contains(norm(o['garment'])))
      .toList();
  return withGarment.isNotEmpty ? withGarment : candidates;
}
