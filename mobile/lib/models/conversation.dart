import '../l10n/messages.dart';
import 'order.dart';
import 'questions.dart';
import 'search.dart';

enum Topic {
  balance,
  paid,
  lastPayment,
  price,
  measurements,
  bag,
  due,
  status,
  phone,
  garment,
  details,
  pending,
  ready,
  today,
  tomorrow,
  overdue,
  unpriced,
  summary,
  unknown,
}

Topic localTopic(String words) {
  bool has(String p) => RegExp(p, caseSensitive: false).hasMatch(words);
  if (has('last payment|చివరి చెల్లింపు|చివరిసారి|पिछला भुगतान')) {
    return Topic.lastPayment;
  }
  if (has('overdue|late orders|గడువు దాట|ఆలస్య|देर हो|तारीख निकल')) {
    return Topic.overdue;
  }
  if (has('unpriced|ధర లేని|बिना कीमत')) return Topic.unpriced;
  if (has('summary|overview|సారాంశం|మొత్తం లెక్క|सारांश')) return Topic.summary;
  if (has('measure|shoulder|కొలత|షోల్డర్|నాపు|నడుము|నాపులు|नाप|माप')) {
    return Topic.measurements;
  }
  if (has('phone|ఫోన్|फ़ोन|फोन')) return Topic.phone;
  if (has('tag|bag|cover|storage|location|కవర్|ట్యాగ్|సంచి|थैली|बैग|टैग') ||
      wantsCover(words)) {
    return Topic.bag;
  }
  if (has('unpaid|balance|owe|బాకీ|బాకి|बाकी|बकाया|బకాయి|బకాయిలు')) {
    return Topic.balance;
  }
  if (has('paid|advance|చెల్లిం|కట్టింది|ఇచ్చింది|అడ్వాన్స్|भुगतान|दिए')) {
    return Topic.paid;
  }
  if (has('number|నంబర్|నెంబర్|नंबर')) return Topic.phone;
  if (has('price|cost|charge|ధర|రేటు|कीमत')) return Topic.price;
  if (has('tomorrow|రేపు|రేపటి|कल के')) return Topic.tomorrow;
  if (has('today|ఈ రోజు|ఈరోజు|ఇవాళ|आज')) return Topic.today;
  if (has('due date|delivery|when|ఎప్పుడు|తేదీ|తేది|कब|तारीख')) {
    return Topic.due;
  }
  if (has('pending|open orders|unfinished|పెండింగ్|మిగిలిన పని|अधूरे')) {
    return Topic.pending;
  }
  if (has('ready|సిద్ధం|రెడీ|तैयार')) return Topic.ready;
  if (has('status|పని ఎంత|స్థితి|स्टेटस')) return Topic.status;
  if (has('garment|దుస్తు|కుట్టేది|कपड़ा')) return Topic.garment;
  if (wantsDues(words)) return Topic.balance;
  return Topic.unknown;
}

DateTime? ledgerDay(String value) {
  final parts = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})$',
  ).firstMatch(digits(value.trim()));
  if (parts == null) return null;
  final d = DateTime(
    int.parse(parts[1]!),
    int.parse(parts[2]!),
    int.parse(parts[3]!),
  );
  return d.toIso8601String().startsWith(parts[0]!) ? d : null;
}

String get clarify => tr(
  'కస్టమర్ పేరు లేదా ట్యాగ్ చెప్పండి.',
  'Tell me the customer name or bag tag.',
  'ग्राहक का नाम या टैग बताइए।',
);
String get chooseOrder => tr(
  'ఏ ఆర్డర్ గురించి అడుగుతున్నారు?',
  'Which order do you mean?',
  'कौन सा ऑर्डर?',
);
String get notRecorded => tr('నమోదు కాలేదు', 'Not recorded', 'दर्ज नहीं है');

/// Holds only a short-lived local selection. No model ever supplies a saved fact.
class Conversation {
  List<Order> focus = [];
  Topic previous = Topic.unknown;
  DateTime? expires;
  Topic? pending;
  void reset() {
    focus = [];
    previous = Topic.unknown;
    expires = null;
    pending = null;
  }

  Answer select(Order order, {DateTime? now}) {
    if (pending == null ||
        expires == null ||
        !(now ?? DateTime.now()).isBefore(expires!) ||
        !focus.contains(order)) {
      return Answer(clarify, []);
    }
    return _reply([order], pending!, now ?? DateTime.now());
  }

