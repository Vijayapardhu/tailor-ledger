import 'package:flutter/material.dart';
import '../../l10n/messages.dart';
import '../../models/order.dart';
import '../../widgets/theme.dart';

Future<bool> reviewOrder(
  BuildContext context,
  Order order, {
  required String notice,
  List<Order> similar = const [],
  Map<String, String>? changes,
  String? evidence,
}) async {
  final finalCheck = changes == null;
  final values =
      changes ??
      {
        for (final key in labels.keys)
          if (order[key].isNotEmpty) key: order[key],
      };
  Widget row(String label, String value, {String? old, bool money = false}) =>
      LayoutBuilder(
        builder: (context, box) {
          final stacked =
              box.maxWidth < 260 ||
              MediaQuery.textScalerOf(context).scale(16) > 20 ||
              value.length > 28 ||
              value.contains('\n');
          final caption = Text(
            label,
            style: TextStyle(color: money ? mint : muted, fontSize: 15),
          );
          final data = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (old != null && old.isNotEmpty && old != value)
                Text(
                  old,
                  style: const TextStyle(
                    color: muted,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              Text(
                value,
                style: TextStyle(
                  color: money ? apricot : ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 17,
                ),
              ),
            ],
          );
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: stacked
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [caption, data],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 4, child: caption),
                      const SizedBox(width: 12),
                      Expanded(flex: 6, child: data),
                    ],
                  ),
          );
        },
      );
  Widget card(
    IconData icon,
    String title,
    List<Widget> rows, {
    bool money = false,
  }) {
    if (rows.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: money ? ink : Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 21, color: money ? apricot : pine),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: money ? Colors.white : pine,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Divider(color: money ? muted : line),
          ),
          ...rows,
        ],
      ),
    );
  }

  List<Widget> entries(List<String> keys) => [
    for (final k in keys)
      if (values.containsKey(k))
        row(
          (labels[k] ?? Msg.payment).split(' · ').first,
          values[k]!,
          old: finalCheck ? null : order[k],
        ),
  ];
  final content = <Widget>[
    if (notice.trim().isNotEmpty)
      Container(
        padding: const EdgeInsets.all(14),
        margin: const EdgeInsets.only(bottom: 12),
        color: apricot,
        child: Text(notice.trim(), style: const TextStyle(color: ink)),
      ),
    card(
      Icons.person_outline_rounded,
      tr('కస్టమర్', 'Customer', 'ग्राहक'),
      entries(['name', 'phone']),
    ),
    if (finalCheck)
      card(
        Icons.account_balance_wallet_outlined,
        tr('లెక్క', 'Payment', 'हिसाब'),
        [
          row(
            tr('ధర', 'Price', 'कीमत'),
            order.total == null ? Msg.missing : '₹${rupees(order.total!)}',
            money: true,
          ),
          row(
            tr('చెల్లించారు', 'Paid', 'भुगतान'),
            '₹${rupees(order.paid)}',
            money: true,
          ),
          if (order.balance != null)
            row(Msg.outstanding, '₹${rupees(order.balance!)}', money: true),
        ],
        money: true,
      )
    else
      card(
        Icons.account_balance_wallet_outlined,
        Msg.payment,
        entries(['total', 'paid']),
      ),
    card(Icons.checkroom_rounded, tr('ఆర్డర్', 'Order', 'ऑर्डर'), [
      ...entries(['garment', 'due']),
      if (finalCheck)
        row(tr('స్థితి', 'Status', 'स्थिति'), statusLabel(order['status'])),
      ...entries(['measurements']),
    ]),
    card(
      Icons.shopping_bag_outlined,
      tr('కవర్ వివరాలు', 'Fabric bag', 'थैली'),
      entries(['cover', 'tag', 'location']),
    ),
    if (evidence != null)
      card(Icons.mic_none_rounded, tr('మూలం', 'Source', 'स्रोत'), [
        Text(evidence),
      ]),
    if (similar.isNotEmpty)
      card(
        Icons.content_copy_rounded,
        tr(
          'ఇలాంటి ఆర్డర్లు · విడిగా ఉంటాయి',
          'Possible duplicates · kept separate',
          'मिलते ऑर्डर अलग रहेंगे',
        ),
        [
          for (final other in similar)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(other.whereText),
            ),
        ],
      ),
  ];
  return await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: paper,
        builder: (ctx) => SafeArea(
          child: FractionallySizedBox(
            heightFactor: .94,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 12, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          finalCheck ? Msg.reviewOrder : Msg.check,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: ink,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: Msg.cancel,
                        onPressed: () => Navigator.pop(ctx, false),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Scrollbar(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: content,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Flexible(
                        child: TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: Text(
                            finalCheck
                                ? tr('సవరించు', 'Edit', 'बदलें')
                                : Msg.cancel,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text(
                            finalCheck ? Msg.verifiedSave : Msg.okay,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ) ==
      true;
}
