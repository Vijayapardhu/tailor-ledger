import 'package:tailor_book/features/orders/order_review.dart';
import 'package:tailor_book/widgets/lesson_art.dart';
import 'package:tailor_book/features/setup/setup_page.dart';
// Local screenshot harness. Fonts are loaded only into this Flutter test.
import 'dart:io';
import 'package:tailor_book/storage/profile.dart';
import 'package:tailor_book/features/home/home_page.dart';
import 'package:tailor_book/features/setup/mic_practice.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tailor_book/features/orders/order_page.dart';
import 'package:tailor_book/l10n/messages.dart';
import 'package:tailor_book/widgets/theme.dart';

import 'package:tailor_book/storage/book.dart';
import 'package:tailor_book/services/assistant.dart';
import 'package:tailor_book/models/order.dart';

void main() {
  testWidgets('render actual screens with fictional records', (t) async {
    language = Language.telugu;
    final dir = Directory.systemTemp.createTempSync('kuttu-preview-');
    addTearDown(() => dir.deleteSync(recursive: true));
    // Flutter tests do not inherit Android's Devanagari fallback.
    final hindi = File("${Platform.environment['WINDIR']}/Fonts/Nirmala.ttc");
    if (hindi.existsSync()) {
      final loader = FontLoader('PreviewHindi');
      loader.addFont(
        Future.value(ByteData.sublistView(hindi.readAsBytesSync())),
      );
      await loader.load();
    }
    final root = Platform.environment['FLUTTER_ROOT']!;
    for (final entry in {
      'Roboto': ['roboto-regular.ttf', 'roboto-bold.ttf', 'roboto-medium.ttf'],
      'MaterialIcons': ['materialicons-regular.otf'],
    }.entries) {
      final loader = FontLoader(entry.key);
      for (final name in entry.value) {
        loader.addFont(
          Future.value(
            ByteData.sublistView(
              File(
                '$root/bin/cache/artifacts/material_fonts/$name',
              ).readAsBytesSync(),
            ),
          ),
        );
      }
      await loader.load();
    }
    for (final entry in {
      'HindGuntur': [
        'hindguntur/HindGuntur-Regular.ttf',
        'hindguntur/HindGuntur-SemiBold.ttf',
        'hindguntur/HindGuntur-Bold.ttf',
      ],
      'Mandali': ['mandali/Mandali-Regular.ttf'],
      'NotoSansTelugu': ['NotoSansTelugu.ttf'],
    }.entries) {
      final font = FontLoader(entry.key);
      for (final name in entry.value) {
        font.addFont(
          Future.value(
            ByteData.sublistView(File('assets/fonts/$name').readAsBytesSync()),
          ),
        );
      }
      await font.load();
    }
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      device,
      (call) async => true,
    );
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    final key = GlobalKey();
    final orders = [
      Order(
        'a',
        {
          'name': 'అనూష',
          'garment': 'బ్లౌజ్',
          'phone': '0000000000',
          'measurements': 'షోల్డర్ 33\nలూజు 32',
          'due': '12 Jan',
          'location': 'రెండో షెల్ఫ్',
          'cover': 'White CMR bag',
          'tag': 'B-16',
          'total': '650',
          'status': 'stitching',
        },
        [],
        [],
      )..pay(15000),
      Order(
        'b',
        {
          'name': 'Divya',
          'garment': 'Kurta',
          'location': 'Blue bin',
          'cover': 'Floral bag',
          'tag': 'K-09',
          'total': '740',
          'status': 'ready',
        },
        [],
        [],
      ),
      Order(
        'c',
        {
          'name': 'Nila',
          'garment': 'Dress',
          'location': 'Shelf 3',
          'tag': 'D-31',
          'status': 'received',
        },
        [],
        [],
      ),
    ];
    await t.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: bookTheme().copyWith(
            textTheme: bookTheme().textTheme.apply(
              fontFamily: 'Roboto',
              fontFamilyFallback: [
                ...TeluguFont.hind.fallback,
                if (hindi.existsSync()) 'PreviewHindi',
              ],
            ),
          ),
          home: OrderPage(
            old: orders.first,
            book: Book(dir),
            orders: orders,
            ai: Assistant(),
            initial: '',
            start: '',
          ),
        ),
      ),
    );
    Future<void> shot(String name) async {
      await t.pumpAndSettle();
      final render =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await t.runAsync(() async {
        final image = await render.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('build/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    await shot('details-after');
    reviewOrder(t.element(find.byType(OrderPage)), orders.first, notice: '');
    await shot('order-review');
    await t.tap(find.byIcon(Icons.close).last);
    await t.pumpAndSettle();
    await t.tap(find.text('కొలతలు'));
    await shot('measurements');
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    await t.tap(find.text('డబ్బులు'));
    await shot('payments');
    await t.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: bookTheme().copyWith(
            textTheme: bookTheme().textTheme.apply(
              fontFamily: 'Roboto',
              fontFamilyFallback: [
                ...TeluguFont.hind.fallback,
                if (hindi.existsSync()) 'PreviewHindi',
              ],
            ),
          ),
          home: MicPractice(() async {}, onboarding: true),
        ),
      ),
    );
    await shot('practice');
    final illustration = t.getRect(find.byType(LessonArt));
    final header = t.getCenter(find.text(Msg.app));
    final buttonY = t.getCenter(find.byIcon(Icons.mic)).dy;
    void checkLayout(IconData icon) {
      expect(t.getRect(find.byType(LessonArt)), illustration);
      expect(t.getCenter(find.text(Msg.app)), header);
      expect(t.getCenter(find.byIcon(icon)).dy, closeTo(buttonY, 1));
    }

    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      device,
      (call) async => call.method == 'listen' ? 'కొత్త ఆర్డర్' : true,
    );
    await t.tap(find.byIcon(Icons.mic));
    await shot('practice-review');
    checkLayout(Icons.arrow_forward_rounded);
    await t.tap(find.byIcon(Icons.arrow_forward_rounded));
    await shot('hold');
    checkLayout(Icons.mic);
    final questions = ['అనూష బాకీ ఎంత?', 'ఆమె కవర్ ఎక్కడ?'];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      device,
      (call) async => call.method == 'listen' ? questions.removeAt(0) : true,
    );
    await t.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: bookTheme().copyWith(
            textTheme: bookTheme().textTheme.apply(
              fontFamily: 'Roboto',
              fontFamilyFallback: [
                ...TeluguFont.hind.fallback,
                if (hindi.existsSync()) 'PreviewHindi',
              ],
            ),
          ),
          home: Home(
            Book(dir),
            orders,
            profile: const Profile('సుధ', Language.telugu),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await shot('studio-home');
    for (int i = 0; i < 2; i++) {
      await t.tap(find.text(Msg.tapSpeak));
      await t.pumpAndSettle();
    }
    await shot('conversation');
    await t.tap(find.byIcon(Icons.tune_rounded));
    await t.pumpAndSettle();
    await shot('settings');
    await t.tap(find.byIcon(Icons.text_fields_rounded));
    await t.pumpAndSettle();
    await shot('telugu-fonts');
    final app = t.widget<MaterialApp>(find.byType(MaterialApp));
    await t.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          key: UniqueKey(),
          debugShowCheckedModeBanner: false,
          theme: app.theme,
          home: SetupPage(Book(dir), () {}),
        ),
      ),
    );
    await t.pumpAndSettle();
    await shot('language');
    checkLayout(Icons.arrow_forward_rounded);
    await t.tap(find.byIcon(Icons.arrow_forward_rounded));
    await t.pumpAndSettle();
    await shot('name');
    checkLayout(Icons.arrow_forward_rounded);
    await t.tap(find.byType(TextField));
    t.view.viewInsets = const FakeViewPadding(bottom: 330);
    await shot('name-keyboard');
    expect(
      t.getBottomRight(find.byIcon(Icons.arrow_forward_rounded)).dy,
      lessThan(844 - 330),
    );
    t.view.resetViewInsets();
    expect(t.takeException(), isNull);
  });
}