  Answer ask(
    List<Order> orders,
    String question, {
    Map? route,
    DateTime? clock,
  }) {
    final now = clock ?? DateTime.now();
    if (expires == null || !now.isBefore(expires!)) reset();
    final q = question.trim().toLowerCase();
    bool has(String p) => RegExp(p, caseSensitive: false).hasMatch(q);
    final local = localTopic(q);
    final model = Topic.values
        .where((v) => v.name == route?['topic'])
        .firstOrNull;
    var topic = local == Topic.unknown ? model ?? local : local;
    final subject = route?['subject'];
    final named =
        subject is String &&
        subject.trim().isNotEmpty &&
        question.contains(subject);
    final names = customerMatches(orders, named ? subject : q);
    final explicitBook = has(
      'who owes|who still owes|ఎవరెవరు|ఎవరు బాకీ|ఎవరి దగ్గర|కస్టమర్లు|किसका बकाया',
    );
    final compact = norm(q);
    final tags = orders
        .where(
          (o) => norm(o['tag']).length >= 2 && compact.contains(norm(o['tag'])),
        )
        .toList();
    var rows = names;
    if (tags.isNotEmpty) {
      rows = names.isEmpty ? tags : tags.where(names.contains).toList();
      if (rows.isEmpty) {
        reset();
        return Answer(Msg.notFound, []);
      }
    }
    final all = has(
      r'\ball\b|overall|everyone|across|అందరి|మొత్తం|అందరూ|అన్ని|सभी|कुल',
    );
    final list = [
      Topic.pending,
      Topic.ready,
      Topic.unpriced,
      Topic.today,
      Topic.tomorrow,
      Topic.overdue,
      Topic.summary,
    ].contains(topic);
    final follow = RegExp(
      r"^(and |what about |how about |what is |what are |how much |when is |where is |did |has |is |the |her |his |she |he |their |వాళ్ల |ఆమె |ఆవిడ |తన |మరి |और |उसका |उसकी |उनका )*(balance|measurements?|bag|cover|status|tag|location|due date|price|phone|total|paid|pay|owe|she pay|బాకీ|బాకి|కొలతలు|కవర్|ట్యాగ్|ధర|నంబర్|ఫోన్|ఎప్పుడు|ఎంత|बाकी|बकाया|नाप|थैली|कीमत)( (ఎంత|ఎక్కడ|చెప్పు|ఉంది|చెప్పండి|ఎప్పుడు|ఇవ్వాలి|కట్టింది|కట్టారు|చెల్లించింది|ఎంతుంది|నంబర్|ఏంటి|कितना|है|कहाँ|she paid|did she pay|does she owe|number|please|is it))*[?.! ]*$",
    ).hasMatch(q);
    if (rows.isEmpty && named) {
      reset();
      return Answer(Msg.notFound, []);
    }
    if (rows.isEmpty &&
        !all &&
        !explicitBook &&
        focus.isNotEmpty &&
        (follow ||
            (route?['scope'] == 'follow' &&
                !list &&
                has(
                  r'ఆమె|తన |వాళ్ళ|ఆవిడ|\b(her|his|their|she|he|that)\b|उसकी|उसका',
                )))) {
      rows = focus.where(orders.contains).toList();
    }
    if (rows.isEmpty && topic == Topic.balance && !list) {
      final known = balanceAnswer(orders, q);
      if (known.global || all || explicitBook) {
        reset();
        return Answer(
          Summary(orders).report,
          Summary(orders).unpaid,
          global: true,
        );
      }
    }
    if (list && (rows.isNotEmpty || !named)) {
      final group = rows.isEmpty ? orders : rows;
      if (topic == Topic.ready && rows.isNotEmpty) {
        return _reply(rows, Topic.status, now);
      }
      reset();
      return _list(group, topic, now);
    }
    if (rows.isEmpty && !named && topic == Topic.bag && !follow) {
      rows = coverMatches(orders, q);
    }
    if (rows.isEmpty) {
      reset();
      return Answer(topic == Topic.unknown ? clarify : Msg.notFound, []);
    }
    if (topic == Topic.unknown &&
        has('delete|remove|cancel|change|update|తొలగించ|మార్చ|हटाओ|बदलो')) {
      reset();
      return Answer(
        tr(
          'మార్చడానికి ఆర్డర్ తెరవండి.',
          'Open the order to make changes.',
          'बदलने के लिए ऑर्डर खोलें।',
        ),
        rows,
      );
    }
    if (topic == Topic.unknown) {
      if (previous != Topic.unknown && has(r'what about|how about|మరి|और ')) {
        topic = previous;
      } else {
        topic = Topic.details;
      }
    }
    final garment = rows
        .where(
          (o) =>
              o['garment'].isNotEmpty && norm(q).contains(norm(o['garment'])),
        )
        .toList();
    return _reply(garment.isEmpty ? rows : garment, topic, now);
  }

