import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tailor_book/features/setup/setup_page.dart';
import 'package:tailor_book/l10n/messages.dart';
import 'package:tailor_book/models/diary.dart';
import 'package:tailor_book/models/search.dart' hide find;
import 'package:tailor_book/services/assistant.dart';
import 'package:tailor_book/storage/book.dart';
import 'package:tailor_book/storage/profile.dart';

void main() {
  setUp(() => language = Language.english);
  tearDown(() => language = Language.telugu);
  test('printed diary lines excluded and unknown fractions preserved', () {
    final note = Diary.parse({
      'text':
          'October\nRALCO TYRES\n06\nTuesday\nsho - 14\nluu - 32\nx 26 1/2\n07',
      'uncertain': false,
    });
    expect(note.expanded, 'sho (Shoulder) - 14\nluu (Loose) - 32\nx 26 1/2');
    expect(note.uncertain, isTrue);
    language = Language.telugu;
    expect(note.expanded, contains('భుజం'));
  });
  test('language routing and local preference survive restart', () async {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    await const Profile('Example', Language.hindi).save(dir);
    expect((await Profile.read(dir))!.locale, Language.hindi);
    expect(Language.parse('xx'), Language.english);
    expect(wantsNew('नया ऑर्डर'), isTrue);
    expect(wantsDues('कितना बकाया'), isTrue);
    expect(wantsNew('కొత్త ఆర్డర్'), isTrue);
  });
  test('bridge refuses LAN, credentials, paths and privileged ports', () {
    expect(Bridge.validate('http://127.0.0.1:4173').port, 4173);
    for (final bad in [
      'http://10.0.0.1:4173',
      'http://x@127.0.0.1:4173',
      'http://127.0.0.1:4173/path',
      'http://127.0.0.1:22',
    ]) {
      expect(() => Bridge.validate(bad), throwsFormatException);
    }
  });
  test('Dictate ignores degraded cleanup and rejects missing source', () {
    expect(
      Dictation.parse('{"transcript":"500","text":"50","degraded":true}').text,
      '500',
    );
    expect(() => Dictation.parse('{"text":"50"}'), throwsA(isA<BridgeError>()));
  });
  testWidgets('conflicting prices stay visible and original can be chosen', (
    t,
  ) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold()));
    final result = reviewDictation(
      t.element(find.byType(Scaffold)),
      Dictation('500', '50', false),
    );
    await t.pumpAndSettle();
    expect(find.byType(SelectableText), findsOneWidget);
    await t.tap(find.text('Use original'));
    await t.pumpAndSettle();
    expect(await result, '500');
  });
  testWidgets('no audio capture after denied permission', (t) async {
    final calls = <String>[];
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(device, (call) async {
      calls.add(call.method);
      return call.method == 'permission' ? false : null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(device, null));
    await t.pumpWidget(const MaterialApp(home: Scaffold()));
    final result = Assistant().hear(t.element(find.byType(Scaffold)));
    await t.pumpAndSettle();
    expect(find.text(Msg.micPermission), findsOneWidget);
    Navigator.of(t.element(find.byType(AlertDialog))).pop();
    await t.pumpAndSettle();
    expect(await result, isNull);
    expect(calls, isNot(contains('listen')));
    expect(calls, isNot(contains('start')));
  });
  testWidgets('narrow large print onboarding changes language', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 760);
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(() {
      t.view.reset();
      t.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await t.pumpWidget(
      MaterialApp(home: SetupPage(Book(Directory.systemTemp), () {})),
    );
    final hindi = find.text(Language.hindi.label);
    await t.ensureVisible(hindi);
    await t.tap(hindi);
    await t.pumpAndSettle();
    expect(language, Language.hindi);
    expect(find.text('भाषा चुनें'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
