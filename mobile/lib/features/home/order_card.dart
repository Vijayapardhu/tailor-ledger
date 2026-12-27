import 'dart:io';
import 'package:flutter/material.dart';
import '../../l10n/messages.dart';
import '../../models/order.dart';
import '../../widgets/theme.dart';

class OrderCard extends StatelessWidget {
  final Order o;
  final VoidCallback open, speak;
  const OrderCard(this.o, {required this.open, required this.speak, super.key});
  @override
  Widget build(BuildContext context) {
    final due = o.balance;
    final caption = [
      o['garment'],
      o['tag'],
      if (o['tag'].isEmpty) o['phone'],
    ].where((s) => s.isNotEmpty).join('  ·  ');
    final name = o['name'].isEmpty ? o.title : o['name'];
    final ready = statusId(o['status']) == 'ready';
    final fallback = ColoredBox(
      color: ready ? mint : const Color(0xffffe6cf),
      child: Center(
        child: Icon(
          ready ? Icons.task_alt_rounded : Icons.checkroom_rounded,
          color: ready ? pine : rust,
          size: 28,
        ),
      ),
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: open,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: SizedBox(
                      width: 52,
                      height: 62,
                      child: o['bagPhoto'].isEmpty
                          ? fallback
                          : Image.file(
                              File(o['bagPhoto']),
                              cacheWidth: 180,
                              fit: BoxFit.cover,
                              errorBuilder: (_, e, s) => fallback,
                            ),
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name.isEmpty ? o['phone'] : name,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                        if (caption.isNotEmpty)
                          Text(
                            caption,
                            style: const TextStyle(fontSize: 15, color: muted),
                          ),
                        if (o['location'].isNotEmpty || o['cover'].isNotEmpty)
                          Text(
                            o['location'].isEmpty ? o['cover'] : o['location'],
                            style: const TextStyle(
                              fontSize: 14,
                              color: pine,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    flex: 1,
                    fit: FlexFit.tight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          due == null
                              ? Msg.missing
                              : due == 0
                              ? tr('చెల్లించారు', 'Paid', 'भुगतान हुआ')
                              : '₹${rupees(due)}',
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            color: due == 0 ? pine : rust,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        if (o['due'].isNotEmpty || o['status'].isNotEmpty)
                          Text(
                            o['due'].isEmpty
                                ? statusLabel(o['status'])
                                : o['due'],
                            textAlign: TextAlign.end,
                            style: const TextStyle(fontSize: 13, color: muted),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: Msg.where,
                    onPressed: speak,
                    icon: const Icon(Icons.volume_up_outlined, color: pine),
                  ),
                ],
              ),
            ),
            const Divider(),
          ],
        ),
      ),
    );
  }
}
