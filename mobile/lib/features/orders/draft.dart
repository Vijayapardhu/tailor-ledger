import '../../l10n/messages.dart';
import '../../models/order.dart';
import '../../services/assistant.dart';

class OrderDraft {
  final List<Order> orders;
  OrderDraft(Order? old, this.orders, this.ai)
    : o = old?.copy() ?? Order.fresh();
  final Order o;
  final Assistant ai;
  String source = '';
  bool dirty = false, insert = false;
  final pendingPhotos = <String>{};

  String get voice => ai.cloud ? 'Saaras' : Msg.localMic;
  String get details => [
    for (final k in labels.keys)
      if (o[k].isNotEmpty) '${labels[k]!.split(' · ').first} ${o[k]}',
    statusLabel(o['status']),
    if (o.paid > 0) '${Msg.payment} ${rupees(o.paid)}',
    if (o.balance != null) '${Msg.outstanding} ${rupees(o.balance!)}',
  ].join('. ');
  List<Order> get similar => orders
      .where(
        (other) =>
            other.id != o.id &&
            ['name', 'tag', 'phone'].any(
              (k) =>
                  norm(o[k]).isNotEmpty &&
                  (k == 'phone'
                      ? phoneId(o[k]) == phoneId(other[k])
                      : norm(o[k]) == norm(other[k])),
            ),
      )
      .toList();

  void appendMeasurement(Dictation result) {
    o.f['measurements'] = [
      o['measurements'].trim(),
      result.transcript.trim(),
    ].where((v) => v.isNotEmpty).join('\n');
    record(
      ai.cloud ? 'Dictate' : Msg.localMic,
      ai.cloud ? result.evidence : result.transcript,
    );
  }

  void record(String from, String text) {
    dirty = true;
    source = '$from · $text';
    o.history.insert(0, source);
  }
}