  Answer _reply(List<Order> rows, Topic topic, DateTime now) {
    focus = rows;
    previous = topic;
    pending = null;
    expires = now.add(const Duration(minutes: 5));
    final sameAccount =
        rows.map((o) => o.customer).toSet().length == 1 &&
        rows.map((o) => norm(o['name'])).toSet().length == 1;
    if (topic == Topic.balance && sameAccount) return accountAnswer(rows);
    if (rows.length != 1) {
      pending = topic;
      return Answer(chooseOrder, rows, choose: true);
    }
    final o = rows.single;
    String field(String k) =>
        '${labels[k]!.split(' · ').first} · ${o[k].isEmpty ? notRecorded : o[k]}';
    final place = o['location'];
    final bag = [
      o['cover'],
      if (o['tag'].isNotEmpty) '${Msg.tag.split(' · ').first} ${o['tag']}',
    ].where((s) => s.isNotEmpty).join(', ');
    final status = statusLabel(o['status']);
    final last = o.payments.isEmpty ? null : o.payments.last;
    final reply = switch (topic) {
      Topic.bag => [
        o.title,
        if (bag.isNotEmpty) bag else Msg.noCover,
        place.isEmpty
            ? Msg.noPlace
            : tr(
                'చివరగా $place అని నమోదు చేశారు.',
                'Last recorded at $place.',
                'आखिरी दर्ज जगह $place।',
              ),
      ].where((s) => s.isNotEmpty).join('. '),
      Topic.measurements => field('measurements'),
      Topic.due => field('due'),
      Topic.phone => field('phone'),
      Topic.garment => field('garment'),
      Topic.price => o.total == null ? Msg.unpriced : field('total'),
      Topic.paid =>
        o.payments.isEmpty
            ? '${Msg.payment} · $notRecorded'
            : tr(
                'ఇప్పటివరకు ${rupees(o.paid)} రూపాయలు చెల్లించారు.',
                'Paid ₹${rupees(o.paid)} so far.',
                'अब तक ₹${rupees(o.paid)} दिए हैं।',
              ),
      Topic.lastPayment =>
        last == null
            ? '${Msg.payment} · $notRecorded'
            : '${Msg.payment} · ₹${rupees(last['paise'])} · ${last['time'].toString().split('T').first}',
      Topic.status => status.isEmpty ? notRecorded : status,
      _ => [
        status,
        field('due'),
        o.balance == null
            ? Msg.unpriced
            : '${Msg.outstanding} ₹${rupees(o.balance!)}',
      ].where((s) => s.isNotEmpty).join('. '),
    };
    return Answer(
      topic == Topic.bag
          ? reply
          : [o.title, reply].where((s) => s.isNotEmpty).join('. '),
      rows,
    );
  }

  Answer _list(List<Order> rows, Topic topic, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    if (topic == Topic.summary) {
      return Answer(Summary(rows).report, rows, global: true);
    }
    int unclear = 0;
    final matches = rows.where((o) {
      if (topic == Topic.unpriced) return o.total == null;
      if (!o.open) return false;
      if (topic == Topic.pending) return true;
      if (topic == Topic.ready) return statusId(o['status']) == 'ready';
      final date = ledgerDay(o['due']);
      if (date == null) {
        unclear++;
        return false;
      }
      return topic == Topic.overdue
          ? date.isBefore(today)
          : date == (topic == Topic.today ? today : tomorrow);
    }).toList();
    final label = switch (topic) {
      Topic.ready => statusLabel('ready'),
      Topic.pending => Msg.pending,
      Topic.unpriced => Msg.missing,
      Topic.today => tr('ఈ రోజు', 'Due today', 'आज'),
      Topic.tomorrow => tr('రేపు', 'Due tomorrow', 'कल'),
      _ => tr('గడువు దాటినవి', 'Overdue', 'समय बीत गया'),
    };
    final names = matches
        .take(3)
        .map((o) => o.title)
        .where((s) => s.isNotEmpty)
        .join(', ');
    return Answer(
      [
        '$label · ${matches.length}',
        names,
        if (unclear > 0)
          tr(
            'తేదీ స్పష్టంగా లేనివి $unclear',
            '$unclear dates missing or unclear',
            '$unclear तारीखें अस्पष्ट',
          ),
      ].where((s) => s.isNotEmpty).join('. '),
      matches,
      global: true,
    );
  }
}
