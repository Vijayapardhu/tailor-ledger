import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tailor_book/features/setup/setup_page.dart';
import 'package:tailor_book/features/setup/settings_page.dart';
import 'package:tailor_book/l10n/messages.dart';
import 'package:tailor_book/storage/profile.dart';
import 'package:tailor_book/storage/book.dart';
import 'package:tailor_book/widgets/app_zoom.dart';

void main() {
  late Directory dir;
  setUp(() {
    language = Language.english;
    dir = Directory.systemTemp.createTempSync('setup-test');
  });
  tearDown(() {
    language = Language.telugu;
    dir.deleteSync(recursive: true);
  });
  testWidgets('language and name are separate, with no backup controls', (
    t,
  ) async {
    await t.pumpWidget(MaterialApp(home: SetupPage(Book(dir), () {})));
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Export backup'), findsNothing);
    await t.scrollUntilVisible(
      find.text('Next'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Next'));
    await t.pumpAndSettle();
    expect(find.text('Choose a language'), findsNothing);
    await t.scrollUntilVisible(
      find.text('Next'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Next'));
    await t.pumpAndSettle();
    expect(find.text(Msg.nameError), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Test');
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.text('Next'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Next'));
    await t.pumpAndSettle();
    expect(find.text('Test'), findsOneWidget);
  });
  test('limits zoom for narrow screens and invalid preferences', () {
    expect(AppZoom.scale(320, 120), 1);
    expect(AppZoom.scale(400, 180), 1.2);
    expect(AppZoom.scale(400, -5), .9);
    expect(Profile.validZoom(null), 100);
  });
  testWidgets('settings resize buttons and keep backups accessible', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 740);
    addTearDown(t.view.reset);
    final current = ValueNotifier(
      const Profile('Sample', Language.english, practiced: true),
    );
    await t.pumpWidget(
      ValueListenableBuilder<Profile>(
        valueListenable: current,
        builder: (context, p, _) => MaterialApp(
          builder: (c, w) => AppZoom(p.zoom, w!),
          home: SettingsPage(
            Book(dir),
            () {},
            current: p,
            onProfile: (v) => current.value = v,
          ),
        ),
      ),
    );
    for (final value in [110, 120]) {
      await t.runAsync(() async {
        await t.tap(find.byIcon(Icons.add));
        for (var i = 0; i < 100 && current.value.zoom != value; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await t.pumpAndSettle();
      expect(find.text('$value%'), findsOneWidget);
    }
    expect(
      t
          .widget<IconButton>(
            find.ancestor(
              of: find.byIcon(Icons.add),
              matching: find.byWidgetPredicate((w) => w is IconButton),
            ),
          )
          .onPressed,
      isNull,
    );
    await t.ensureVisible(find.text('Restore backup'));
    await t.pumpAndSettle();
    expect(find.text('Restore backup').hitTestable(), findsOneWidget);
    expect((await t.runAsync(() => Profile.read(dir)))!.zoom, 120);
  });
}
