import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tailor_book/assistant.dart';
import 'package:tailor_book/questions.dart';
import 'package:tailor_book/order_page.dart';
import 'package:tailor_book/main.dart';
import 'package:tailor_book/ledger.dart' as l;

class Scripted extends Assistant {
  final List<String> said = [];
  final List<String> heard = ['new customer', 'Anusha', 'not OK', 'ఓకే', '500'];
  final List<ImageSource> opened = [];
  final String path;
  Scripted(this.path);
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
      final book = l.Book(dir);
      final file = File('${dir.path}/sample.png')
        ..writeAsBytesSync(
          base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
          ),
        );
      final ai = Scripted(file.path);
      int scans = 0;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(device, (
        call,
      ) async {
        if (call.method == 'scan') {
          return scans++ == 0
              ? ['', 'name Tara, measurements Chest 34 in, total 900']
              : ['తెలుపు', 'CMR'];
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
      expect(ai.said.last, contains('తెలుపు · CMR'));
      await tap('OK');
      expect(find.text('ధర తర్వాత · సరిచూడండి'), findsOneWidget);
      await tap('ధర చెప్పండి');
      await tap('సరిచూడండి');
      expect(find.text('వివరాలు సరైనవేనా?'), findsOneWidget);
      expect(book.load(), isEmpty);
      expect(find.textContaining('Anusha', findRichText: true), findsWidgets);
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
      if (call.method == 'speak') said.add(call.arguments);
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
