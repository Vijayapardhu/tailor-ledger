import 'dart:io';
import '../../widgets/studio_art.dart';
import 'package:flutter/material.dart';
import '../../models/order.dart';
import '../../l10n/messages.dart';
import '../../widgets/theme.dart';

enum OrderSection {
  customer,
  work,
  sizes,
  bag,
  money,
  more;

  String get title => switch (this) {
    customer => tr('కస్టమర్', 'Customer', 'ग्राहक'),
    work => tr('కుట్టు పని', 'Garment & due date', 'सिलाई और तारीख'),
    sizes => tr('కొలతలు', 'Measurements', 'नाप'),
    bag => tr('కవర్ ఎక్కడ?', 'Where is the bag?', 'थैली कहाँ है?'),
    money => tr('డబ్బులు', 'Payments', 'पैसे'),
    more => tr('ఇతర వివరాలు', 'More options', 'अन्य विकल्प'),
  };
}

class OrderOverview extends StatelessWidget {
  final Order order;
  final ValueChanged<OrderSection> open;
  const OrderOverview(this.order, this.open, {super.key});
  String summary(List<String> values) =>
      values.where((v) => v.trim().isNotEmpty).join('  ·  ');
  @override
  Widget build(BuildContext context) {
    final o = order;
    final date = o['due'];
    final balance = o.balance;
    final work = summary([o['garment'], statusLabel(o['status'])]);
    final bag = summary([o['location'], o['tag'], o['cover']]);
    final sizes = o['measurements'].replaceAll('\n', '   ·   ');
    final name = o['name'].isEmpty ? OrderSection.customer.title : o['name'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: ink,
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(24),
          child: Column(
            children: [
              InkWell(
                onTap: () => open(OrderSection.customer),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(21, 21, 18, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontSize: 29,
                                fontWeight: FontWeight.bold,
                                color: paper,
                                height: 1.35,
                              ),
                            ),
                            if (o['phone'].isNotEmpty)
                              Text(
                                o['phone'],
                                style: const TextStyle(
                                  color: mint,
                                  fontSize: 17,
                                  letterSpacing: 1.1,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const CircleAvatar(
                        backgroundColor: Color(0xff305550),
                        foregroundColor: apricot,
                        child: Icon(Icons.edit_outlined, size: 21),
                      ),
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 18),
                child: Stitch(color: Color(0xff719087)),
              ),
              InkWell(
                onTap: () => open(OrderSection.work),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 18,
                    horizontal: 20,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.checkroom_rounded,
                        color: apricot,
                        size: 30,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              work.isEmpty ? OrderSection.work.title : work,
                              style: const TextStyle(
                                color: paper,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              summary([Msg.due.split(' · ').first, date]),
                              style: const TextStyle(
                                fontSize: 16,
                                color: apricot,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: mint),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Material(
          color: Colors.white,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            side: const BorderSide(color: line),
            borderRadius: BorderRadius.circular(23),
          ),
          child: Column(
            children: [
              row(
                OrderSection.sizes,
                Icons.straighten_rounded,
                mint,
                pine,
                sizes.isEmpty
                    ? tr(
                        'చెప్పండి లేదా ఫోటో తీయండి',
                        'Speak or take a photo',
                        'बोलें या फोटो लें',
                      )
                    : sizes,
              ),
              const Divider(indent: 18, endIndent: 18),
              row(
                OrderSection.bag,
                Icons.shopping_bag_outlined,
                const Color(0xffffe6cf),
                rust,
                bag.isEmpty
                    ? tr(
                        'ఫోటో, పెట్టిన చోటు',
                        'Photo and storage location',
                        'फोटो और जगह',
                      )
                    : bag,
                image: o['bagPhoto'],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 18),
                child: Stitch(color: Color(0xffc8c3b8)),
              ),
              row(
                OrderSection.money,
                Icons.currency_rupee_rounded,
                const Color(0xfffaebbf),
                const Color(0xff795309),
                balance == null
                    ? Msg.price.split(' · ').first
                    : balance == 0
                    ? tr(
                        'పూర్తిగా చెల్లించారు',
                        'Paid in full',
                        'पूरा भुगतान हुआ',
                      )
                    : tr('ఇంకా రావాలి', 'Still due', 'बाकी है'),
                amount: balance == null ? null : '₹${rupees(balance)}',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget row(
    OrderSection section,
    IconData icon,
    Color bg,
    Color fg,
    String text, {
    String? amount,
    String image = '',
  }) {
    final fallback = ColoredBox(
      color: bg,
      child: Icon(icon, color: fg, size: 28),
    );
    return InkWell(
      onTap: () => open(section),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(17, 22, 14, 22),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox.square(
                dimension: 52,
                child: image.isEmpty
                    ? fallback
                    : Image.file(
                        File(image),
                        fit: BoxFit.cover,
                        cacheWidth: 180,
                        errorBuilder: (_, e, s) => fallback,
                      ),
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    section.title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (amount == null)
                    Text(
                      text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, color: muted),
                    )
                  else
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      children: [
                        Text(
                          amount,
                          style: const TextStyle(
                            fontSize: 23,
                            color: rust,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          text,
                          style: const TextStyle(fontSize: 15, color: muted),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: muted),
          ],
        ),
      ),
    );
  }
}
