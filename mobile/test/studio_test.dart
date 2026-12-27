import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tailor_book/features/home/home_page.dart';
import 'package:tailor_book/features/home/order_card.dart';
import 'package:tailor_book/features/orders/payment_summary.dart';
import 'package:tailor_book/l10n/messages.dart';
import 'package:tailor_book/models/order.dart';
import 'package:tailor_book/storage/book.dart';
import 'package:tailor_book/storage/profile.dart';
import 'package:tailor_book/widgets/theme.dart';

void main() {
  for (final locale in Language.values) {
    testWidgets(
      '${locale.code} narrow home, large type, fixed voice and create controls',
      (t) async {
        language = locale;
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(320, 700);
        t.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(() {
          language = Language.telugu;
          t.view.reset();
          t.platformDispatcher.clearTextScaleFactorTestValue();
        });
        final orders = List.generate(
          14,
          (i) => Order(
            '$i',
            {
              'name': 'Example $i',
              'status': 'ready',
              'tag': 'A$i',
              'total': '600',
            },
            [],
            [],
          ),
        );
        await t.pumpWidget(
          MaterialApp(
            theme: bookTheme(),
            home: Home(
              Book(Directory.systemTemp),
              orders,
              profile: Profile('Meera', locale),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(find.text(Msg.tapSpeak), findsOneWidget);
        final start = t.getCenter(find.text(Msg.tapSpeak));
        await t.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, -520),
        );
        await t.pumpAndSettle();
        expect(t.getCenter(find.text(Msg.tapSpeak)), start);
        expect(find.text(Msg.newOrder).hitTestable(), findsOneWidget);
        expect(find.byType(OrderCard), findsWidgets);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('payment summary distinguishes amount paid and balance', (
    t,
  ) async {
    final o = Order('s', {'name': 'Example', 'total': '650'}, [], [])
      ..pay(15000);
    await t.pumpWidget(
      MaterialApp(
        theme: bookTheme(),
        home: Scaffold(body: PaymentSummary(o)),
      ),
    );
    for (final amount in ['₹650', '₹150', '₹500']) {
      expect(find.text(amount), findsOneWidget);
    }
  });
}
