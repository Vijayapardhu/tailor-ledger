import 'package:flutter_test/flutter_test.dart';
import 'package:tailor_book/models/conversation.dart';
import 'package:tailor_book/models/order.dart';
import 'package:tailor_book/l10n/messages.dart';

void main() {
  final today = DateTime(2026, 12, 31, 11);
  late List<Order> orders;
  late Conversation chat;
  setUp(() {
    language = Language.telugu;
    chat = Conversation();
    orders = [
      Order(
        'a',
        {
          'name': 'Anusha',
          'phone': '0000000011',
          'total': '500',
          'cover': 'White Lucky',
          'tag': 'K-14',
          'location': 'Shelf 2',
          'measurements': 'Shoulder 33',
          'due': '2026-12-31',
          'status': 'ready',
        },
        [],
        [],
      )..pay(12500),
      Order(
        'b',
        {
          'name': 'Divya',
          'phone': '0000000022',
          'total': '200',
          'due': '2027-01-01',
          'status': 'received',
        },
        [],
        [],
      ),
    ];
  });
  test(
    'Telugu conversation stays on the selected customer and resets after a miss',
    () {
      expect(chat.ask(orders, 'అనూష బాకీ ఎంత?').message, contains('375'));
      expect(
        chat.ask(orders, 'ఆమె కవర్ ఎక్కడ?').message,
        contains('White Lucky'),
      );
      expect(chat.ask(orders, 'మరి కొలతలు?').message, contains('Shoulder 33'));
      expect(chat.ask(orders, 'ఆమె ఎంత కట్టింది?').message, contains('125'));
      expect(chat.ask(orders, 'UnknownPerson balance').orders, isEmpty);
      expect(chat.ask(orders, 'ఆమె కవర్ ఎక్కడ?').orders, isEmpty);
    },
  );
  test('same name asks before reading, selection anchors a follow-up', () {
    orders[1].f['name'] = 'Anusha';
    final result = chat.ask(orders, 'Anusha balance');
    expect(result.choose, isTrue);
    expect(result.message, isNot(contains('375')));
    expect(chat.select(orders.first).message, contains('375'));
    expect(
      chat.ask(orders, 'her measurements?').message,
      contains('Shoulder 33'),
    );
  });
  test('same phone, multiple orders, totals and missing prices', () {
    orders[1].f.addAll({'name': 'Anusha', 'phone': '0000000011'});
    expect(chat.ask(orders, 'Anusha balance').message, contains('575'));
    expect(chat.ask(orders, 'her measurements?').choose, isTrue);
    orders[1].f.remove('total');
    expect(chat.ask(orders, 'Anusha balance').message, contains('375'));
    expect(chat.ask(orders, 'all outstanding').message, contains('375'));
  });
  test('day filters handle year boundaries and avoid guessing local dates', () {
    expect(chat.ask(orders, 'ఈరోజు ఏవి?', clock: today).orders, [orders[0]]);
    expect(chat.ask(orders, 'tomorrow', clock: today).orders, [orders[1]]);
    expect(chat.ask(orders, 'ready orders', clock: today).orders, [orders[0]]);
    orders[1].f['due'] = '1/2';
    expect(chat.ask(orders, 'tomorrow', clock: today).orders, isEmpty);
    expect(ledgerDay('2026-02-30'), isNull);
  });
  test(
    'read-only model routes from synthetic requests cannot supply an amount',
    () {
      expect(
        chat
            .ask(
              orders,
              'Divya how much?',
              route: {
                'scope': 'named',
                'subject': 'Divya',
                'topic': 'balance',
                'amount': '999',
              },
            )
            .message,
        contains('200'),
      );
      expect(chat.ask(orders, 'K-14 location').message, contains('Shelf 2'));
      expect(
        chat.ask(orders, 'her measurements', clock: DateTime(2099)).orders,
        isEmpty,
      );
      expect(orders[0].balance, 37500);
    },
  );
}
