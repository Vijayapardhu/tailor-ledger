import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tailor_book/features/setup/mic_practice.dart';
import 'package:tailor_book/features/orders/order_page.dart';
import 'package:tailor_book/l10n/messages.dart';
import 'package:tailor_book/models/order.dart';
import 'package:tailor_book/services/assistant.dart';
import 'package:tailor_book/services/speech_pause.dart';
import 'package:tailor_book/storage/book.dart';
import 'package:tailor_book/storage/profile.dart';
import 'package:tailor_book/widgets/listening.dart';

void main() {
  test(
    'Telugu font preferences round trip and unknown choices use Hind Guntur',
    () async {
      final dir = Directory.systemTemp.createTempSync('type-');
      addTearDown(() => dir.deleteSync(recursive: true));
      expect(TeluguFont.parse(null), TeluguFont.hind);
      expect(TeluguFont.parse('unknown'), TeluguFont.hind);
      for (final font in TeluguFont.values) {
        await Profile(
          'Test',
          Language.telugu,
          practiced: true,
          font: font,
        ).save(dir);
        final profile = (await Profile.read(dir))!;
        expect(profile.font, font);
        expect(profile.practiced, isTrue);
      }
    },
  );
  setUp(() => language = Language.english);
  tearDown(() => language = Language.telugu);
  test('short pauses and an isolated tap never submit a clip', () {
    final quiet = SpeechPause();
    expect(quiet.sample(120, 7000), isNull);
    expect(quiet.sample(7600, 50), SpeechEnd.quiet);
    final voice = SpeechPause();
    expect(voice.sample(300, 3000), isNull);
    expect(voice.sample(420, 3500), isNull);
    expect(voice.sample(1400, 50), isNull);
    expect(voice.sample(1500, 5000), isNull);
    expect(voice.sample(2960, 50), SpeechEnd.complete);
    expect(voice.sample(24000, 5000), SpeechEnd.expired);
  });
  testWidgets('cloud listener closes after speech without a submit tap', (
    t,
  ) async {
    int count = 0;
    await t.pumpWidget(const MaterialApp(home: Scaffold()));
    final result = showDialog<bool>(
      context: t.element(find.byType(Scaffold)),
      builder: (_) => Listening(
        () async => count++ < 4 ? 3500 : 15,
        elapsedMs: () => count * 125,
      ),
    );
    for (int i = 0; i < 24; i++) {
      await t.pump(const Duration(milliseconds: 125));
    }
    expect(find.byType(Listening), findsNothing);
    expect(await result, isTrue);
  });
  test(
    'existing profiles get practice once without losing language or name',
    () async {
      final dir = Directory.systemTemp.createTempSync('practice');
      addTearDown(() => dir.deleteSync(recursive: true));
      File(
        '${dir.path}/profile.json',
      ).writeAsStringSync('{"name":"Example","language":"te-IN"}');
      final old = (await Profile.read(dir))!;
      expect(old.practiced, isFalse);
      await Profile(old.name, old.locale, practiced: true).save(dir);
      final updated = (await Profile.read(dir))!;
      expect(updated.practiced, isTrue);
      expect(updated.locale, Language.telugu);
      expect(updated.name, 'Example');
    },
  );
  testWidgets(
    'practice uses real tap and hold paths and never stores a record',
    (t) async {
      final messenger = t.binding.defaultBinaryMessenger;
      final replies = ['New order', 'Shoulder 33'];
      messenger.setMockMethodCallHandler(
        device,
        (c) async => c.method == 'listen' ? replies.removeAt(0) : true,
      );
      addTearDown(() => messenger.setMockMethodCallHandler(device, null));
      bool done = false;
      await t.pumpWidget(
        MaterialApp(
          home: MicPractice(() async {
            done = true;
          }),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Tap once').last);
      await t.pumpAndSettle();
      expect(find.text('New order'), findsOneWidget);
      await t.ensureVisible(find.text('Next'));
      await t.tap(find.text('Next'));
      await t.pumpAndSettle();
      final hold = find.text('Hold while speaking').last;
      await t.ensureVisible(hold);
      final press = await t.startGesture(t.getCenter(hold));
      await t.pump(const Duration(milliseconds: 650));
      await t.pump();
      await press.up();
      await t.pumpAndSettle();
      expect(find.text('Shoulder 33'), findsOneWidget);
      expect(done, isFalse);
      await t.ensureVisible(find.text(Msg.done));
      await t.tap(find.text(Msg.done));
      await t.pumpAndSettle();
      expect(done, isTrue);
    },
  );
  testWidgets(
    'overview opens focused measurements, tap appends, payment remains accessible',
    (t) async {
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        device,
        (c) async => c.method == 'listen' ? 'Waist 30' : true,
      );
      addTearDown(() => messenger.setMockMethodCallHandler(device, null));
      t.view.physicalSize = const Size(320, 740);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(() {
        t.view.reset();
        t.platformDispatcher.clearTextScaleFactorTestValue();
      });
      final order = Order(
        'sample',
        {'name': 'Test', 'total': '500', 'measurements': 'Shoulder 33'},
        [],
        [],
      );
      await t.pumpWidget(
        MaterialApp(
          home: OrderPage(
            old: order,
            book: Book(Directory.systemTemp),
            orders: [order],
            ai: Assistant(),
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

      expect(find.byIcon(Icons.mic), findsOneWidget);
      await tap('Measurements');
      await tap('Tap or hold to speak');
      expect(find.text('Shoulder 33\nWaist 30'), findsOneWidget);
      expect(order['measurements'], 'Shoulder 33');
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      await tap('Payments');
      expect(find.text(Msg.paymentAdd), findsOneWidget);
      final replies = ['Price is ₹1,250.50.', '500 or 600'];
      messenger.setMockMethodCallHandler(
        device,
        (c) async => c.method == 'listen' ? replies.removeAt(0) : true,
      );
      for (var i = 0; i < 2; i++) {
        final mic = find.byTooltip(Msg.price);
        await t.ensureVisible(mic);
        await t.pumpAndSettle();
        await t.tap(mic);
        await t.pumpAndSettle();
        expect(find.text('₹1250.50'), findsWidgets);
      }
      await tap(Msg.save);
      expect(find.text(Msg.reviewOrder), findsOneWidget);
      await tap('Edit');
      expect(order['total'], '500');
      expect(t.takeException(), isNull);
    },
  );
}
