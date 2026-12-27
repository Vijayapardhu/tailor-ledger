import 'payment_summary.dart';
import 'measurement_sheet.dart';
import 'order_overview.dart';
import 'package:tailor_book/l10n/messages.dart';
import 'dart:convert';
import '../../services/photos.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tailor_book/services/assistant.dart';
import 'package:tailor_book/models/order.dart';
import 'package:tailor_book/models/search.dart';
import 'package:tailor_book/storage/book.dart';
import 'package:tailor_book/models/questions.dart';
import 'intake.dart';
import 'draft.dart';
import 'measurement_mic.dart';
import '../../widgets/order_widgets.dart';

class OrderPage extends StatefulWidget {
  final Order? old;
  final Book book;
  final List<Order> orders;
  final Assistant ai;
  final String initial, start;
  const OrderPage({
    super.key,
    required this.old,
    required this.book,
    required this.orders,
    required this.ai,
    required this.initial,
    required this.start,
  });
  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  late final draft = OrderDraft(widget.old, widget.orders, widget.ai);
  Order get o => draft.o;
  Assistant get ai => draft.ai;
  String working = '', notice = '';
  String get source => draft.source;
  set source(String value) => draft.source = value;
  bool get dirty => draft.dirty;
  bool get insert => draft.insert;
  set insert(bool value) => draft.insert = value;
  Set<String> get pendingPhotos => draft.pendingPhotos;
  final scroller = ScrollController();
  String get voice => draft.voice;
  String get details => draft.details;
  List<Order> get similar => draft.similar;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.start == 'photo') {
        photo(false);
      } else if (widget.old == null) {
        guide();
      }
    });
  }

  Future<void> guide() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: false,
      isDismissible: false,
      builder: (_) => IntakeSheet(draft),
    );
    await ai.stop();
    if (!mounted) return;
    setState(() {});
    if (action == 'save') {
      await save();
    } else if (action == null && !dirty) {
      Navigator.pop(context);
    } else if (widget.initial.isNotEmpty &&
        localFields(widget.initial).isNotEmpty &&
        action == 'manual' &&
        !dirty) {
      await run(Msg.processing, () => applyNote(widget.initial, voice));
    }
  }

  @override
  void dispose() {
    scroller.dispose();
    ai.stop();
    super.dispose();
  }

  Future<void> run(String task, Future<void> Function() fn) async {
    if (working.isNotEmpty) return;
    setState(() {
      working = task;
      if (task != Msg.listening) notice = '';
    });
    try {
      await fn();
    } catch (e) {
      if (mounted) {
        notice = e is BridgeError ? e.message : Msg.retry;
        message(context, notice);
      }
    } finally {
      if (mounted) setState(() => working = '');
    }
  }

  void record(String from, String text) {
    draft.record(from, text);
    if (mounted) setState(() {});
  }

  Future<void> applyNote(
    String text,
    String from, {
    bool isPhoto = false,
  }) async {
    var origin = from;
    var fields = localFields(text);
    if (ai.cloud) {
      try {
        final previous = {
          for (final k in labels.keys)
            if (o[k].isNotEmpty) k: o[k],
        };
        final result = jsonDecode(
          await ai.api('draft', {'note': text, 'candidates': previous}),
        );
        fields = Map<String, String>.from(result['fields']);
        notice = result['warning'];
        if (result['rejected'] == true) {
          notice += Msg.ambiguous;
        }
        origin = '$from + 105B';
      } catch (_) {
        notice = Msg.draftError;
      }
    }
    if (!mounted) return;
    if (fields.isNotEmpty &&
        (ai.cloud || fields.keys.any((k) => o[k].isNotEmpty))) {
      final review = [
        '$origin · $text',
        notice,
        for (final e in fields.entries)
          '${labels[e.key] ?? Msg.payment} · ${o[e.key].isEmpty ? "" : "${o[e.key]} → "}${e.value}',
      ].join('\n');
      if (!await confirm(context, Msg.check, review) || !mounted) return;
    }
    record(origin, text);
    for (final e in fields.entries) {
      if (!text.contains(e.value) || e.value.contains('?')) continue;
      if (e.key == 'paid') {
        final n = amount(e.value);
        if (n != null && n > 0) {
          await addPayment(n);
        } else {
          notice += Msg.checkPaid;
        }
      } else if (labels.containsKey(e.key)) {
        if (e.key == 'total' && amount(e.value) == null) {
          notice += Msg.checkPrice;
          continue;
        }
        if (o[e.key].isNotEmpty && o[e.key] != e.value) {
          notice += '\n${labels[e.key]}  ${o[e.key]} → ${e.value}';
        }
        o.f[e.key] = e.value;
      }
    }
    if (fields.isEmpty) {
      notice += tr(
        ' మాటల నుంచి వివరాలు విడదీయలేకపోయాను. నోట్ సరిచూడండి.',
        ' Could not separate fields. Check your note.',
        ' विवरण नहीं मिले। नोट जाँचें।',
      );
    }
    if (!mounted) return;
    setState(() {});
    await readOut(
      context,
      ai,
      '${Msg.check}. ${isPhoto || fields.isEmpty ? text : details}',
    );
  }

  Future<void> addPayment(int paise) async {
    if (paise <= 0 || o.balance != null && paise > o.balance!) {
      message(context, Msg.checkPaid);
      return;
    }
    if (await confirm(
      context,
      tr(
        '₹${rupees(paise)} చెల్లించారా?',
        'Received ₹${rupees(paise)}?',
        '₹${rupees(paise)} मिले?',
      ),
      '${o.title}\n${Msg.payment} ₹${rupees(o.paid)}',
      action: Msg.yes,
    )) {
      o.pay(paise);
      record(Msg.payment, '₹${rupees(paise)}');
    }
  }

  Future<void> speak([String? key]) => run(Msg.listening, () async {
    String? text;
    if (key == null && ai.cloud) {
      final d = await ai.dictate(context);
      if (!mounted || d == null) return;
      final selected = await reviewDictation(context, d);
      if (!mounted || selected == null) return;
      record('Dictate', d.evidence);
      if (selected.length > Bridge.maxText) {
        notice = tr(
          '1000 అక్షరాల వరకు మాట్లాడండి',
          'Use shorter clips, up to 1,000 characters',
          '1000 अक्षरों तक बोलें',
        );
        return;
      }
      text = selected;
    } else {
      text = await ai.hear(context);
    }
    if (text == null || !mounted) return;
    if (key == null && wantsDues(text) && localFields(text).isEmpty) {
      final result = balanceAnswer(widget.orders, text);
      final reply = result.global && widget.old != null
          ? accountAnswer(
              widget.orders.where((v) => v.customer == o.customer).toList(),
            ).message
          : result.message;
      setState(() => source = '$voice · $text\n$reply');
      await readOut(context, ai, reply);
      return;
    }
    if (key == null && wantsCover(text)) {
      final named = customerMatches(widget.orders, text);
      final reply = named.isEmpty
          ? Msg.many
          : named.length == 1
          ? named.first.whereText
          : Msg.many;
      setState(() => source = '$voice · $text\n$reply');
      await readOut(context, ai, reply);
      return;
    }
    if (key != null) {
      final value = localFields(text)[key] ?? text;
      o.f[key] = value;
      record('$voice · ${labels[key]}', text);
      await readOut(context, ai, '${Msg.check}. $value');
    } else {
      await applyNote(text, ai.cloud ? 'Dictate' : voice);
    }
  });
  Future<void> edit(String k) async {
    final v = await ask(
      context,
      labels[k]!,
      value: o[k],
      numeric: k == 'phone' || k == 'total',
      multiline: k == 'measurements',
    );
    if (v != null) {
      o.f[k] = v;
      if (k == 'phone') {
        insert =
            v.isNotEmpty && phoneId(v) != phoneId(widget.old?['phone'] ?? '');
      }
      record('${Msg.typed} · ${labels[k]}', v);
    }
  }

  Future<void> contact() => run(Msg.contact, () async {
    final list = await device.invokeListMethod('contact');
    if (list != null) {
      o.f['name'] = list[0] ?? '';
      o.f['phone'] = list[1] ?? '';
      insert = false;
      record('Contacts', '${o['name']} · ${o['phone']}');
    }
  });
  Future<void> photo(bool bag) => run(Msg.reading, () async {
    final pick = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(bag ? Msg.centerPhoto : Msg.oneNote)),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(Msg.camera),
              onTap: () => Navigator.pop(c, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(Msg.gallery),
              onTap: () => Navigator.pop(c, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (pick == null) return;
    final image = await ai.pick(pick);
    if (image == null || !mounted) return;
    final key = bag ? 'bagPhoto' : 'notePhoto';
    final reading = await readPhoto(ai, image.path, bag);
    if (!mounted) return;
    bool includePrint = false;
    notice = reading.warning;
    final field = bag ? 'cover' : 'measurements';
    await readOut(
      context,
      ai,
      bag && reading.suggestion.isNotEmpty
          ? reading.suggestion
          : '$notice ${reading.suggestion}',
    );
    if (!mounted) return;
    if (!await confirm(
          context,
          bag ? Msg.bagPhoto : Msg.notePhoto,
          [
            reading.source,
            reading.raw,
            if (reading.raw != reading.suggestion) reading.suggestion,
            notice,
            if (reading.suggestion.isNotEmpty && o[field].isNotEmpty)
              '${o[field]} → ${reading.suggestion}',
          ].join('\n'),
          extra: reading.lettering.isEmpty
              ? null
              : StatefulBuilder(
                  builder: (_, refresh) => CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(Msg.addPrint(reading.lettering)),
                    value: includePrint,
                    onChanged: (v) => refresh(() => includePrint = v == true),
                  ),
                ),
        ) ||
        !mounted) {
      return;
    }
    o.f[key] = image.path;
    pendingPhotos.add(key);
    if (!bag) o.f['raw'] = reading.raw;
    record(reading.source, reading.raw.isEmpty ? key : reading.raw);
    if (includePrint) {
      o.f[field] = reading.withLetters(reading.suggestion);
      record(Msg.verified, o[field]);
    } else if (reading.suggestion.isNotEmpty) {
      o.f[field] = reading.suggestion;
    }
  });
  Future<void> save() async {
    final error = o.validate();
    if (error != null) {
      message(context, error);
      return;
    }
    final review = [
      details,
      if (notice.isNotEmpty) notice,
      if (similar.isNotEmpty)
        '${tr('ఇలాంటి ఆర్డర్లు · విడిగా ఉంటాయి', 'Possible duplicates · kept separate', 'मिलते ऑर्डर अलग रहेंगे')}\n${similar.map((v) => v.whereText).join('\n')}',
      Msg.finalHint,
    ].join('\n\n');
    if (!await confirm(
          context,
          Msg.reviewOrder,
          review,
          action: Msg.verifiedSave,
        ) ||
        !mounted) {
      return;
    }
    await run(Msg.saving, () async {
      await widget.book.commit(o, widget.orders, pendingPhotos);

      if (!mounted) return;
      if (insert && o['phone'].isNotEmpty) {
        try {
          await device.invokeMethod('insert', {
            'name': o['name'],
            'phone': o['phone'],
          });
        } catch (_) {
          if (mounted) {
            message(context, Msg.contactFailed);
          }
        }
      }
      if (mounted) Navigator.pop(context, true);
    });
  }

  Future<void> remove() async {
    if (await confirm(
          context,
          Msg.deleteOrder,
          '${o.title}\n${tr('ఫోటోలు, చెల్లింపులు కూడా తొలగిపోతాయి.', 'Also removes photos and payment entries.', 'फोटो और भुगतान भी हटेंगे।')}',
          action: Msg.delete,
        ) &&
        mounted) {
      await run(Msg.deleting, () async {
        await widget.book.remove(o.id, widget.orders);
        if (!mounted) return;
        Navigator.pop(context, true);
      });
    }
  }

  Widget item(String key) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
    onTap: () => edit(key),
    title: Text(o[key].isEmpty ? labels[key]!.split(' · ').first : o[key]),
    subtitle: o[key].isEmpty ? null : Text(labels[key]!.split(' · ').first),
    trailing: IconButton(
      tooltip: labels[key],
      onPressed: () => speak(key),
      icon: const Icon(Icons.mic_none_rounded),
    ),
  );
  Widget shortcut(IconData icon, String label, VoidCallback fn) =>
      FilledButton.tonalIcon(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 7),
        ),
        onPressed: fn,
        icon: Icon(icon),
        label: Text(label, textAlign: TextAlign.center),
      );
  Widget panel(List<Widget> list) => Card(
    elevation: 0,
    color: Colors.white,
    margin: const EdgeInsets.only(top: 12),
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: list,
      ),
    ),
  );
  OrderSection? section;
  void open(OrderSection? next) {
    setState(() => section = next);
    if (scroller.hasClients) scroller.jumpTo(0);
  }

  Widget footer() {
    final primary = section != null
        ? FilledButton.tonalIcon(
            onPressed: () => open(null),
            icon: const Icon(Icons.arrow_back),
            label: Text(Msg.order),
          )
        : FilledButton.icon(
            onPressed: () => speak(),
            icon: const Icon(Icons.mic),
            label: Text(Msg.speak),
          );
    if (!dirty && widget.old != null) {
      return SizedBox(width: double.infinity, child: primary);
    }
    return pair(
      primary,
      FilledButton.icon(
        onPressed: save,
        icon: const Icon(Icons.check_circle_outline),
        label: Text(Msg.save),
      ),
    );
  }

  Future<void> back() async {
    if (working.isNotEmpty) return;
    if (section != null) {
      open(null);
      return;
    }
    if (!dirty || await confirm(context, Msg.leave, Msg.discard)) {
      if (mounted) Navigator.pop(context);
    }
  }

  List<Widget> contents() => switch (section) {
    null => [OrderOverview(o, open)],
    OrderSection.customer => [
      panel([
        shortcut(Icons.contacts_outlined, Msg.contact, contact),
        item('name'),
        item('phone'),
        if (o['phone'].isNotEmpty)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(Msg.openContacts),
            value: insert,
            onChanged: (v) => setState(() => insert = v!),
          ),
      ]),
    ],
    OrderSection.work => [
      panel([
        item('garment'),
        item('due'),
        const Divider(),
        Text(Msg.status),
        Wrap(
          spacing: 5,
          children: [
            for (final s in stages)
              ChoiceChip(
                label: Text(statusLabel(s)),
                selected: statusId(o['status']) == s,
                onSelected: (v) {
                  o.f['status'] = v ? s : '';
                  record(Msg.status, o['status']);
                },
              ),
          ],
        ),
      ]),
    ],
    OrderSection.sizes => [
      MeasurementSheet(
        name: o['name'],
        garment: o['garment'],
        notes: o['measurements'],
        edit: () => edit('measurements'),
      ),
      const SizedBox(height: 14),
      shortcut(
        Icons.document_scanner_outlined,
        Msg.notePhoto,
        () => photo(false),
      ),
      if (o['notePhoto'].isNotEmpty) picture(context, o, 'notePhoto'),
      if (o['raw'].isNotEmpty)
        ExpansionTile(
          title: Text(Msg.fullText),
          children: [SelectableText(o['raw'])],
        ),
    ],
    OrderSection.bag => [
      panel([
        if (o['bagPhoto'].isNotEmpty) picture(context, o, 'bagPhoto'),
        item('location'),
        item('cover'),
        item('tag'),
        shortcut(Icons.shopping_bag_outlined, Msg.bagPhoto, () => photo(true)),
      ]),
    ],
    OrderSection.money => [
      PaymentSummary(o),
      const SizedBox(height: 14),
      FilledButton.icon(
        icon: const Icon(Icons.add_card),
        label: Text(Msg.paymentAdd),
        onPressed: () async {
          final v = await ask(context, Msg.paidAmount, numeric: true);
          if (v != null && mounted) await addPayment(amount(v) ?? 0);
        },
      ),
      panel([
        ListTile(
          leading: const Icon(Icons.edit_outlined),
          title: Text(
            tr('మొత్తం ధర మార్చండి', 'Edit total price', 'कुल कीमत बदलें'),
          ),
          onTap: () => edit('total'),
          trailing: IconButton(
            tooltip: Msg.price,
            onPressed: () => speak('total'),
            icon: const Icon(Icons.mic_none),
          ),
        ),
        if (o.payments.isNotEmpty) const Divider(),
        for (final p in o.payments.reversed)
          ListTile(
            title: Text('₹${rupees(p['paise'])}'),
            subtitle: Text(p['time'].substring(0, 16).replaceAll('T', ' ')),
            trailing: IconButton(
              tooltip: Msg.undo,
              icon: const Icon(Icons.undo),
              onPressed: () async {
                if (await confirm(
                  context,
                  Msg.undo,
                  '₹${rupees(p['paise'])}',
                )) {
                  o.payments.remove(p);
                  record(Msg.removed, '₹${rupees(p['paise'])}');
                }
              },
            ),
          ),
      ]),
    ],
    OrderSection.more => [
      panel([
        Text(ai.cloud ? Msg.cloud : Msg.local),
        TextButton.icon(
          onPressed: () async {
            final text = await ask(context, Msg.noteTitle, multiline: true);
            if (text != null && text.isNotEmpty) {
              await run(Msg.note, () => applyNote(text, Msg.typed));
            }
          },
          icon: const Icon(Icons.edit_note),
          label: Text(Msg.typeNote),
        ),

        if (o.history.isNotEmpty)
          ExpansionTile(
            title: Text(Msg.history),
            children: [
              for (final line in o.history)
                ListTile(title: SelectableText(line)),
            ],
          ),
        if (widget.old != null)
          TextButton.icon(
            onPressed: remove,
            icon: const Icon(Icons.delete_outline),
            label: Text(Msg.delete),
          ),
      ]),
    ],
  };

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: section == null && !dirty && working.isEmpty,
    onPopInvokedWithResult: (ok, result) {
      if (!ok) back();
    },
    child: Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: back),
        title: Text(
          section?.title ?? (widget.old == null ? Msg.newOrder : Msg.order),
        ),
        actions: [
          IconButton(
            tooltip: Msg.listen,
            onPressed: working.isNotEmpty
                ? null
                : () => readOut(context, ai, switch (section) {
                    OrderSection.bag => o.whereText,
                    OrderSection.sizes =>
                      o['measurements'].isEmpty ? Msg.photo : o['measurements'],
                    OrderSection.money =>
                      o.balance == null
                          ? Msg.missing
                          : '${Msg.outstanding} ${rupees(o.balance!)}',
                    _ => details,
                  }),
            icon: const Icon(Icons.volume_up_outlined),
          ),
          if (section == null)
            IconButton(
              tooltip: OrderSection.more.title,
              onPressed: working.isEmpty ? () => open(OrderSection.more) : null,
              icon: const Icon(Icons.more_horiz),
            ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: AbsorbPointer(
          absorbing: working.isNotEmpty,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                controller: scroller,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                children: [
                  ...contents(),
                  if (notice.isNotEmpty || source.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xffffefce),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: SelectableText(
                        [
                          Msg.check,
                          source,
                          notice,
                        ].where((v) => v.isNotEmpty).join('\n'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: section == OrderSection.sizes
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AbsorbPointer(
                      absorbing: working.isNotEmpty,
                      child: MeasurementMic(
                        ai: ai,
                        run: (fn) => run(Msg.listening, fn),
                        append: (d) =>
                            setState(() => draft.appendMeasurement(d)),
                      ),
                    ),
                    if (working.isNotEmpty)
                      const LinearProgressIndicator()
                    else if (dirty)
                      FilledButton.tonalIcon(
                        onPressed: save,
                        icon: const Icon(Icons.check_circle_outline),
                        label: Text(Msg.save),
                      ),
                  ],
                )
              : working.isNotEmpty
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(working),
                    if (ModalRoute.of(context)?.isCurrent == true)
                      const LinearProgressIndicator(),
                  ],
                )
              : footer(),
        ),
      ),
    ),
  );
}
