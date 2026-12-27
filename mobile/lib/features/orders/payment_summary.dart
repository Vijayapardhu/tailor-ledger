import 'package:flutter/material.dart';
import '../../models/order.dart';
import '../../l10n/messages.dart';
import '../../widgets/theme.dart';
import '../../widgets/studio_art.dart';

class PaymentSummary extends StatelessWidget {
  final Order order;
  const PaymentSummary(this.order, {super.key});
  @override
  Widget build(BuildContext context) {
    Widget entry(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: mint, fontSize: 16),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: paper,
              ),
            ),
          ),
        ],
      ),
    );
    final paid = order.paid;
    final total = order.total;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ink,
        borderRadius: BorderRadius.circular(23),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [
              order['name'],
              Msg.outstanding,
            ].where((s) => s.isNotEmpty).join(' · '),
            style: const TextStyle(
              color: mint,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            order.balance == null ? Msg.missing : '₹${rupees(order.balance!)}',
            style: const TextStyle(
              fontSize: 36,
              color: apricot,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (total != null && total > 0)
            LinearProgressIndicator(
              value: (paid / total).clamp(0.0, 1.0),
              color: apricot,
              backgroundColor: const Color(0xff456d65),
              borderRadius: BorderRadius.circular(6),
              minHeight: 6,
              semanticsLabel: Msg.payment,
            ),
          const SizedBox(height: 16),
          const Stitch(color: Color(0xff719087)),
          const SizedBox(height: 8),
          entry(
            tr('మొత్తం', 'Total', 'कुल'),
            total == null ? Msg.missing : '₹${rupees(total)}',
          ),
          entry(tr('చెల్లించారు', 'Paid', 'भुगतान'), '₹${rupees(paid)}'),
        ],
      ),
    );
  }
}
