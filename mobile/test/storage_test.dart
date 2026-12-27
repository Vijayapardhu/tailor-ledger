import 'dart:io';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:tailor_book/storage/book.dart';
import 'package:tailor_book/models/order.dart';

void main() {
  late Directory dir;
  late Book book;
  late Order order;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('ledger-fixture-');
    book = Book(dir);
    final photo = File('${dir.path}/old.jpg')
      ..writeAsBytesSync(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
        ),
      );
    order = Order(
      'abc',
      {
        'name': 'Example',
        'total': '50',
        'bagPhoto': photo.path,
        'notePhoto': photo.path,
        'status': 'ఇచ్చేశాను',
      },
      [],
      [],
    )..pay(200);
    book.file.writeAsStringSync(jsonEncode([order]));
  });
  tearDown(() => dir.deleteSync(recursive: true));
  test(
    'v1 read is non destructive, previous generation survives corruption',
    () async {
      final before = book.file.readAsStringSync();
      expect((await book.read()).single.open, isFalse);
      expect(book.file.readAsStringSync(), before);
      await book.commit(order.copy()..f['name'] = 'New', [order], {});
      expect(jsonDecode(book.file.readAsStringSync())['version'], 2);
      book.file.writeAsStringSync('broken');
      await expectLater(book.read(), throwsFormatException);
      await book.recoverPrevious();
      expect(book.load().single['name'], 'Example');
    },
  );
  test(
    'portable restore rewrites paths and preserves payments, rejects traversal',
    () async {
      await book.exportBackup();
      final raw = book.transfer.readAsStringSync();
      book.save([]);
      expect(await book.importBackup(), 1);
      expect(book.load(), isEmpty);
      await book.importBackup(apply: true);
      final o = book.load().single;
      expect(o.balance, 4800);
      for (final k in mediaFields) {
        expect(o[k], isNot(order[k]));
        expect(File(o[k]).readAsBytesSync(), File(order[k]).readAsBytesSync());
      }
      book.transfer.writeAsStringSync(
        raw.replaceAll('abc-bagPhoto', '../private'),
      );
      await expectLater(book.importBackup(apply: true), throwsFormatException);
      expect(book.load().single['bagPhoto'], o['bagPhoto']);
    },
  );
  test('unknown versions, invalid amounts and duplicate IDs fail closed', () {
    expect(
      () => Book.decode({'version': 99, 'orders': []}),
      throwsFormatException,
    );
    expect(
      () => Book.decode([order.toJson(), order.toJson()]),
      throwsFormatException,
    );
    order.payments.first['paise'] = -100;
    expect(() => Book.decode([order.toJson()]), throwsFormatException);
  });
}
