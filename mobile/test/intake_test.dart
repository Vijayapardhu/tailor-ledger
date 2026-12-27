import 'dart:io';
import 'package:tailor_book/services/photos.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tailor_book/services/assistant.dart';
import 'package:tailor_book/models/questions.dart';
import 'package:tailor_book/features/orders/order_page.dart';
import 'package:tailor_book/main.dart';
import 'package:tailor_book/models/order.dart' as l;
import 'package:tailor_book/models/search.dart' as l;
import 'package:tailor_book/storage/book.dart' as l;

// Keep real file IO but use the test event loop instead of a background isolate.
class _IntakeBook extends l.Book {
  _IntakeBook(super.dir);
  @override
  Future<T> worker<T>(T Function() task) => Future.sync(task);
}

class Scripted extends Assistant {
  final List<String> said = [];
  final List<String> heard = [
    'new customer',
    'Anusha',
    'not OK',
    'ఓకే',
    'ధర ఐదు వందల యాభై రూపాయలు.',
  ];
  final List<ImageSource> opened = [];
  final String path;
  Scripted(this.path) {
    cloud = true;
  }
  @override
  Future<String> sendFile(File file, bool photo) async =>
      jsonEncode({'text': 'Chest 34 in', 'uncertain': false});
  @override
  Future<void> stop() async {}
  @override
  Future<void> finishPrompt() async {}
  @override
  Future<String?> hear(BuildContext context) async => heard.removeAt(0);
  @override
  Future<void> say(String s) async {
    said.add(s);
  }

  @override
  Future<XFile?> pick(ImageSource from) async {
    opened.add(from);
    if (opened.length == 2) return null;
    return XFile(path);
  }
}

