import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tailor_book/services/assistant.dart';
import 'package:tailor_book/main.dart';
import 'package:tailor_book/models/order.dart' as l;
import 'package:tailor_book/models/search.dart' as l;
import 'package:tailor_book/storage/book.dart' as l;

class WidgetBook extends l.Book {
  WidgetBook(super.dir);
  @override
  Future<T> worker<T>(T Function() task) => Future.sync(task);
}

void main() {
  late Directory temp;
  late l.Book book;
  setUp(() {
    temp = Directory.systemTemp.createTempSync('tailor-test-');
    book = l.Book(temp);
  });
  tearDown(() => temp.deleteSync(recursive: true));
  l.Order sample(String id) => l.Order(
    id,
    {
      'name': 'Anushia',
      'phone': '0000000000',
      'garment': 'Blouse',
      'cover': 'గులాబీ CMR',
      'tag': 'A-12',
      'location': 'Rack 2',
      'total': '500.50',
    },
    [],
    [],
  );
  test(
    'payment calculations, same customer, missing price, completed work',
    () {
      final a = sample('a')..pay(10025);
      final b = sample('b')
        ..f['phone'] = '+91 00000 00000'
        ..f['status'] = l.stages.last;
      final c = l.Order.fresh();
      final s = l.Summary([a, b, c]);
      expect(s.people, 1);
      expect(s.unknown, 1);
      expect(s.pending, 2);
      expect(s.outstanding, 90075);
      expect(l.rupees(s.outstanding), '900.75');
      expect(() => a.pay(40026), throwsArgumentError);
      expect(() => a.pay(-1), throwsArgumentError);
      expect(l.amount('౧౨.౫'), 1250);
      expect(l.amount('50.222'), isNull);
      expect(l.amount('1₹2'), isNull);
      expect(c.validate(), isNotNull);
    },
  );
  test('Telugu speech and labelled corrections preserve missing values', () {
    expect(l.wantsNew('కొత్త ఆర్డర్ తీసుకోవాలి'), isTrue);
    expect(l.wantsDues('నా బాకీ ఎంత'), isTrue);
    expect(l.wantsCover('నేను ఎలా స్టోర్ చేసాను దీన్ని?'), isTrue);
    expect(l.localFields('పేరు అనూష, ధర 500, చోటు రెండో అర, ట్యాగ్ [?]'), {
      'name': 'అనూష',
      'total': '500',
      'location': 'రెండో అర',
    });
    expect(l.localFields('measurements waist 32 in, due 22 Jan'), {
      'measurements': 'waist 32 in',
      'due': '22 Jan',
    });
  });
  test('search, ambiguous cover and saved move', () {
    final a = sample('a');
    final b = sample('b')..f['name'] = 'Tara';
    for (final q in ["Where is Anushia's blouse?", 'అనూష బ్లౌజ్ ఎక్కడ ఉంది?']) {
      expect(l.find([a, b], q), [a]);
    }
    expect(l.find([a, b], 'A12'), hasLength(2));
    expect(l.find([a, b], 'CMR'), hasLength(2));
    expect(l.find([a, b], '00000'), hasLength(2));
    expect(l.find([a, b], 'missing'), isEmpty);
    expect(l.find([a, sample('c')], 'Where is Anushia?'), hasLength(2));
    book.save([a, b]);
    final draft = a.copy()
      ..f['location'] = 'Box 6'
      ..pay(101);
    expect(book.load().first.whereText, contains('Rack 2'));
    book.save([draft, b]);
    expect(book.load().first.whereText, contains('Box 6'));
    expect(book.load().first.paid, 101);
    book.save([]);
    expect(book.load(), isEmpty);
    book.file.writeAsStringSync('invalid');
    expect(book.load, throwsFormatException);
  });
  test(
    'cover photo survives picker cleanup and a failed replacement',
    () async {
      final picked = File('${temp.path}/synthetic-photo.jpg')
        ..writeAsBytesSync([255, 216, 255, 217]);
      final order = sample('bag')..f['bagPhoto'] = picked.path;
      await book.commit(order, [], {'bagPhoto'});
      picked.deleteSync();
      final saved = book.load().single;
      final original = saved['bagPhoto'];
      expect(File(original).readAsBytesSync(), [255, 216, 255, 217]);
      expect(saved.whereText, contains('CMR'));
      final changed = saved.copy()..f['location'] = 'Shelf 7';
      await book.commit(changed, [saved], {});
      final replace = changed.copy()..f['notePhoto'] = picked.path;
      await expectLater(
        book.commit(replace, [changed], {'bagPhoto', 'notePhoto'}),
        throwsA(isA<FileSystemException>()),
      );
      expect(book.load().single['bagPhoto'], original);
      expect(book.load().single.whereText, contains('Shelf 7'));
      expect(book.previous.existsSync(), isTrue);
      expect(temp.listSync().where((v) => v.path.endsWith('.jpg')).length, 1);
    },
  );
  testWidgets(
    'Telugu mic, contact, corrections, review gate and spoken lookup',
    (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final spoken = <String>[];
      final words = [
        'కొత్త ఆర్డర్',
        'garment Blouse, cover pink CMR, location Shelf 1, total 550',
        'location Shelf 3',
        'Where is Anushia’s blouse?',
      ];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(device, (
        call,
      ) async {
        switch (call.method) {
          case 'permission':
            return true;
          case 'listen':
            return words.removeAt(0);
          case 'speak':
            spoken.add(call.arguments['text']);
            return true;
          case 'contact':
            return ['Anushia', '0000000000'];
          default:
            return null;
        }
      });
      await tester.pumpWidget(TailorApp(WidgetBook(temp), []));
      Future<void> tap(String s) async {
        final f = find.text(s).last;
        await tester.ensureVisible(f);
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap('నొక్కి మాట్లాడండి');
      expect(find.text('ఫోన్ నంబర్ ఎంచుకోండి'), findsOneWidget);
      await tap('కాంటాక్ట్');
      expect(find.text('కొలతలు చెప్పండి లేదా ఫోటో ఇవ్వండి'), findsOneWidget);
      await tap('నేనే నమోదు చేస్తాను');
      await tap('చెప్పండి');
      await tap('చెప్పండి');
      await tap('సరే');
      await tap('సేవ్');
      expect(book.load(), isEmpty);
      await tap('సరిచూశాను · సేవ్');
      expect(book.load().single['location'], 'Shelf 3');
      await tap('నొక్కి మాట్లాడండి');
      expect(spoken.last, contains('pink CMR'));
      expect(spoken.last, contains('Shelf 3'));
      expect(tester.takeException(), isNull);
    },
  );
}
