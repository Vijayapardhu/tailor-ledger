import 'dart:convert';
import 'dart:io';
import 'package:tailor_book/models/order.dart';
import 'package:tailor_book/models/search.dart';

void main() {
  final orders = List.generate(
    1200,
    (i) => Order(
      '$i',
      {
        'name': 'Synthetic $i',
        'garment': 'Blouse',
        'phone': '0000${i.toString().padLeft(6, "0")}',
        'cover': 'Pink bag',
        'location': 'Shelf 3',
        'total': '500',
        'tag': 'T-$i',
      },
      [],
      [],
    ),
  );
  final raw = jsonEncode(orders);
  void measure(String title, Object Function() work) {
    final watch = Stopwatch();
    int checksum = 0;
    final times = <int>[];
    for (int i = 0; i < 7; i++) {
      watch
        ..reset()
        ..start();
      final result = work();
      watch.stop();
      times.add(watch.elapsedMicroseconds);
      checksum += result.hashCode;
    }
    times.sort();
    stdout.writeln('$title median ${times[3]} us ($checksum)');
  }

  final index = SearchIndex(orders);
  measure('indexed search', () => index.search('t-917').length);
  measure(
    'grouped dues',
    () => Summary(orders).accounts.fold<int>(0, (s, a) => s + a.due),
  );
  measure('search', () => find(orders, 't-917').length);
  measure('dues', () {
    final rows = Summary(orders).unpaid;
    return rows
        .map((o) => o.customer)
        .toSet()
        .map(
          (id) => rows
              .where((o) => o.customer == id)
              .fold<int>(0, (s, o) => s + o.balance!),
        )
        .reduce((a, b) => a + b);
  });
  measure(
    'parse',
    () => [for (final j in jsonDecode(raw) as List) Order.from(j)].length,
  );
}