void main() {
  testWidgets('shop and colour only, never branch or slogan', (t) async {
    final m = t.binding.defaultBinaryMessenger;
    m.setMockMethodCallHandler(
      device,
      (call) async => [
        'white',
        'LUCKY',
        '',
        'LUCKY®\ns h o p p i n g   m a l l\nwomen men kids\nTEST CITY',
      ],
    );
    addTearDown(() => m.setMockMethodCallHandler(device, null));
    final scan = await readPhoto(Assistant(), 'synthetic', true);
    expect(scan.suggestion, 'Lucky Shopping Mall కవర్ · తెలుపు');
    expect(scan.lettering, isEmpty);
    expect(shopName('WTSC', 'WTSC'), isEmpty);
    expect(shopName('OTHER', 'OTHER Shopping Mall'), 'Other Shopping Mall');
  });
  testWidgets('hold twice, release appends, no dialog or auto-advance', (
    t,
  ) async {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    final m = t.binding.defaultBinaryMessenger;
    final ai = Scripted('synthetic')..cloud = false;
    final values = ['షోల్డర్ 33', 'లూజు 32'];
    var stops = 0;
    m.setMockMethodCallHandler(device, (call) async {
      if (call.method == 'permission') return true;
      if (call.method == 'listen') return values.removeAt(0);
      if (call.method == 'endListening') stops++;
      return null;
    });
    addTearDown(() => m.setMockMethodCallHandler(device, null));
    final book = l.Book(dir);
    await t.pumpWidget(
      MaterialApp(
        home: OrderPage(
          old: null,
          book: book,
          orders: [],
          ai: ai,
          initial: '',
          start: '',
        ),
      ),
    );
    await t.pumpAndSettle();
    Future<void> tap(String label) async {
      final f = find.text(label).last;
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap('చెప్పండి');
    await t.enterText(find.byType(TextField).last, '0000000000');
    await tap('తర్వాత · పేరు చెప్పండి');
    for (var i = 0; i < 2; i++) {
      final mic = find.textContaining('నొక్కి పట్టుకోండి').last;
      await t.ensureVisible(mic);
      await t.pumpAndSettle();
      final gesture = await t.startGesture(t.getCenter(mic));
      await t.pump(const Duration(milliseconds: 600));
      await t.pump();
      expect(find.byType(AlertDialog), findsNothing);
      expect(stops, i);
      await gesture.up();
      await t.pumpAndSettle();
      expect(stops, i + 1);
    }
    expect(find.text('షోల్డర్ 33\nలూజు 32', findRichText: true), findsWidgets);
    expect(find.text('కొనసాగించండి'), findsOneWidget);
    expect(ai.opened, isEmpty);
    expect(book.load(), isEmpty);
  });
  testWidgets('optional cover print stays separate even for a plausible logo', (
    t,
  ) async {
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      device,
      (call) async => ['white', 'CMR', ''],
    );
    addTearDown(() => messenger.setMockMethodCallHandler(device, null));
    final scan = await readPhoto(Assistant(), 'synthetic', true);
    expect(scan.suggestion, 'తెలుపు');
    expect(scan.raw, isNot(contains('CMR')));
    expect(scan.withLetters(scan.suggestion), 'తెలుపు · CMR');
  });

  l.Order sample(String id, String name, String phone, String price) => l.Order(
    id,
    {'name': name, 'phone': phone, 'total': price, 'cover': 'తెలుపు CMR'},
    [],
    [],
  );
  test(
    'named questions aggregate only that account and handle missing prices',
    () {
      final a = sample('1', 'Anusha', '0000000000', '500')..pay(12000);
      final b = sample('2', 'Anusha', '0000000000', '40');
      final c = sample('3', 'Tara', '0000000001', '600');
      final unpriced = sample('4', 'Anusha', '0000000000', '');
      for (final question in [
        "How much Anusha's baki?",
        'అనూష బాకీ ఎంత?',
        'How much is Anusha’s outstanding money?',
      ]) {
        expect(l.wantsDues(question), isTrue);
        final answer = balanceAnswer([a, b, c, unpriced], question);
        expect(answer.orders, [a, b, unpriced]);
        expect(answer.message, contains('420 రూపాయలు'));
        expect(answer.message, contains('ధర తెలియదు'));
      }
      expect(balanceAnswer([a, b, c], 'బాకీ ఎంత?').global, isTrue);
      expect(balanceAnswer([a, b, c], 'Mina balance').orders, isEmpty);
      expect(
        balanceAnswer([
          a,
          b,
          c,
          sample('5', 'Anusha', '0000000002', '20'),
        ], 'Anusha balance').choose,
        isTrue,
      );
      expect(accountAnswer([unpriced]).message, isNot(contains('బాకీ లేదు')));
      expect(accountAnswer([b..pay(4000)]).message, contains('బాకీ లేదు'));
      expect(coverMatches([a, c], 'అనూష ఏ కవర్ తెచ్చింది?'), [a]);
      expect(l.wantsNew('quote order this call'), isTrue);
      expect(isApproval('not OK'), isFalse);
    },
  );
  testWidgets(
    'new number, voice name, measurements, OK, automatic camera, cancel, retake, price and review',
    (t) async {
      final dir = Directory.systemTemp.createTempSync('synthetic-intake-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final book = _IntakeBook(dir);
      final file = File('${dir.path}/sample.png')
        ..writeAsBytesSync(
          base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
          ),
        );
      final ai = Scripted(file.path);

      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(device, (
        call,
      ) async {
        if (call.method == 'scan') {
          return ['pink', 'WTSC', 'stars'];
        }
        return null;
      });
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      t.view.physicalSize = const Size(375, 812);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          home: OrderPage(
            old: null,
            book: book,
            orders: [],
            ai: ai,
            initial: 'కొత్త ఆర్డర్',
            start: '',
          ),
        ),
      );
      await t.pumpAndSettle();
      Future<void> tap(String label) async {
        final f = find.text(label).last;
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await tap('చెప్పండి');
      await t.enterText(find.byType(TextField).last, '123');
      await tap('తర్వాత · పేరు చెప్పండి');
      expect(find.text('నంబర్ సరిచూడండి'), findsOneWidget);
      await t.enterText(find.byType(TextField).last, '0000000000');
      await tap('తర్వాత · పేరు చెప్పండి');
      expect(ai.said.last, contains('Anusha'));
      await tap('గ్యాలరీ');
      expect(ai.said.last, contains('Chest 34 in'));
      expect(ai.opened, [ImageSource.gallery]);
      await tap('OK చెప్పండి');
      expect(ai.opened, [ImageSource.gallery]);
      await tap('OK చెప్పండి');
      expect(ai.opened, [ImageSource.gallery, ImageSource.camera]);
      expect(find.text('కవర్ ఫోటో తీయండి'), findsOneWidget);
      await tap('కెమెరా');
      expect(ai.said.last, contains('గులాబీ · నక్షత్రాల డిజైన్'));
      expect(ai.said.last, isNot(contains('WTSC')));
      expect(find.textContaining('WTSC'), findsOneWidget);
      await tap('OK');
      expect(find.text('ధర తర్వాత · సరిచూడండి'), findsOneWidget);
      await tap('ధర చెప్పండి');
      expect(ai.heard, isEmpty);
      expect(find.text('₹550'), findsOneWidget);
      await tap('సరిచూడండి');
      expect(find.text('వివరాలు సరైనవేనా?'), findsOneWidget);
      expect(book.load(), isEmpty);
      expect(find.textContaining('WTSC', findRichText: true), findsNothing);
      expect(find.textContaining('Anusha', findRichText: true), findsWidgets);
      expect(find.text('Chest 34 in'), findsWidgets);
      await tap('సేవ్ చేయండి');
      final saved = l.Book(dir).load().single;
      expect(saved.total, 55000);
      expect(saved.balance, 55000);
      expect(saved.history.join(' '), contains('ఐదు వందల యాభై'));
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('home speaks requested balance and cover', (t) async {
    final dir = Directory.systemTemp.createTempSync('synthetic-query-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final said = <String>[];
    final questions = [
      "How much is Anusha's outstanding money?",
      'అనూష ఏ కవర్ తెచ్చింది?',
    ];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(device, (
      call,
    ) async {
      if (call.method == 'listen') return questions.removeAt(0);
      if (call.method == 'speak') said.add(call.arguments['text']);
      return true;
    });
    await t.pumpWidget(
      TailorApp(l.Book(dir), [
        sample('a', 'Anusha', '0000000000', '100'),
        sample('b', 'Tara', '0000000001', '900'),
      ]),
    );
    await t.tap(find.text('నొక్కి మాట్లాడండి'));
    await t.pumpAndSettle();
    expect(said.last, contains('100 రూపాయలు'));
    await t.tap(find.text('నొక్కి మాట్లాడండి'));
    await t.pumpAndSettle();
    expect(said.last, contains('తెలుపు CMR'));
  });
}
