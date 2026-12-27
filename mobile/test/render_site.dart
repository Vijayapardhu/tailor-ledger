// Local screenshot harness. Fonts are loaded only into this Flutter test.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tailor_book/features/home/home_page.dart';
import 'package:tailor_book/l10n/messages.dart';
import 'package:tailor_book/widgets/theme.dart';
import 'package:tailor_book/storage/profile.dart';
import 'package:tailor_book/storage/book.dart';
import 'package:tailor_book/services/assistant.dart';
import 'package:tailor_book/models/order.dart';

void main() {
  testWidgets('render actual screens with fictional records', (t) async {
    language = Language.english;
    final dir = Directory.systemTemp.createTempSync('kuttu-preview-');
    addTearDown(() => dir.deleteSync(recursive: true));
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
          'name': 'Anusha',
          'garment': 'Blouse',
          'location': 'Rack 2, top shelf',
          'cover': 'Pink bag with a star',
          'tag': 'B-16',
          'total': '800',
          'status': 'stitching',
        },
        [],
        [],
      )..pay(30000),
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
    // App bars and filled buttons have independent styles. Flutter tests
    // otherwise resolve their text to the block-shaped test font.
    final theme = bookTheme();
    final buttons = theme.filledButtonTheme.style!;
    await t.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme.copyWith(
            appBarTheme: theme.appBarTheme.copyWith(
              titleTextStyle: theme.appBarTheme.titleTextStyle!.copyWith(
                fontFamily: 'Roboto',
              ),
            ),
            filledButtonTheme: FilledButtonThemeData(
              style: buttons.copyWith(
                textStyle: WidgetStatePropertyAll(
                  buttons.textStyle!
                      .resolve({})!
                      .copyWith(fontFamily: 'Roboto'),
                ),
              ),
            ),
            textTheme: bookTheme().textTheme.apply(fontFamily: 'Roboto'),
          ),
          home: Home(
            Book(dir),
            orders,
            profile: const Profile('Meera', Language.english),
          ),
        ),
      ),
    );
    Future<void> shot(String name) async {
      await t.pumpAndSettle();
      final render =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await t.runAsync(() async {
        final image = await render.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          '../landing/$name.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    await shot('book');
    await t.tap(find.text('New order'));
    await shot('intake');
    expect(t.takeException(), isNull);
  });
}
