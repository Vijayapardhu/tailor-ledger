import 'package:flutter/material.dart';
import '../../models/questions.dart';
import '../../models/order.dart';
import '../../l10n/messages.dart';
import '../../widgets/theme.dart';

String get askBook =>
    tr('ఆర్డర్ల గురించి అడగండి', 'Ask about orders', 'ऑर्डर के बारे में पूछें');

class ConversationPanel extends StatelessWidget {
  final String heard;
  final Answer answer;
  final List<String> history;
  final VoidCallback close, replay;
  final ValueChanged<Order> select;
  const ConversationPanel({
    super.key,
    required this.heard,
    required this.answer,
    required this.close,
    required this.replay,
    required this.history,
    required this.select,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 8, 12, 16),
    margin: const EdgeInsets.only(top: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: line),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                heard,
                style: const TextStyle(
                  color: pine,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              onPressed: close,
              tooltip: tr(
                'సంభాషణ ముగించు',
                'End conversation',
                'बातचीत खत्म करें',
              ),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        const Divider(),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: SelectableText(
                answer.message,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
              ),
            ),
            IconButton(
              onPressed: replay,
              tooltip: Msg.listen,
              style: IconButton.styleFrom(
                backgroundColor: mint,
                foregroundColor: pine,
              ),
              icon: const Icon(Icons.volume_up_outlined),
            ),
          ],
        ),
        if (answer.choose)
          for (final o in answer.orders.take(8))
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(o.title.isEmpty ? o['tag'] : o.title),
              subtitle: Text(
                [
                  o['phone'],
                  o['tag'],
                  o['due'],
                  o['cover'],
                ].where((s) => s.isNotEmpty).join(' · '),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => select(o),
            ),
        if (answer.choose && answer.orders.length > 8)
          Text(
            tr(
              'ట్యాగ్ లేదా నంబర్‌తో వెతకండి',
              'Narrow by phone or tag',
              'नंबर या टैग से खोजें',
            ),
          ),
        if (history.isNotEmpty)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(
              tr('ముందు అడిగినవి', 'Earlier questions', 'पिछले सवाल'),
            ),
            children: [
              for (final turn in history.reversed) ListTile(title: Text(turn)),
            ],
          ),
        Text(
          tr(
            'ఫోన్‌లోని రికార్డులు · సరిచూడండి',
            'Saved orders · check the match',
            'फ़ोन के रिकॉर्ड · जाँचें',
          ),
          style: const TextStyle(color: Color(0xff526761), fontSize: 13),
        ),
      ],
    ),
  );
}
